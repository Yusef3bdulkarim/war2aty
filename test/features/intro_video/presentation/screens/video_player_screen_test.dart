import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/localization/app_localizations.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/features/intro_video/domain/entities/video_scene.dart';
import 'package:war2aty/features/intro_video/domain/usecases/play_film_sound.dart';
import 'package:war2aty/features/intro_video/presentation/cubit/video_player_cubit.dart';
import 'package:war2aty/features/intro_video/presentation/screens/video_player_screen.dart';

import '../../../../support/fakes.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/ui_audit.dart';
import '../../../../support/voice_fakes.dart';
import '../../film_sound_fakes.dart';

const _ar = ArStrings();

void main() {
  late Map<VideoScene, double> shown;
  late int endedCount;

  setUp(() {
    shown = {};
    endedCount = 0;
  });

  Future<void> pumpVideo(
    WidgetTester tester, {
    Locale locale = AppLocalizations.arabic,
    TextScaler? textScaler,
  }) async {
    final cubit = VideoPlayerCubit(
      speak: speakerThrough(FakeFixedLinePlayer()),
      playSound: PlayFilmSound(FakeFilmSoundPlayer()),
      getNarratorVoice: GetNarratorVoice(FakeNarratorVoiceStore()),
      scenes: const [VideoScene.app, VideoScene.openCamera],
    );
    await pumpApp(
      tester,
      BlocProvider(
        create: (_) => cubit..start(),
        child: VideoPlayerScreen(
          onEnded: () => endedCount++,
          sceneBuilder: (scene, progress) => AnimatedBuilder(
            animation: progress,
            builder: (_, _) {
              shown[scene] = progress.value;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
      locale: locale,
      settle: false,
      textScaler: textScaler,
    );
    await tester.pump();
  }

  Future<void> play(WidgetTester tester, Duration duration) async {
    for (var played = Duration.zero; played < duration;) {
      const step = Duration(milliseconds: 100);
      await tester.pump(step);
      played += step;
    }
  }

  auditScreenLayout(
    'VideoPlayerScreen',
    (tester, locale, scaler) =>
        pumpVideo(tester, locale: locale, textScaler: scaler),
  );

  testWidgets('the scenes play one after the other, then the video ends', (
    tester,
  ) async {
    await pumpVideo(tester);
    expect(shown.keys, [VideoScene.app]);

    await play(tester, VideoScene.app.motion * 1.2);
    expect(shown.keys, [VideoScene.app, VideoScene.openCamera]);
    expect(endedCount, 0);

    await play(tester, VideoScene.openCamera.motion * 1.2);
    expect(endedCount, 1);
  });

  testWidgets('a paused scene stands still and goes on from its place', (
    tester,
  ) async {
    await pumpVideo(tester);
    await play(tester, const Duration(seconds: 1));

    await tester.tap(find.bySemanticsLabel(_ar.videoPause));
    await tester.pump();
    final heldAt = shown[VideoScene.app]!;
    await play(tester, const Duration(seconds: 5));
    expect(shown[VideoScene.app], heldAt);

    await tester.tap(find.bySemanticsLabel(_ar.videoResume));
    await play(tester, const Duration(milliseconds: 500));
    expect(shown[VideoScene.app], greaterThan(heldAt));
    expect(shown.keys, [VideoScene.app]);
  });

  testWidgets('the skip button ends the video', (tester) async {
    await pumpVideo(tester);

    await tester.tap(find.bySemanticsLabel(_ar.videoSkip));
    await tester.pump();

    expect(endedCount, 1);
  });

  testWidgets('the back button of the phone ends the video', (tester) async {
    await pumpVideo(tester);

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(endedCount, 1);
  });

  testWidgets('reduced motion shows still scenes and still moves on', (
    tester,
  ) async {
    reduceMotion(tester);
    await pumpVideo(tester);
    final still = shown[VideoScene.app];

    await play(tester, const Duration(seconds: 1));
    expect(shown[VideoScene.app], still);

    await play(tester, VideoScene.app.motion);
    expect(shown.keys, contains(VideoScene.openCamera));
  });
}
