import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/app/di/service_locator.dart';
import 'package:war2aty/app/router/app_router.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/features/capture/domain/entities/capture_source.dart';
import 'package:war2aty/features/explain/data/datasources/edge_function_explain_remote_data_source.dart';
import 'package:war2aty/features/explain/domain/entities/paper_failure_kind.dart';

import '../support/app_harness.dart';

const _ar = ArStrings();

Future<void> _pumpFrames(WidgetTester tester, [int frames = 6]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump();
  }
}

Future<void> _scanAndConfirmCrop(AppHarness harness) async {
  final tester = harness.tester;
  await tester.tap(find.text(_ar.homeScanTitle));
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel(_ar.cameraShutterLabel));
  await _pumpFrames(tester);
  await tester.tap(find.text(_ar.cropContinue));
  await _pumpFrames(tester);
}

void main() {
  setUp(getIt.reset);
  tearDown(getIt.reset);

  journeyTest(
    'offline before capture: the gate lands on the offline page, the camera '
    'never opens',
    boot: (tester) => bootApp(tester, connected: false),
    (harness) async {
      await harness.tester.tap(find.text(_ar.homeScanTitle));
      await harness.tester.pumpAndSettle();

      expect(
        harness.location,
        AppRoutes.paperFailureWith(
          PaperFailureKind.offline,
          source: CaptureSource.camera,
        ),
      );
      expect(find.text(_ar.analysisNoInternetTitle), findsOneWidget);
      expect(harness.camera.initializeCount, 0);
      expect(harness.backend.countOf(kExplainDocumentPath), 0);
    },
  );

  journeyTest(
    'service off: the gate lands on the service problem page, the camera '
    'never opens',
    boot: (tester) => bootApp(tester, explainEnabled: false),
    (harness) async {
      await harness.tester.tap(find.text(_ar.homeScanTitle));
      await harness.tester.pumpAndSettle();

      expect(
        harness.location,
        AppRoutes.paperFailureWith(
          PaperFailureKind.serviceProblem,
          source: CaptureSource.camera,
        ),
      );
      expect(find.text(_ar.analysisFailedTitle), findsOneWidget);
      expect(harness.camera.initializeCount, 0);
      expect(harness.backend.countOf(kExplainDocumentPath), 0);
    },
  );

  journeyTest(
    'daily limit: the refused explain lands on the limit page and spends '
    'nothing',
    boot: (tester) => bootApp(tester, usedToday: 3),
    (harness) async {
      harness.backend.reply(
        kExplainDocumentPath,
        EdgeReply.error(
          429,
          'DAILY_LIMIT_REACHED',
          details: {
            'reset_at': DateTime.now()
                .toUtc()
                .add(const Duration(hours: 5))
                .toIso8601String(),
          },
        ),
      );

      await _scanAndConfirmCrop(harness);
      await harness.settleExplainRun();

      expect(
        harness.location,
        AppRoutes.paperFailureWith(PaperFailureKind.limitReached),
      );
      expect(find.text(_ar.analysisLimitReachedTitle), findsOneWidget);
      expect(find.text(_ar.actionRetry), findsNothing);
      expect(harness.backend.usedToday, 3);
      expect(await harness.savedPapers(), isEmpty);
    },
  );

  journeyTest('a day used up for everyone says so and costs the user no slot', (
    harness,
  ) async {
    harness.backend.replyOnce(
      kExplainDocumentPath,
      EdgeReply.error(429, 'GLOBAL_CAPACITY_REACHED'),
    );

    await _scanAndConfirmCrop(harness);
    await harness.settleExplainRun();

    expect(
      harness.location,
      AppRoutes.paperFailureWith(PaperFailureKind.serviceUsedUp),
    );
    expect(find.text(_ar.paperServiceUsedUpTitle), findsOneWidget);
    expect(harness.backend.usedToday, 0);
  });

  journeyTest(
    'a timed-out explain costs no slot, and retry runs it again to the paper',
    (harness) async {
      harness.backend.replyOnce(
        kExplainDocumentPath,
        const EdgeReply.transportFailure(DioExceptionType.receiveTimeout),
      );

      await _scanAndConfirmCrop(harness);
      await harness.settleExplainRun();

      expect(
        harness.location,
        AppRoutes.paperFailureWith(PaperFailureKind.serviceProblem),
      );
      expect(find.text(_ar.analysisFailedTitle), findsOneWidget);
      expect(harness.backend.usedToday, 0);
      expect(await harness.savedPapers(), isEmpty);

      await harness.tester.tap(find.text(_ar.actionRetry));
      await _pumpFrames(harness.tester);
      expect(harness.explainRunning, isTrue);
      await harness.settleExplainRun();

      final papers = await harness.savedPapers();
      expect(papers, hasLength(1));
      expect(
        harness.location,
        AppRoutes.paperWith(papers.single.id, fresh: true),
      );
      expect(harness.backend.countOf(kExplainDocumentPath), 2);
      expect(harness.backend.usedToday, 1);
      expect(harness.backend.unexpectedPaths, isEmpty);
      expect(harness.tester.takeException(), isNull);
    },
  );
}
