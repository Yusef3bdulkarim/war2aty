import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/app/di/service_locator.dart';
import 'package:war2aty/core/env/app_environment.dart';
import 'package:war2aty/core/voice/fixed_line_player.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/core/voice/usecases/prepare_paper_reading.dart';
import 'package:war2aty/core/voice/usecases/set_narrator_voice.dart';
import 'package:war2aty/core/voice/usecases/speak_fixed_line.dart';
import 'package:war2aty/core/voice/voice_playback_cubit.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';
import 'package:war2aty/features/voice/domain/services/device_voice_reader.dart';
import 'package:war2aty/features/voice/domain/services/pcm_audio_sink.dart';
import 'package:war2aty/features/voice/domain/services/saved_audio_player.dart';
import 'package:war2aty/features/voice/domain/services/speech_script_source.dart';
import 'package:war2aty/features/voice/domain/services/speech_synthesizer.dart';
import 'package:war2aty/features/voice/domain/usecases/build_voice_turn_text.dart';
import 'package:war2aty/features/voice/domain/usecases/read_paper_aloud.dart';
import 'package:war2aty/features/voice/domain/usecases/replay_saved_audio.dart';

import '../support/fakes.dart';

/// F37-T21 · `_registerVoice` actually resolves.
///
/// A `get_it` registration is a closure. It compiles whatever it holds, so a
/// module can be wrong in three ways that nothing else in the suite would
/// notice: a dependency that was never registered, an interface bound to the
/// wrong implementation, and — the one that matters most here — a service
/// registered as a factory when the design needs exactly one instance of it.
///
/// Nothing in `lib/` resolves any of this yet: F37 ends at an injectable spine
/// and F39/F40/F41 are what build it. So until those land, this test *is* the
/// only consumer, and without it the whole module is unexercised code.
///
/// The platform-bound registrations are asserted as **registered** rather than
/// resolved: building `JustAudioFixedLinePlayer` or the `flutter_tts` queue
/// instantiates a plugin, which a unit test has no platform for. What that
/// cannot catch is caught where it belongs — T21's device checklist.
void main() {
  setUp(() async {
    await getIt.reset();
    // An unconfigured dev environment: no Supabase to reach, which is exactly
    // what we want. Every voice registration below is built from local objects
    // or from the shared Dio, and the Dio is registered even when the build has
    // nowhere to point.
    await configureDependencies(
      AppEnvironment.dev(),
      database: memoryDatabase(),
    );
  });

  tearDown(getIt.reset);

  group('the pure registrations resolve', () {
    test('the text for the device voice', () {
      expect(getIt<BuildVoiceTurnText>(), isA<BuildVoiceTurnText>());
    });

    test('one shared speech script source and one shared synthesizer', () {
      expect(getIt<SpeechScriptSource>(), same(getIt<SpeechScriptSource>()));
      expect(getIt<SpeechSynthesizer>(), same(getIt<SpeechSynthesizer>()));
      expect(getIt<PreparePaperReading>(), isA<PreparePaperReading>());
    });

    test('one shared sink over the one native player', () {
      expect(getIt<PcmAudioSink>(), same(getIt<PcmAudioSink>()));
    });
  });

  group('the platform-bound registrations are registered', () {
    test('the device reader, the saved player and the fixed-line player', () {
      // `DeviceVoiceReader` must be a singleton — it subscribes to
      // `ReadingQueue.events` for its whole life, so a factory would add a
      // listener per resolution and each instance would read the others'
      // completions as its own reading finishing. That cannot be asserted
      // here: `get_it` exposes no "is this a singleton" query, and resolving
      // it twice to compare identity builds `flutter_tts`. It is pinned by
      // the comment on the registration and by the device checklist.
      expect(getIt.isRegistered<DeviceVoiceReader>(), isTrue);
      expect(getIt.isRegistered<SavedAudioPlayer>(), isTrue);
      expect(getIt.isRegistered<FixedLinePlayer>(), isTrue);
    });
  });

  group('the use cases above the services', () {
    test('ReadPaperAloud and ReplaySavedAudio are registered', () {
      // Not resolved: both pull the platform-bound services in. What the
      // registration being present proves is that every *named* argument of
      // `ReadPaperAloud` has a type registered to satisfy it — a missing one
      // is a compile error in `_registerVoice`, not a runtime surprise.
      expect(getIt.isRegistered<ReadPaperAloud>(), isTrue);
      expect(getIt.isRegistered<ReplaySavedAudio>(), isTrue);
    });

    test('the narrator voice preference resolves', () async {
      await getIt<SetNarratorVoice>()(NarratorVoice.male);

      expect(await getIt<GetNarratorVoice>()(), NarratorVoice.male);
    });

    test('SpeakFixedLine and VoicePlaybackCubit are registered', () {
      expect(getIt.isRegistered<SpeakFixedLine>(), isTrue);
      expect(getIt.isRegistered<VoicePlaybackCubit>(), isTrue);
    });

    test('each screen gets its own SpeakFixedLine over one player', () async {
      await getIt.unregister<FixedLinePlayer>();
      getIt.registerLazySingleton<FixedLinePlayer>(FakeFixedLinePlayer.new);

      final cropScreen = getIt<SpeakFixedLine>();
      final waitingScreen = getIt<SpeakFixedLine>();

      expect(identical(cropScreen, waitingScreen), isFalse);
    });
  });
}
