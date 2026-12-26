import 'dart:async';

import '../../../../core/audio/reading_speed.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/voice/usecases/get_narrator_voice.dart';
import '../entities/speech_script.dart';
import '../entities/spoken_card_span.dart';
import '../entities/synthesized_sentence.dart';
import '../entities/voice_engine.dart';
import '../entities/voice_read_event.dart';
import '../entities/voice_read_outcome.dart';
import '../entities/voice_segment.dart';
import '../services/device_voice_reader.dart';
import '../services/pcm_audio_sink.dart';
import '../services/speech_script_source.dart';
import '../services/speech_synthesizer.dart';
import 'build_exact_card_spans.dart';
import 'build_voice_turn_text.dart';
import 'spoken_span_timeline.dart';

typedef _CardSentence = ({String cardId, SpeechSentence sentence});

final class ReadPaperAloud {
  ReadPaperAloud({
    required SpeechScriptSource scriptSource,
    required SpeechSynthesizer synthesizer,
    required GetNarratorVoice getNarratorVoice,
    required PcmAudioSink sink,
    required DeviceVoiceReader deviceReader,
    BuildExactCardSpans buildSpans = const BuildExactCardSpans(),
    BuildVoiceTurnText buildTurn = const BuildVoiceTurnText(),
    Duration drainGrace = const Duration(seconds: 2),
  }) : _scriptSource = scriptSource,
       _synthesizer = synthesizer,
       _getNarratorVoice = getNarratorVoice,
       _sink = sink,
       _deviceReader = deviceReader,
       _buildSpans = buildSpans,
       _buildTurn = buildTurn,
       _drainGrace = drainGrace;

  final SpeechScriptSource _scriptSource;
  final SpeechSynthesizer _synthesizer;
  final GetNarratorVoice _getNarratorVoice;
  final PcmAudioSink _sink;
  final DeviceVoiceReader _deviceReader;
  final BuildExactCardSpans _buildSpans;
  final BuildVoiceTurnText _buildTurn;
  final Duration _drainGrace;

  _Read? _current;
  ReadingSpeed _speed = ReadingSpeed.normal;

  Stream<VoiceReadEvent> call({required List<VoiceSegment> segments}) {
    final out = StreamController<VoiceReadEvent>();
    final read = _Read();
    out.onListen = () {
      _current = read;
      unawaited(_run(out, read, segments));
    };
    out.onCancel = () async {
      read.cancelled = true;
      if (identical(_current, read)) _current = null;
      read.playback.stopWaiting();
      await _releaseSpeaker(read);
      await _deviceReader.stop();
    };
    return out.stream;
  }

  Future<bool> pause() async {
    final read = _current;
    if (read == null || read.paused) return false;
    if (read.engine?.canPauseMidRead != true) return false;
    read.paused = true;
    await _sink.pause();
    return true;
  }

  Future<bool> resume() async {
    final read = _current;
    if (read == null || !read.paused) return false;
    if (read.engine?.canPauseMidRead != true) return false;
    read.paused = false;
    await _sink.resume();
    return true;
  }

  Future<void> setSpeed(ReadingSpeed speed) async {
    _speed = speed;
    if (_current?.engine == VoiceEngine.deviceTts) {
      await _deviceReader.setSpeed(speed.rate);
    }
  }

  Future<void> _run(
    StreamController<VoiceReadEvent> out,
    _Read read,
    List<VoiceSegment> segments,
  ) async {
    try {
      final turn = _buildTurn(segments);
      if (turn.text.trim().isEmpty) {
        out.add(const VoiceReadFailed(TtsFailure()));
        return;
      }

      final outcome = await _readWithNarrator(out, read, segments);
      if (read.cancelled) return;
      if (outcome != null) {
        out.add(VoiceReadCompleted(outcome));
        return;
      }

      await _readOnDevice(out, read, turn);
    } catch (_) {
      if (!read.cancelled) out.add(const VoiceReadFailed(TtsFailure()));
    } finally {
      if (identical(_current, read)) _current = null;
      if (!out.isClosed) await out.close();
    }
  }

  Future<VoiceReadOutcome?> _readWithNarrator(
    StreamController<VoiceReadEvent> out,
    _Read read,
    List<VoiceSegment> segments,
  ) async {
    final playback = read.playback;
    StreamSubscription<Duration>? positions;
    try {
      if (!await _reserveSpeaker(read)) return null;

      final sentences = await _sentencesToRead(segments);
      if (sentences == null || read.cancelled) return null;

      positions = _sink.position.listen((position) {
        playback.advanceTo(position);
        out.add(
          VoiceReadPositionChanged(
            position: position,
            segmentId: segmentAt(playback.spans, position),
          ),
        );
      });

      final finished = await _speak(out, read, playback, sentences);
      if (!finished) return null;

      await _drain(read, playback);
      if (read.cancelled) return null;

      return VoiceReadOutcome(
        engine: VoiceEngine.onDevice,
        duration: playback.written,
        verified: true,
        audioSaved: false,
        spans: playback.spans,
      );
    } catch (_) {
      return null;
    } finally {
      await _releaseSpeaker(read);
      await positions?.cancel();
    }
  }

