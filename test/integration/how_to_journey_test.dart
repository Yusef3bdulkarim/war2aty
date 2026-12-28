import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/app/di/service_locator.dart';
import 'package:war2aty/app/router/app_router.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/papers/usecases/save_paper.dart';
import 'package:war2aty/core/voice/voice_playback_state.dart';
import 'package:war2aty/features/home/presentation/screens/home_screen.dart';
import 'package:war2aty/features/home/presentation/widgets/how_to_button.dart';
import 'package:war2aty/features/home/presentation/widgets/how_to_card.dart';
import 'package:war2aty/features/intro_video/presentation/screens/intro_film_screen.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

const _ar = ArStrings();

void main() {
  setUp(getIt.reset);
  tearDown(getIt.reset);

  Future<void> openFromCard(AppHarness harness) async {
    await harness.tester.ensureVisible(find.byType(HowToCard));
    await harness.tester.pump();
    await harness.tester.tap(find.byType(HowToCard));
    await harness.settleFrames();
  }

  journeyTest('the film does not open by itself', (harness) async {
    await harness.settleFrames();

    expect(harness.location, AppRoutes.home);
    expect(find.byType(IntroFilmScreen), findsNothing);
  });

  journeyTest('the film opens over Home and closes back to it', (
    harness,
  ) async {
    await openFromCard(harness);
    expect(find.byType(IntroFilmScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);

    await harness.tester.tap(find.bySemanticsLabel(_ar.videoClose));
    await harness.settleFrames();

    expect(find.byType(IntroFilmScreen), findsNothing);
    expect(harness.location, AppRoutes.home);
  });

  journeyTest('the back button of the phone closes the film only', (
    harness,
  ) async {
    await openFromCard(harness);

    await harness.tester.binding.handlePopRoute();
    await harness.settleFrames();

    expect(find.byType(IntroFilmScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  journeyTest('opening the film stops the voice of the last paper', (
    harness,
  ) async {
    final paper = savedPaperWith();
    await harness.tester.runAsync(
      () => getIt<SavePaper>()(
        outcome: (
          explanation: paper.explanation,
          sessionId: paper.sessionId,
          explainSchemaVersion: paper.explainSchemaVersion,
        ),
        imagePath: harness.photoPath,
        photographedAt: paper.photographedAt,
      ),
    );
    await harness.settleFrames();
    final listen = find.text(_ar.paperRowPlayLabel);
    await harness.tester.ensureVisible(listen);
    await harness.tester.pump();
    await harness.tester.tap(listen);
    await harness.settleFrames();

    await harness.tester.ensureVisible(find.byType(HowToButton));
    await harness.tester.pump();
    await harness.tester.tap(find.byType(HowToButton));
    await harness.settleFrames();

    expect(find.byType(IntroFilmScreen), findsOneWidget);
    expect(harness.voice.cubit.state, const VoicePlaybackIdle());
  });
}
