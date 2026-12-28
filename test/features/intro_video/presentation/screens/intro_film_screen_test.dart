import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/localization/app_localizations.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/features/intro_video/domain/entities/video_scene.dart';
import 'package:war2aty/features/intro_video/presentation/cubit/video_player_cubit.dart';
import 'package:war2aty/features/intro_video/presentation/screens/intro_film_screen.dart';
import 'package:war2aty/features/intro_video/presentation/widgets/film_scene.dart';

import '../../../../support/fakes.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/ui_audit.dart';
import '../../../../support/voice_fakes.dart';

const _ar = ArStrings();

class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => throw FlutterError('no $key');
}

void main() {
  late int endedCount;

  setUp(() => endedCount = 0);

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

  Brightness? statusIcons(WidgetTester tester) => tester
      .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.descendant(
          of: find.byType(FilmScene),
          matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        ),
      )
      .value
      .statusBarIconBrightness;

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

  testWidgets('the icons of the phone stay readable over a dark page', (
    tester,
  ) async {
    await pumpFilm(
      tester,
      scenes: const [VideoScene.openCamera, VideoScene.takePhoto],
    );
    await loadPictures(tester);
    expect(statusIcons(tester), Brightness.dark);

    await tester.pump(VideoScene.openCamera.motion * 0.95);
    await tester.pump();
    expect(statusIcons(tester), Brightness.light);
  });

  testWidgets('the skip button sits above the film', (tester) async {
    await pumpFilm(tester);
    await loadPictures(tester);

    await tester.tap(find.bySemanticsLabel(_ar.videoSkip));
    await tester.pump();

    expect(endedCount, 1);
  });
}
