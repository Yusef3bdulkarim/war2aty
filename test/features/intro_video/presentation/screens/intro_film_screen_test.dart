import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/localization/app_localizations.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/features/intro_video/domain/entities/film_sound.dart';
import 'package:war2aty/features/intro_video/domain/entities/video_scene.dart';
import 'package:war2aty/features/intro_video/domain/usecases/keep_screen_on.dart';
import 'package:war2aty/features/intro_video/domain/usecases/play_film_sound.dart';
import 'package:war2aty/features/intro_video/presentation/cubit/video_player_cubit.dart';
import 'package:war2aty/features/intro_video/presentation/screens/intro_film_screen.dart';
import 'package:war2aty/features/intro_video/presentation/widgets/film_scene.dart';

import '../../../../support/fakes.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/ui_audit.dart';
import '../../../../support/voice_fakes.dart';
import '../../intro_video_fakes.dart';

const _ar = ArStrings();

class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => throw FlutterError('no $key');
}

void main() {
  late int endedCount;
  late FakeFilmSoundPlayer sounds;

  setUp(() {
    endedCount = 0;
    sounds = FakeFilmSoundPlayer();
  });

  Future<void> pumpFilm(
    WidgetTester tester, {
    List<VideoScene> scenes = VideoScene.values,
    AssetBundle? bundle,
    Locale locale = AppLocalizations.arabic,
    TextScaler? textScaler,
  }) async {
    final film = BlocProvider(
      create: (_) => VideoPlayerCubit(
        speak: speakerThrough(FakeFixedLinePlayer()),
        playSound: PlayFilmSound(sounds),
        keepScreenOn: KeepScreenOn(FakeScreenWake()),
        getNarratorVoice: GetNarratorVoice(FakeNarratorVoiceStore()),
        scenes: scenes,
      ),
      child: IntroFilmScreen(onEnded: () => endedCount++),
    );
    await pumpApp(
      tester,
      bundle == null ? film : DefaultAssetBundle(bundle: bundle, child: film),
      locale: locale,
      settle: false,
      textScaler: textScaler,
    );
  }

  Future<void> loadPictures(WidgetTester tester) async {
    for (var wait = 0; wait < 100; wait++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      if (find.byType(FilmScene).evaluate().isNotEmpty) return;
    }
  }

  double? playedLine(WidgetTester tester) => tester
      .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
      .value;

  auditScreenLayout('IntroFilmScreen', (tester, locale, scaler) async {
    await pumpFilm(tester, locale: locale, textScaler: scaler);
    await loadPictures(tester);
  });

  testWidgets('the film waits for the pictures of its first page', (
    tester,
  ) async {
    await pumpFilm(tester);
    expect(find.byType(FilmScene), findsNothing);

    await loadPictures(tester);
    expect(find.byType(FilmScene), findsOneWidget);
  });

  testWidgets('a film whose pictures are missing ends at once', (tester) async {
    await pumpFilm(tester, bundle: _EmptyBundle());
    await tester.pump();

    expect(endedCount, 1);
  });

  testWidgets('the line under the film fills as the film goes on', (
    tester,
  ) async {
    await pumpFilm(tester);
    await loadPictures(tester);
    final opening = playedLine(tester);

    await tester.pump(VideoScene.app.motion * 0.9);
    await tester.pump();

    expect(opening, 0);
    expect(playedLine(tester), closeTo(0.088, 0.01));
  });

  testWidgets('a press on the film is heard once', (tester) async {
    await pumpFilm(tester, scenes: const [VideoScene.openCamera]);
    await loadPictures(tester);

    await tester.pump(VideoScene.openCamera.motion * 0.8);
    expect(sounds.played, isEmpty);

    await tester.pump(VideoScene.openCamera.motion * 0.1);
    expect(sounds.played, [FilmSound.tap]);

    await tester.pump(const Duration(milliseconds: 100));
    expect(sounds.played, [FilmSound.tap]);
  });

  testWidgets('reduced motion shows the film without its presses', (
    tester,
  ) async {
    reduceMotion(tester);
    await pumpFilm(tester, scenes: const [VideoScene.openCamera]);
    await loadPictures(tester);

    await tester.pump(VideoScene.openCamera.motion * 0.95);

    expect(find.byType(FilmScene), findsOneWidget);
    expect(sounds.played, isEmpty);
  });

  testWidgets('the close button ends the film', (tester) async {
    await pumpFilm(tester);
    await loadPictures(tester);

    await tester.tap(find.bySemanticsLabel(_ar.videoClose));
    await tester.pump();

    expect(endedCount, 1);
  });
}
