import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/app/di/service_locator.dart';
import 'package:war2aty/core/audio/reading_speed_cubit.dart';
import 'package:war2aty/core/audio/usecases/get_default_reading_speed.dart';
import 'package:war2aty/core/audio/usecases/next_reading_speed.dart';
import 'package:war2aty/core/audio/usecases/open_system_tts_settings.dart';
import 'package:war2aty/core/audio/usecases/set_default_reading_speed.dart';
import 'package:war2aty/core/voice/voice_playback_cubit.dart';
import 'package:war2aty/features/paper/presentation/cubit/paper_voice_failure_cubit.dart';

import 'fakes.dart';
import 'voice_fakes.dart';
import 'voice_playback_rig.dart';

void registerPaperCardsVoice() {
  getIt
    ..registerFactory<VoicePlaybackCubit>(() {
      final rig = VoicePlaybackRig();
      addTearDown(() => unawaited(rig.dispose()));
      return rig.cubit;
    })
    ..registerFactory<PaperVoiceFailureCubit>(
      () => PaperVoiceFailureCubit(
        speakerThrough(FakeFixedLinePlayer()),
        OpenSystemTtsSettings(
          FakeSystemTtsSettings(),
          FakeTextToSpeechService(),
        ),
      ),
    );
}

Widget withReadingSpeed(Widget app) {
  final store = FakeDefaultReadingSpeedStore();
  return BlocProvider<ReadingSpeedCubit>(
    create: (_) => ReadingSpeedCubit(
      GetDefaultReadingSpeed(store),
      SetDefaultReadingSpeed(store),
      const NextReadingSpeed(),
    ),
    child: app,
  );
}
