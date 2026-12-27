import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/app/di/service_locator.dart';
import 'package:war2aty/app/router/app_router.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/papers/usecases/save_paper.dart';
import 'package:war2aty/core/voice/voice_playback_state.dart';
import 'package:war2aty/features/home/presentation/widgets/how_to_card.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

const _ar = ArStrings();

void main() {
  setUp(getIt.reset);
  tearDown(getIt.reset);

  Future<void> savePaper(AppHarness harness) async {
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
  }

  Future<void> listenOnHome(AppHarness harness) async {
    final listen = find.text(_ar.paperRowPlayLabel);
    await harness.tester.ensureVisible(listen);
    await harness.tester.pump();
    await harness.tester.tap(listen);
    await harness.settleFrames();
    expect(harness.voice.cubit.state, isNot(const VoicePlaybackIdle()));
  }

  journeyTest('the first saved paper takes the place of the video card', (
    harness,
  ) async {
    expect(find.byType(HowToCard), findsOneWidget);

    await savePaper(harness);

    expect(find.byType(HowToCard), findsNothing);
    expect(find.text('فاتورة كهرباء'), findsOneWidget);
  });

  journeyTest('the last paper opens from Home and goes back to it', (
    harness,
  ) async {
    await savePaper(harness);
    final id = (await harness.savedPapers()).single.id;

    await harness.tester.ensureVisible(find.text(_ar.paperDetailsAction));
    await harness.tester.pump();
    await harness.tester.tap(find.text(_ar.paperDetailsAction));
    await harness.settleFrames();
    expect(harness.location, AppRoutes.paperWith(id));

    await harness.tester.tap(find.byTooltip(_ar.analysisResultBackLabel));
    await harness.settleFrames();

    expect(harness.location, AppRoutes.home);
  });

  journeyTest('leaving Home stops the voice of the last paper', (
    harness,
  ) async {
    await savePaper(harness);
    await listenOnHome(harness);

    await harness.tester.tap(find.text(_ar.navReminders));
    await harness.settleFrames();

    expect(harness.voice.cubit.state, const VoicePlaybackIdle());
  });

  journeyTest('photographing a paper stops the voice of the last one', (
    harness,
  ) async {
    await savePaper(harness);
    await listenOnHome(harness);

    await harness.tester.ensureVisible(find.text(_ar.homeScanTitle));
    await harness.tester.pump();
    await harness.tester.tap(find.text(_ar.homeScanTitle));
    await harness.settleFrames();

    expect(harness.voice.cubit.state, const VoicePlaybackIdle());
  });
}
