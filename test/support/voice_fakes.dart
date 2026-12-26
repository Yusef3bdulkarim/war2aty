import 'dart:async';
import 'dart:typed_data';

import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/papers/build_paper_voice_segments.dart';
import 'package:war2aty/core/result/result.dart';
import 'package:war2aty/core/voice/encrypted_audio_store.dart';
import 'package:war2aty/core/voice/explained_papers_store.dart';
import 'package:war2aty/core/voice/fixed_line_player.dart';
import 'package:war2aty/core/voice/narrator_voice_store.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/core/voice/usecases/prepare_paper_reading.dart';
import 'package:war2aty/core/voice/usecases/speak_fixed_line.dart';
import 'package:war2aty/core/voice/usecases/spoken_guidance.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';
import 'package:war2aty/features/voice/domain/entities/pcm_format.dart';
import 'package:war2aty/features/voice/domain/entities/speech_script.dart';
import 'package:war2aty/features/voice/domain/entities/synthesized_sentence.dart';
import 'package:war2aty/features/voice/domain/entities/voice_read_event.dart';
import 'package:war2aty/features/voice/domain/entities/voice_segment.dart';
import 'package:war2aty/features/voice/domain/services/device_voice_reader.dart';
import 'package:war2aty/features/voice/domain/services/pcm_audio_sink.dart';
import 'package:war2aty/features/voice/domain/services/speech_script_source.dart';
import 'package:war2aty/features/voice/domain/services/speech_synthesizer.dart';
import 'package:war2aty/features/voice/domain/usecases/build_voice_turn_text.dart';

const PcmFormat kFakeNarratorFormat = PcmFormat(
  sampleRate: 24000,
  channels: 1,
  bitsPerSample: 16,
);

SpeakFixedLine speakerThrough(FixedLinePlayer player) =>
    SpeakFixedLine(player, GetNarratorVoice(FakeNarratorVoiceStore()));

PreparePaperReading readingPreparedThrough(SpeechScriptSource scripts) =>
    PreparePaperReading(
      FakeSpeechSynthesizer(),
      scripts,
      const BuildPaperVoiceSegments(),
    );

SpokenGuidance guidanceAfter({required int explainedPapers}) =>
    SpokenGuidance(FakeExplainedPapersStore(explainedPapers));

final class FakeExplainedPapersStore implements ExplainedPapersStore {
  FakeExplainedPapersStore([this.count = 0]);

  int count;

  @override
  Future<int> readCount() async => count;

  @override
  Future<void> writeCount(int count) async => this.count = count;
}

final class FakeNarratorVoiceStore implements NarratorVoiceStore {
  NarratorVoice? voice;

  @override
  Future<NarratorVoice?> readVoice() async => voice;

  @override
  Future<void> writeVoice(NarratorVoice voice) async => this.voice = voice;
}

final class FakeSpeechScriptSource implements SpeechScriptSource {
  AppFailure? failure;
  SpeechScript? script;
  bool throwsOnFetch = false;
  Completer<void>? hold;
  var fetches = 0;

  @override
  Future<Result<SpeechScript, AppFailure>> fetch(
    List<VoiceSegment> segments,
  ) async {
    fetches++;
    if (throwsOnFetch) throw StateError('no speech service');
    await hold?.future;
    final failure = this.failure;
    if (failure != null) return Err(failure);
    return Ok(script ?? _oneSentencePerCard(segments));
  }

  static SpeechScript _oneSentencePerCard(List<VoiceSegment> segments) =>
      SpeechScript(
        schemaVersion: '1.0',
        cards: [
          for (final (index, segment) in segments.indexed)
            SpeechCard(id: segment.id, sentences: [fakeSentence(index)]),
        ],
      );
}

SpeechSentence fakeSentence(int token) =>
    SpeechSentence(tokens: [token], stress: const [0]);

final class FakeSpeechSynthesizer implements SpeechSynthesizer {
  Result<void, AppFailure> prepareResult = const Ok(null);
  Duration sentenceDuration = const Duration(seconds: 1);
  int? failingToken;
  Completer<void>? hold;

  final tokens = <int>[];
  final voices = <NarratorVoice>[];
  final speeds = <double>[];

  @override
  PcmFormat get format => kFakeNarratorFormat;

