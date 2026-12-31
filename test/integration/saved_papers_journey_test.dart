import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/app/di/service_locator.dart';
import 'package:war2aty/app/router/app_router.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/papers/usecases/save_paper.dart';
import 'package:war2aty/core/voice/voice_line.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

const _ar = ArStrings();

void main() {
  setUp(getIt.reset);
  tearDown(getIt.reset);

  Future<String> openSavedPaper(AppHarness harness) async {
    final tester = harness.tester;
    final paper = savedPaperWith();
    await tester.runAsync(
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
    await tester.tap(find.text(_ar.navDocuments));
    await tester.pumpAndSettle();
    await tester.tap(find.text('فاتورة كهرباء'));
    await harness.settleFrames();
    return (await harness.savedPapers()).single.id;
  }

  journeyTest('a saved paper opens from the list and goes back to it', (
    harness,
  ) async {
    final id = await openSavedPaper(harness);
    expect(harness.location, AppRoutes.paperWith(id));

    await harness.tester.tap(find.byTooltip(_ar.analysisResultBackLabel));
    await harness.settleFrames();

    expect(harness.location, AppRoutes.saved);
    expect(find.text('فاتورة كهرباء'), findsOneWidget);
  });

  journeyTest('deleting the last paper returns to an empty list and only the '
      'delete is spoken', (harness) async {
    final tester = harness.tester;
    await openSavedPaper(harness);

    await tester.ensureVisible(find.text(_ar.paperDeleteLabel));
    await tester.tap(find.text(_ar.paperDeleteLabel));
    await harness.settleFrames();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(_ar.paperDeleteLabel),
      ),
    );
    await harness.settleFrames();

    expect(harness.location, AppRoutes.saved);
    expect(await harness.savedPapers(), isEmpty);
    expect(find.text(_ar.documentsEmptyTitle), findsOneWidget);
    expect(
      harness.fixedLines.played.last,
      VoiceLine.docsDeleteDone.assetPathIn(NarratorVoice.female),
    );
  });

  journeyTest('photographing from the empty list checks the connection first', (
    harness,
  ) async {
    await harness.tester.tap(find.text(_ar.navDocuments));
    await harness.tester.pumpAndSettle();

    await harness.tester.tap(find.text(_ar.documentsEmptyCta));
    await harness.settleFrames();

    expect(harness.location, startsWith(AppRoutes.paperFailure));
    expect(harness.camera.initializeCount, 0);
  }, boot: (tester) => bootApp(tester, connected: false));
}