  Future<List<_CardSentence>?> _sentencesToRead(
    List<VoiceSegment> segments,
  ) async {
    final fetching = _scriptSource.fetch(segments)..ignore();
    if ((await _synthesizer.prepare()).isErr) return null;

    return switch (await fetching) {
      Ok(:final value) when !value.hasNothingToRead => [
        for (final card in value.cards)
          for (final sentence in card.sentences)
            (cardId: card.id, sentence: sentence),
      ],
      _ => null,
    };
  }

  Future<bool> _speak(
    StreamController<VoiceReadEvent> out,
    _Read read,
    _Playback playback,
    List<_CardSentence> sentences,
  ) async {
    final voice = await _getNarratorVoice();
    if (read.cancelled) return false;

    read.beginTier(VoiceEngine.onDevice);
    out.add(const VoiceReadStarted(VoiceEngine.onDevice));

    final synthesized = <SpokenSentence>[];
    Future<SynthesizedSentence?> synthesize(int index) async {
      final (:cardId, :sentence) = sentences[index];
      final result = await _synthesizer.synthesize(
        sentence,
        voice: voice,
        speed: _speed.multiplier,
      );
      if (result case Ok(:final value) when read.isNarrating) {
        synthesized.add((cardId: cardId, duration: value.duration));
        playback.spans = _buildSpans(synthesized);
        out.add(VoiceReadSpansResolved(playback.spans));
        return value;
      }
      return null;
    }

    Future<SynthesizedSentence?>? upcoming = synthesize(0);
    for (var index = 0; upcoming != null; index++) {
      final sentence = await upcoming;
      if (sentence == null) return false;

      final next = index + 1;
      upcoming = next < sentences.length ? (synthesize(next)..ignore()) : null;

      playback.written += sentence.duration;
      await _sink.write(sentence.pcm);
      if (read.cancelled) return false;
    }
    return true;
  }

  Future<void> _drain(_Read read, _Playback playback) async {
    while (!playback.isOver && !read.cancelled) {
      final playedBefore = playback.played;
      await playback.untilOver().timeout(
        playback.remaining + _drainGrace,
        onTimeout: () {},
      );
      final clockStalled = playback.played == playedBefore;
      if (clockStalled && !read.paused) return;
    }
  }

  Future<bool> _reserveSpeaker(_Read read) async {
    final opening = read.speaker = _sink.open(_synthesizer.format);
    return (await opening).isOk;
  }

  Future<void> _releaseSpeaker(_Read read) async {
    final opening = read.speaker;
    read.speaker = null;
    if (opening == null) return;
    try {
      if ((await opening).isOk) await _sink.stop();
    } catch (_) {
      return;
    }
  }

  Future<void> _readOnDevice(
    StreamController<VoiceReadEvent> out,
    _Read read,
    VoiceTurnText turn,
  ) async {
    read.beginTier(VoiceEngine.deviceTts);
    out.add(const VoiceReadStarted(VoiceEngine.deviceTts));
    await _deviceReader.setSpeed(_speed.rate);

    var spans = const <SpokenCardSpan>[];
    final sub = _deviceReader.events.listen((event) {
      if (event is VoiceReadSpansResolved) spans = event.spans;
      out.add(event);
    });

    final outcome = await _deviceReader.read(turn);
    await sub.cancel();

    switch (outcome) {
      case Ok(:final value):
        out.add(
          VoiceReadCompleted(
            VoiceReadOutcome(
              engine: VoiceEngine.deviceTts,
              duration: value,
              verified: true,
              audioSaved: false,
              spans: spans,
            ),
          ),
        );
      case Err(:final failure):
        out.add(VoiceReadFailed(failure));
    }
  }
}

final class _Read {
  final playback = _Playback();
  bool cancelled = false;
  bool paused = false;
  VoiceEngine? engine;
  Future<Result<void, AppFailure>>? speaker;

  bool get isNarrating => !cancelled && engine == VoiceEngine.onDevice;

  void beginTier(VoiceEngine next) {
    engine = next;
    paused = false;
  }
}

final class _Playback {
  List<SpokenCardSpan> spans = const [];
  Duration written = Duration.zero;
  Duration played = Duration.zero;
  Completer<void>? _waiter;

  bool get isOver => played >= written;
  Duration get remaining => written - played;

  void advanceTo(Duration position) {
    played = position;
    if (isOver) stopWaiting();
  }

  Future<void> untilOver() => (_waiter = Completer<void>()).future;

  void stopWaiting() {
    _waiter?.complete();
    _waiter = null;
  }
}
