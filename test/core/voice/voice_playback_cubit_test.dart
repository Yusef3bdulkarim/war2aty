import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/audio/reading_speed.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/papers/usecases/save_paper_speech_script.dart';
import 'package:war2aty/core/result/result.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/core/voice/voice_playback_cubit.dart';
import 'package:war2aty/core/voice/voice_playback_state.dart';
import 'package:war2aty/features/voice/domain/entities/speech_script.dart';
import 'package:war2aty/features/voice/domain/entities/spoken_card_span.dart';
import 'package:war2aty/features/voice/domain/entities/voice_engine.dart';
import 'package:war2aty/features/voice/domain/entities/voice_read_event.dart';
import 'package:war2aty/features/voice/domain/entities/voice_segment.dart';
import 'package:war2aty/features/voice/domain/usecases/read_paper_aloud.dart';
import 'package:war2aty/features/voice/domain/usecases/replay_saved_audio.dart';
import 'package:war2aty/features/voice/domain/usecases/synthesize_page.dart';

import '../../support/fakes.dart';
import '../../support/voice_fakes.dart';

/// F37-T19 · the spine's cubit.
///
/// Driven through the **real** use cases over fake services, wired the way DI
/// will wire them (T21): what this cubit is, is the translation of two very
/// different readings into one state, so faking the ladder would have tested
/// the translation against a fiction of itself.
void main() {
  /// The same page the ladder's own tests read: 24 words over three cards.
  const segments = [
    VoiceSegment(
      id: 'type',
      text: 'فاتورة كهرباء من شركة شمال القاهرة لتوزيع الكهرباء',
    ),
    VoiceSegment(
      id: 'amount',
      text: 'المبلغ المطلوب مية وخمسين جنيه وآخر موعد للدفع يوم عشرين نوفمبر',
    ),
    VoiceSegment(id: 'risk', text: 'لو مدفعتش الكهربا ممكن تتقطع'),
  ];

  late FakeSpeechScriptSource scriptSource;
  late FakeSpeechSynthesizer synthesizer;
  late FakePcmSink sink;
  late FakeDeviceVoiceReader device;
  late FakeSavedAudioPlayer player;
  late FakePapersRepository papers;
  late VoicePlaybackCubit cubit;

  setUp(() {
    scriptSource = FakeSpeechScriptSource();
    synthesizer = FakeSpeechSynthesizer()..hold = Completer<void>();
    sink = FakePcmSink();
    device = FakeDeviceVoiceReader();
    player = FakeSavedAudioPlayer();
    papers = FakePapersRepository();
    final narratorVoice = GetNarratorVoice(FakeNarratorVoiceStore());
    cubit = VoicePlaybackCubit(
      ReadPaperAloud(
        scriptSource: scriptSource,
        synthesizer: synthesizer,
        getNarratorVoice: narratorVoice,
        sink: sink,
        deviceReader: device,
      ),
      ReplaySavedAudio(player, SynthesizePage(synthesizer, narratorVoice)),
      SavePaperSpeechScript(papers),
    );
  });

  tearDown(() async {
    await cubit.close();
    await sink.dispose();
    await device.dispose();
    await player.dispose();
    await papers.dispose();
  });

  /// Lets the use cases' awaits and the fakes' streams settle.
  Future<void> settle() async {
    for (var i = 0; i < 8; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// Starts a read and waits for the tier to announce itself.
  Future<void> read({String audioId = 'paper-1'}) async {
    await cubit.readAloud(segments: segments, audioId: audioId);
    await settle();
  }

  Future<void> synthesizeEverything() async {
    synthesizer.hold!.complete();
    await settle();
  }

  group('reading a paper aloud', () {
    test('says it is preparing before any engine has answered', () async {
      final states = <VoicePlaybackState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.readAloud(segments: segments, audioId: 'paper-1');

      expect(cubit.state, const VoicePlaybackPreparing());
      await settle();
      expect(states.first, const VoicePlaybackPreparing());
      await sub.cancel();
    });

    test('the preparing state offers nothing to press', () async {
      await cubit.readAloud(segments: segments, audioId: 'paper-1');

      expect(cubit.state.canPause, isFalse);
      expect(cubit.state.canSeek, isFalse);
      expect(cubit.state.isSpeaking, isFalse);
    });

    test('the narrator announces itself, with no seeking', () async {
      await read();

      expect(
        cubit.state,
        const VoicePlaybackStreaming(engine: VoiceEngine.onDevice),
      );
      expect(cubit.state.canSeek, isFalse);
      expect(cubit.state.canPause, isTrue);
      expect(cubit.state.isSpeaking, isTrue);
    });

    test('what the speaker has played moves the state', () async {
      await read();

      sink.tick(const Duration(seconds: 2));
      await settle();

      final state = cubit.state as VoicePlaybackStreaming;
      expect(state.position, const Duration(seconds: 2));
      expect(state.engine, VoiceEngine.onDevice);
    });

    test('the spans land while the paper is still being spoken', () async {
      await read();
      sink.playsWhatIsWritten = false;
      await synthesizeEverything();

      final state = cubit.state as VoicePlaybackStreaming;
      expect(state.spans, hasLength(3));
      expect(state.canSeek, isFalse, reason: 'still streaming (D7)');
    });

    test('a card with no position in it yet is not highlighted', () async {
      await read();

      expect((cubit.state as VoicePlaybackStreaming).segmentId, isNull);
    });

    test('the highlight is held through a gap between cards', () async {
      // Driven on the device tier, which is where the gap is real: an offset
      // inside T06's separator reports no card at all (T18).
      sink.openResult = const Err(AudioPlaybackFailure());
      await read();

      device.emit(
        const VoiceReadPositionChanged(
          position: Duration(seconds: 2),
          segmentId: 'type',
        ),
      );
      await settle();

      device.emit(
        const VoiceReadPositionChanged(position: Duration(seconds: 3)),
      );
      await settle();

      final state = cubit.state as VoicePlaybackStreaming;
      expect(state.segmentId, 'type');
      expect(state.position, const Duration(seconds: 3));
    });

    test('the speech script is saved as soon as the voice has it', () async {
      await read();

      expect(cubit.state, isA<VoicePlaybackStreaming>());
      expect(papers.savedScripts['paper-1']?.cards.map((card) => card.id), [
        'type',
        'amount',
        'risk',
      ]);
    });

    test('a finished read is replayed from its script, not asked for '
        'again', () async {
      await read();
      await synthesizeEverything();

      final state = cubit.state as VoicePlaybackReadFinished;
      expect(state.canPause, isFalse);
      expect(state.canSeek, isFalse);

      await cubit.replay();
      await settle();

      expect(player.loaded, isEmpty);
      expect(player.loadedPcm, hasLength(1));
      expect(scriptSource.fetches, 1);
      expect(cubit.state, isA<VoicePlaybackFile>());
    });

    test('a fallback mid-page forgets the narrator spans', () async {
      synthesizer.failingToken = 2;
      await read();
      await synthesizeEverything();

      expect(
        cubit.state,
        const VoicePlaybackStreaming(engine: VoiceEngine.deviceTts),
      );
    });

    test('the device tier announces itself and declares no pause', () async {
      sink.openResult = const Err(AudioPlaybackFailure());

      await read();

      expect(
        cubit.state,
        const VoicePlaybackStreaming(engine: VoiceEngine.deviceTts),
      );
      expect(cubit.state.canPause, isFalse);
      expect(cubit.state.canSeek, isFalse);
    });

    test('a device read reports its own positions and cards', () async {
      sink.openResult = const Err(AudioPlaybackFailure());
      await read();

      device.emit(
        const VoiceReadPositionChanged(
          position: Duration(seconds: 2),
          segmentId: 'amount',
        ),
      );
      await settle();

      expect(
        cubit.state,
        const VoicePlaybackStreaming(
          engine: VoiceEngine.deviceTts,
          position: Duration(seconds: 2),
          segmentId: 'amount',
        ),
      );
    });

    test('replaying after a device read reads the page again', () async {
      sink.openResult = const Err(AudioPlaybackFailure());
      await read();

      device.finish(const Ok(Duration(seconds: 80)));
      await settle();

      final state = cubit.state as VoicePlaybackReadFinished;
      expect(state.outcome.engine, VoiceEngine.deviceTts);
      sink.openResult = const Ok(null);

      await cubit.replay();
      await settle();

      expect(
        cubit.state,
        isA<VoicePlaybackStreaming>().having(
          (streaming) => streaming.engine,
          'engine',
          VoiceEngine.onDevice,
        ),
      );
    });

    test('a paper no tier could read ends in the failure, intact', () async {
      sink.openResult = const Err(AudioPlaybackFailure());
      await read();

      device.finish(const Err(NoArabicVoiceFailure()));
      await settle();

      expect(cubit.state, const VoicePlaybackFailed(NoArabicVoiceFailure()));
    });

    test('a second read replaces the first', () async {
      await read();

      await cubit.readAloud(segments: segments, audioId: 'paper-2');
      await settle();

      expect(sink.stops, 1);
      expect(cubit.state, isA<VoicePlaybackStreaming>());
    });
  });

  group('holding the voice', () {
    test('pausing a read holds the speaker', () async {
      await read();

      await cubit.pause();

      expect(sink.pauses, 1);
      final state = cubit.state as VoicePlaybackStreaming;
      expect(state.isPaused, isTrue);
      expect(state.isSpeaking, isFalse);
    });

    test('resuming it carries on from where it stopped', () async {
      await read();
      await cubit.pause();

      await cubit.resume();

      expect(sink.resumes, 1);
      expect((cubit.state as VoicePlaybackStreaming).isPaused, isFalse);
    });

    test('a second pause changes nothing', () async {
      await read();
      await cubit.pause();

      await cubit.pause();

      expect(sink.pauses, 1);
    });

    test('the device tier is not paused, and does not claim to be', () async {
      sink.openResult = const Err(AudioPlaybackFailure());
      await read();

      await cubit.pause();

      expect(sink.pauses, 0);
      expect((cubit.state as VoicePlaybackStreaming).isPaused, isFalse);
    });

    test('nothing to pause before a read has started', () async {
      await cubit.pause();

      expect(cubit.state, const VoicePlaybackIdle());
      expect(sink.pauses, 0);
    });

    test('a position landing mid-pause does not lose the pause', () async {
      await read();
      // The speaker reports where it reached while the pause is in flight —
      // five times a second, it will. The hold belongs on the reading as it
      // is *now*, not as it was when the button was pressed.
      sink.tickOnPause = const Duration(seconds: 2);

      await cubit.pause();

      final state = cubit.state as VoicePlaybackStreaming;
      expect(state.isPaused, isTrue);
      expect(state.position, const Duration(seconds: 2));
    });

    test('a read that finished while the pause was in flight wins', () async {
      await read();
      // The pause is asked for and the read ends before it is answered.
      final pausing = cubit.pause();
      await synthesizeEverything();
      await pausing;

      expect(cubit.state, isA<VoicePlaybackReadFinished>());
    });
  });

  group('replaying a saved paper', () {
    test('the second phase can be seeked and paused', () async {
      await cubit.replay(audioId: 'old-paper');
      await settle();

      expect(cubit.state.canSeek, isTrue);
      expect(cubit.state.canPause, isTrue);
    });

    test('a saved paper opened fresh carries its own id and spans', () async {
      const spans = [
        SpokenCardSpan(
          segmentId: 'amount',
          start: Duration(seconds: 4),
          end: Duration(seconds: 9),
          exact: true,
        ),
      ];

      await cubit.replay(audioId: 'old-paper', spans: spans);
      await settle();

      expect(player.loaded, ['old-paper']);
      expect((cubit.state as VoicePlaybackFile).spans, spans);
    });

    test('with nothing read and no id, there is nothing to replay', () async {
      await cubit.replay();
      await settle();

      expect(cubit.state, const VoicePlaybackIdle());
      expect(player.loaded, isEmpty);
    });

    test('a replay that cannot be loaded is reported', () async {
      player.failure = const FileStorageFailure();

      await cubit.replay(audioId: 'old-paper');
      await settle();

      expect(cubit.state, const VoicePlaybackFailed(FileStorageFailure()));
    });

    test('positions highlight the card they fall in', () async {
      await cubit.replay(
        audioId: 'old-paper',
        spans: const [
          SpokenCardSpan(
            segmentId: 'amount',
            start: Duration(seconds: 4),
            end: Duration(seconds: 9),
            exact: true,
          ),
        ],
      );
      await settle();

      player.tick(const Duration(seconds: 5));
      await settle();

      final state = cubit.state as VoicePlaybackFile;
      expect(state.position, const Duration(seconds: 5));
      expect(state.segmentId, 'amount');
    });

    test(
      'reaching the end leaves it paused at the end, still seekable',
      () async {
        await cubit.replay(audioId: 'old-paper');
        await settle();

        player.finish();
        await settle();

        final state = cubit.state as VoicePlaybackFile;
        expect(state.isPaused, isTrue);
        expect(state.position, state.duration);
        expect(state.canSeek, isTrue);
      },
    );

    test('a finished replay can be played again', () async {
      await cubit.replay(audioId: 'old-paper');
      await settle();
      player.finish();
      await settle();

      await cubit.resume();

      // The button the finished state draws actually does something.
      expect(player.plays, 2);
      expect((cubit.state as VoicePlaybackFile).isPaused, isFalse);
    });

    test('seek moves the player, not the state', () async {
      await cubit.replay(audioId: 'old-paper');
      await settle();

      await cubit.seek(const Duration(seconds: 12));

      expect(player.seeks, [const Duration(seconds: 12)]);
      // The player reports where it actually landed; nothing is assumed here.
      expect((cubit.state as VoicePlaybackFile).position, Duration.zero);
    });

    test('seeking is refused while the audio is still streaming', () async {
      await read();

      await cubit.seek(const Duration(seconds: 5));

      expect(player.seeks, isEmpty);
    });

    test('a card can be jumped to by id', () async {
      await cubit.replay(
        audioId: 'old-paper',
        spans: const [
          SpokenCardSpan(
            segmentId: 'risk',
            start: Duration(seconds: 9),
            end: Duration(seconds: 12),
            exact: true,
          ),
        ],
      );
      await settle();

      await cubit.seekToSegment('risk');

      expect(player.seeks, [const Duration(seconds: 9)]);
    });

    test('a card nothing placed is not jumped to', () async {
      await cubit.replay(audioId: 'old-paper');
      await settle();

      await cubit.seekToSegment('amount');

      expect(player.seeks, isEmpty);
    });

    test('pausing a replay holds the player', () async {
      await cubit.replay(audioId: 'old-paper');
      await settle();

      await cubit.pause();

      expect(player.pauses, 1);
      expect((cubit.state as VoicePlaybackFile).isPaused, isTrue);

      await cubit.resume();

      expect(player.plays, 2);
      expect((cubit.state as VoicePlaybackFile).isPaused, isFalse);
    });

    test('a replay replaces a read that is still speaking', () async {
      await read();

      await cubit.replay(audioId: 'old-paper');
      await settle();

      expect(sink.stops, 1);
      expect(cubit.state, isA<VoicePlaybackFile>());
    });
  });

  group('replaying from a saved script', () {
    final script = SpeechScript(
      schemaVersion: '1.0',
      cards: [
        SpeechCard(id: 'type', sentences: [fakeSentence(1)]),
        SpeechCard(id: 'amount', sentences: [fakeSentence(2), fakeSentence(3)]),
      ],
    );

    Future<void> replayScript() async {
      await cubit.replayScript(
        audioId: 'paper-1',
        segments: segments,
        script: script,
      );
      await settle();
    }

    test('prepares, then plays the whole page with no request', () async {
      await replayScript();
      expect(cubit.state, const VoicePlaybackPreparing());

      await synthesizeEverything();

      final state = cubit.state as VoicePlaybackFile;
      expect(state.duration, const Duration(seconds: 3));
      expect(state.spans.map((span) => span.segmentId), ['type', 'amount']);
      expect(state.segmentId, 'type');
      expect(scriptSource.fetches, 0);
    });

    test('a new speed keeps the place, the card and the pause', () async {
      synthesizer.hold = null;
      await replayScript();
      player.tick(const Duration(milliseconds: 1500));
      await settle();
      await cubit.pause();
      synthesizer.sentenceDuration = const Duration(seconds: 2);

      await cubit.setSpeed(ReadingSpeed.slower);
      await settle();

      final state = cubit.state as VoicePlaybackFile;
      expect(state.position, const Duration(seconds: 3));
      expect(state.duration, const Duration(seconds: 6));
      expect(state.segmentId, 'amount');
      expect(state.isPaused, isTrue);
    });

    test('a script that cannot be synthesized is read from the text', () async {
      synthesizer
        ..hold = null
        ..failingToken = 3;

      await replayScript();

      expect(scriptSource.fetches, 1);
      expect(player.plays, 0);
      expect(cubit.state, isNot(isA<VoicePlaybackFailed>()));
    });

    test('leaving while it is synthesized plays nothing', () async {
      await replayScript();

      await cubit.stop();
      await synthesizeEverything();

      expect(cubit.state, const VoicePlaybackIdle());
      expect(synthesizer.tokens, [1]);
      expect(player.loadedPcm, isEmpty);
    });
  });

  group('speed (T39)', () {
    test('a read is synthesized at the stored speed', () async {
      await cubit.setSpeed(ReadingSpeed.faster);

      await read();

      expect(synthesizer.speeds, [ReadingSpeed.faster.multiplier]);
    });

    test('a mid-read change reaches the device tier right away', () async {
      sink.openResult = const Err(AudioPlaybackFailure());
      await read();

      await cubit.setSpeed(ReadingSpeed.faster);

      expect(device.speedCalls.last, ReadingSpeed.faster.rate);
    });

    test('a replay starts at the stored speed', () async {
      await cubit.setSpeed(ReadingSpeed.fastest);

      await cubit.replay(audioId: 'old-paper');
      await settle();

      expect(player.speedCalls.last, ReadingSpeed.fastest.multiplier);
    });
  });

  group('stopping', () {
    test('stop ends the read and releases the speaker', () async {
      await read();

      await cubit.stop();
      await settle();

      expect(cubit.state, const VoicePlaybackIdle());
      expect(sink.stops, 1);
    });

    test('stop ends a replay', () async {
      await cubit.replay(audioId: 'old-paper');
      await settle();

      await cubit.stop();
      await settle();

      expect(cubit.state, const VoicePlaybackIdle());
      expect(player.stops, 1);
    });

    test('stopping right after starting never starts the voice', () async {
      final started = cubit.readAloud(segments: segments, audioId: 'paper-1');
      final stopped = cubit.stop();
      await Future.wait([started, stopped]);
      await settle();

      expect(scriptSource.fetches, 0);
      expect(cubit.state, const VoicePlaybackIdle());
    });

    test('of two papers started together only the second is read', () async {
      final first = cubit.readAloud(segments: segments, audioId: 'paper-1');
      final second = cubit.readAloud(segments: segments, audioId: 'paper-2');
      await Future.wait([first, second]);
      await settle();

      expect(scriptSource.fetches, 1);
      expect(papers.savedScripts.keys, ['paper-2']);
    });

    test('closing right after starting never starts the voice', () async {
      final started = cubit.readAloud(segments: segments, audioId: 'paper-1');
      final closed = cubit.close();
      await Future.wait([started, closed]);
      await settle();

      expect(scriptSource.fetches, 0);
    });

    test('stop with nothing playing is a no-op', () async {
      await cubit.stop();

      expect(cubit.state, const VoicePlaybackIdle());
    });

    test('closing the cubit silences the voice', () async {
      await read();

      await cubit.close();
      await settle();

      expect(sink.stops, 1);
      expect(device.stops, greaterThanOrEqualTo(1));
    });

    test('a read that ends after the cubit closed changes nothing', () async {
      await read();
      await cubit.close();

      await synthesizeEverything();

      expect(cubit.state, isA<VoicePlaybackStreaming>());
    });
  });

  group('privacy', () {
    test('no state carries a word of the paper', () async {
      final states = <VoicePlaybackState>[];
      final sub = cubit.stream.listen(states.add);

      await read();
      await synthesizeEverything();
      await cubit.replay(audioId: 'paper-1');
      await settle();
      player.tick(const Duration(seconds: 5));
      await settle();

      expect(states, isNotEmpty);
      for (final state in states) {
        expect(state.toString(), isNot(contains('فاتورة')));
        expect(state.toString(), isNot(contains('كهرباء')));
        expect(state.toString(), isNot(contains('مية')));
      }
      await sub.cancel();
    });
  });
}
