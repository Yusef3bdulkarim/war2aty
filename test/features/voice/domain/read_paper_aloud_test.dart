import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/audio/reading_speed.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/result/result.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';
import 'package:war2aty/features/voice/domain/entities/speech_script.dart';
import 'package:war2aty/features/voice/domain/entities/spoken_card_span.dart';
import 'package:war2aty/features/voice/domain/entities/voice_engine.dart';
import 'package:war2aty/features/voice/domain/entities/voice_read_event.dart';
import 'package:war2aty/features/voice/domain/entities/voice_read_outcome.dart';
import 'package:war2aty/features/voice/domain/entities/voice_segment.dart';
import 'package:war2aty/features/voice/domain/usecases/build_voice_turn_text.dart';
import 'package:war2aty/features/voice/domain/usecases/read_paper_aloud.dart';

import '../../../support/voice_fakes.dart';

void main() {
  const segments = [
    VoiceSegment(id: 'type', text: 'فاتورة كهرباء.'),
    VoiceSegment(id: 'amount', text: 'المطلوب مية جنيه. وآخر موعد بكرة.'),
  ];
  final script = SpeechScript(
    schemaVersion: '1.0',
    cards: [
      SpeechCard(id: 'type', sentences: [fakeSentence(1)]),
      SpeechCard(id: 'amount', sentences: [fakeSentence(2), fakeSentence(3)]),
    ],
  );

  late FakeSpeechScriptSource scriptSource;
  late FakeSpeechSynthesizer synthesizer;
  late FakeNarratorVoiceStore voiceStore;
  late FakePcmSink sink;
  late FakeDeviceVoiceReader device;
  late ReadPaperAloud readPaperAloud;
  late List<VoiceReadEvent> events;
  StreamSubscription<VoiceReadEvent>? subscription;

  setUp(() {
    scriptSource = FakeSpeechScriptSource()..script = script;
    synthesizer = FakeSpeechSynthesizer();
    voiceStore = FakeNarratorVoiceStore();
    sink = FakePcmSink();
    device = FakeDeviceVoiceReader()..finish(const Ok(Duration(seconds: 30)));
    events = [];
    readPaperAloud = ReadPaperAloud(
      scriptSource: scriptSource,
      synthesizer: synthesizer,
      getNarratorVoice: GetNarratorVoice(voiceStore),
      sink: sink,
      deviceReader: device,
      drainGrace: Duration.zero,
    );
  });

  tearDown(() async {
    await subscription?.cancel();
    subscription = null;
    await sink.dispose();
    await device.dispose();
  });

  Future<void> settle() async {
    for (var i = 0; i < 12; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> start() async {
    subscription = readPaperAloud(segments: segments).listen(events.add);
    await settle();
  }

  List<VoiceEngine> enginesStarted() => [
    for (final event in events.whereType<VoiceReadStarted>()) event.engine,
  ];

  VoiceReadOutcome outcome() =>
      events.whereType<VoiceReadCompleted>().single.outcome;

  void expectReadByDeviceFromTheStart() {
    expect(device.reads, 1);
    expect(device.turn!.text, const BuildVoiceTurnText()(segments).text);
    expect(outcome().engine, VoiceEngine.deviceTts);
    expect(sink.stops, 1);
  }

  test('reads every sentence in order with exact spans', () async {
    await start();

    expect(enginesStarted(), [VoiceEngine.onDevice]);
    expect(synthesizer.tokens, [1, 2, 3]);
    expect(sink.writes, 3);
    expect(
      events.whereType<VoiceReadPositionChanged>().map((e) => e.segmentId),
      containsAllInOrder(<String>['amount', 'amount']),
    );
    expect(
      outcome(),
      VoiceReadOutcome(
        engine: VoiceEngine.onDevice,
        duration: const Duration(seconds: 3),
        verified: true,
        audioSaved: false,
        spans: const [
          SpokenCardSpan(
            segmentId: 'type',
            start: Duration.zero,
            end: Duration(seconds: 1),
            exact: true,
          ),
          SpokenCardSpan(
            segmentId: 'amount',
            start: Duration(seconds: 1),
            end: Duration(seconds: 3),
            exact: true,
          ),
        ],
      ),
    );
    expect(sink.stops, 1);
    expect(device.reads, 0);
  });

  test('plays the first sentence with only the next one synthesized', () async {
    sink.blockedWrite = Completer<void>();

    await start();

    expect(sink.writes, 1);
    expect(synthesizer.tokens, [1, 2]);
  });

  test('a speed change reaches the first sentence not synthesized yet, '
      'through the model and not the speaker', () async {
    await readPaperAloud.setSpeed(ReadingSpeed.slower);
    final firstWrite = sink.blockedWrite = Completer<void>();
    await start();

    await readPaperAloud.setSpeed(ReadingSpeed.fastest);
    firstWrite.complete();
    await settle();

    expect(synthesizer.speeds, [0.75, 0.75, 1.5]);
    expect(sink.speedCalls, isEmpty);
  });

  test('reads in the voice the user picked', () async {
    voiceStore.voice = NarratorVoice.male;

    await start();

    expect(synthesizer.voices.toSet(), {NarratorVoice.male});
  });

  test('a paused reading waits for resume before it ends', () async {
    synthesizer.sentenceDuration = const Duration(seconds: 1);
    sink.playsWhatIsWritten = false;
    await start();
    sink.tick(const Duration(milliseconds: 2990));

    expect(await readPaperAloud.pause(), isTrue);
    expect(sink.pauses, 1);
    expect(await readPaperAloud.pause(), isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(events.whereType<VoiceReadCompleted>(), isEmpty);

    expect(await readPaperAloud.resume(), isTrue);
    expect(sink.resumes, 1);
    sink.tick(const Duration(seconds: 3));
    await settle();
    expect(outcome().engine, VoiceEngine.onDevice);
  });

  test('cancelling releases the speaker at once and reads no more', () async {
    final write = sink.blockedWrite = Completer<void>();
    await start();

    await subscription!.cancel();
    expect(sink.stops, 1);

    write.complete();
    await settle();
    expect(sink.stops, 1);
    expect(sink.writes, 1);
    expect(device.reads, 0);
    expect(await readPaperAloud.pause(), isFalse);
  });

  group('the device voice reads the page when', () {
    test('the speaker cannot be opened', () async {
      sink.openResult = const Err(AudioPlaybackFailure());

      await start();

      expect(scriptSource.fetches, 0);
      expect(device.reads, 1);
      expect(enginesStarted(), [VoiceEngine.deviceTts]);
    });

    test('the script cannot be fetched', () async {
      scriptSource.failure = const NoInternetFailure();

      await start();

      expectReadByDeviceFromTheStart();
      expect(enginesStarted(), [VoiceEngine.deviceTts]);
    });

    test('the script has nothing to read', () async {
      scriptSource.script = const SpeechScript(
        schemaVersion: '1.0',
        cards: [SpeechCard(id: 'type', sentences: [])],
      );

      await start();

      expectReadByDeviceFromTheStart();
    });

    test('the model cannot load', () async {
      synthesizer.prepareResult = const Err(TtsFailure());

      await start();

      expectReadByDeviceFromTheStart();
    });

    test('the speaker breaks while a sentence is written', () async {
      sink.throwsOnWrite = true;

      await start();

      expectReadByDeviceFromTheStart();
    });

    test('a sentence fails after some of the page was heard', () async {
      synthesizer.failingToken = 3;

      await start();

      expect(sink.writes, 2);
      expect(enginesStarted(), [VoiceEngine.onDevice, VoiceEngine.deviceTts]);
      expectReadByDeviceFromTheStart();
    });
  });

  test('a page no voice can read ends in the device failure', () async {
    scriptSource.failure = const NoInternetFailure();
    device.finish(const Err(NoArabicVoiceFailure()));

    await start();

    expect(events.last, const VoiceReadFailed(NoArabicVoiceFailure()));
  });
}