  @override
  Future<Result<void, AppFailure>> prepare() async => prepareResult;

  @override
  Future<Result<SynthesizedSentence, AppFailure>> synthesize(
    SpeechSentence sentence, {
    required NarratorVoice voice,
    required double speed,
  }) async {
    tokens.add(sentence.tokens.first);
    voices.add(voice);
    speeds.add(speed);
    await hold?.future;
    if (sentence.tokens.first == failingToken) return const Err(TtsFailure());
    return Ok(
      SynthesizedSentence(
        pcm: Uint8List(format.bytesPerSecond * sentenceDuration.inSeconds),
        format: format,
        tokenDurations: [sentenceDuration],
      ),
    );
  }
}

final class FakePcmSink implements PcmAudioSink {
  final _positions = StreamController<Duration>.broadcast(sync: true);

  Result<void, AppFailure> openResult = const Ok(null);
  bool playsWhatIsWritten = true;
  bool throwsOnWrite = false;
  Completer<void>? blockedWrite;
  Duration? tickOnPause;

  var pauses = 0;
  var resumes = 0;
  var stops = 0;
  var writes = 0;
  var _writtenBytes = 0;
  var _played = Duration.zero;
  final speedCalls = <double>[];

  @override
  Future<Result<void, AppFailure>> open(PcmFormat format) async {
    _writtenBytes = 0;
    return openResult;
  }

  @override
  Future<void> write(Uint8List chunk) async {
    if (throwsOnWrite) throw StateError('no audio host');
    writes++;
    _writtenBytes += chunk.length;
    await blockedWrite?.future;
    if (playsWhatIsWritten) {
      tick(kFakeNarratorFormat.durationOfBytes(_writtenBytes));
    }
  }

  @override
  Future<void> pause() async {
    pauses++;
    final position = tickOnPause;
    if (position != null) tick(position);
  }

  @override
  Future<void> resume() async => resumes++;

  @override
  Future<void> setSpeed(double multiplier) async => speedCalls.add(multiplier);

  @override
  Future<Duration> stop() async {
    stops++;
    return _played;
  }

  @override
  Stream<Duration> get position => _positions.stream;

  void tick(Duration position) {
    _played = position;
    if (!_positions.isClosed) _positions.add(position);
  }

  Future<void> dispose() => _positions.close();
}

final class FakeDeviceVoiceReader implements DeviceVoiceReader {
  final _events = StreamController<VoiceReadEvent>.broadcast(sync: true);
  Completer<Result<Duration, AppFailure>>? _reading;
  Result<Duration, AppFailure>? _outcome;

  var reads = 0;
  var stops = 0;
  VoiceTurnText? turn;
  final speedCalls = <double>[];

  @override
  Stream<VoiceReadEvent> get events => _events.stream;

  @override
  Future<Result<Duration, AppFailure>> read(VoiceTurnText turn) {
    reads++;
    this.turn = turn;
    final reading = _reading = Completer<Result<Duration, AppFailure>>();
    final outcome = _outcome;
    if (outcome != null) reading.complete(outcome);
    return reading.future;
  }

  @override
  Future<void> setSpeed(double rate) async => speedCalls.add(rate);

  @override
  Future<void> stop() async {
    stops++;
    _finishCurrent(const Ok(Duration(seconds: 1)));
  }

  void emit(VoiceReadEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  void finish(Result<Duration, AppFailure> outcome) {
    _outcome = outcome;
    _finishCurrent(outcome);
  }

  void _finishCurrent(Result<Duration, AppFailure> outcome) {
    final reading = _reading;
    if (reading != null && !reading.isCompleted) reading.complete(outcome);
  }

  Future<void> dispose() => _events.close();
}

final class FakeEncryptedAudioStore implements EncryptedAudioStore {
  @override
  Future<Result<String, AppFailure>> store({
    required String id,
    required Uint8List audioBytes,
  }) async => Ok('voice_audio/$id');

  @override
  Future<Result<Uint8List, AppFailure>> load(String id) async =>
      const Err(FileStorageFailure());

  @override
  Future<Result<void, AppFailure>> delete(String id) async => const Ok(null);

  @override
  Future<Result<void, AppFailure>> deleteAll() async => const Ok(null);

  @override
  Future<bool> exists(String id) async => false;
}
