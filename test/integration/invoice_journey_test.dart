import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/app/di/service_locator.dart';
import 'package:war2aty/app/router/app_router.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/network/interceptors/request_id_interceptor.dart';
import 'package:war2aty/features/capture/presentation/screens/camera_capture_screen.dart';
import 'package:war2aty/features/explain/data/datasources/edge_function_explain_remote_data_source.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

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

  journeyTest('the app boots over the real dependency graph onto Home', (
    harness,
  ) async {
    expect(harness.location, AppRoutes.home);
    expect(find.text(_ar.homeScanTitle), findsOneWidget);
    expect(harness.tester.takeException(), isNull);
  });

  journeyTest('the gate opens the camera when online and the service is on', (
    harness,
  ) async {
    await harness.tester.tap(find.text(_ar.homeScanTitle));
    await harness.tester.pumpAndSettle();

    expect(find.byType(CameraCaptureScreen), findsOneWidget);
    expect(harness.camera.initializeCount, 1);
    expect(find.byKey(FakeCameraPreview.key), findsOneWidget);
  });

  journeyTest('the shutter lands on the crop screen for the captured photo', (
    harness,
  ) async {
    await harness.tester.tap(find.text(_ar.homeScanTitle));
    await harness.tester.pumpAndSettle();
    await harness.tester.tap(find.bySemanticsLabel(_ar.cameraShutterLabel));
    await _pumpFrames(harness.tester);

    expect(harness.camera.captureCount, 1);
    expect(harness.location, AppRoutes.previewWith(harness.photoPath));
  });

  journeyTest(
    'Home → gate → crop → waiting → the saved paper opens and reads aloud',
    (harness) async {
      await _scanAndConfirmCrop(harness);
      await harness.settleExplainRun();

      final papers = await harness.savedPapers();
      expect(papers, hasLength(1));
      expect(papers.single.title, 'فاتورة كهرباء');
      expect(
        harness.location,
        AppRoutes.paperWith(papers.single.id, fresh: true),
      );
      expect(find.text('فاتورة كهرباء'), findsWidgets);
      expect(harness.voice.liveReadsStarted, 1);

      final call = harness.backend.callsTo(kExplainDocumentPath).single;
      expect(call.headers['apikey'], isNotNull);
      expect(call.headers['Authorization'], startsWith('Bearer '));
      expect(call.headers[kRequestIdHeader], isNotNull);
      expect(call.body!['explain_schema_version'], '1.0');
      expect(call.body!['image'], isA<Map<String, dynamic>>());
      expect(call.body!.keys, isNot(contains('ocr_text')));

      expect(harness.backend.usedToday, 1);
      expect(harness.paperImages.stored.keys, [papers.single.id]);
      expect(harness.cleanup.deleteCalls, isNotEmpty);
      expect(harness.backend.unexpectedPaths, isEmpty);
      expect(harness.tester.takeException(), isNull);
    },
  );

  journeyTest('the paper screen back button returns to Home', (harness) async {
    await _scanAndConfirmCrop(harness);
    await harness.settleExplainRun();

    await harness.tester.tap(find.byTooltip(_ar.analysisResultBackLabel));
    await harness.tester.pumpAndSettle();

    expect(harness.location, AppRoutes.home);
    expect(harness.tester.takeException(), isNull);
  });

  journeyTest(
    'back during waiting leaves for Home and the paper is still saved',
    (harness) async {
      final tester = harness.tester;
      await _scanAndConfirmCrop(harness);

      expect(harness.location, AppRoutes.paperWaiting);

      await tester.binding.handlePopRoute();
      await _pumpFrames(tester);

      expect(harness.location, AppRoutes.home);

      expect(harness.explainRunning, isTrue);

      await harness.settleExplainRun();

      expect(harness.location, AppRoutes.home);
      expect(await harness.savedPapers(), hasLength(1));
      expect(harness.backend.countOf(kExplainDocumentPath), 1);
      expect(harness.backend.usedToday, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
