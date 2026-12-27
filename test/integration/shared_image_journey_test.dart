import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/app/di/service_locator.dart';
import 'package:war2aty/app/router/app_router.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/voice/voice_line.dart';
import 'package:war2aty/features/bootstrap/presentation/screens/launch_screen.dart';
import 'package:war2aty/features/bootstrap/presentation/widgets/launch_landing.dart';
import 'package:war2aty/features/capture/domain/entities/captured_photo.dart';
import 'package:war2aty/features/capture/presentation/screens/image_preview_screen.dart';
import 'package:war2aty/features/capture/presentation/screens/shared_image_opening_screen.dart';
import 'package:war2aty/features/explain/data/datasources/edge_function_explain_remote_data_source.dart';
import 'package:war2aty/features/explain/domain/entities/paper_failure_kind.dart';

import '../support/app_harness.dart';

const _ar = ArStrings();
const _shared = CapturedPhoto('/tmp/shared_images/first.jpg');
const _sharedNext = CapturedPhoto('/tmp/shared_images/second.jpg');

String _cropOf(CapturedPhoto photo) =>
    AppRoutes.previewWith(photo.path, shared: true);

final _offlinePage = AppRoutes.paperFailureWith(
  PaperFailureKind.offline,
  shared: true,
);

extension on AppHarness {
  Future<void> share(CapturedPhoto photo) async {
    sharedImages.share(photo);
    await settleFrames();
  }

  Future<void> pressBack() async {
    await tester.binding.handlePopRoute();
    await settleFrames();
  }

  Future<void> continueFromCrop() async {
    await tester.tap(find.text(_ar.cropContinue));
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
  }

  bool hasSaid(VoiceLine line) =>
      fixedLines.played.any((asset) => asset.contains(line.id));

  List<String> get deletedFiles => [
    for (final call in cleanup.deleteCalls) ...call,
  ];
}

void main() {
  setUp(getIt.reset);
  tearDown(getIt.reset);

  journeyTest(
    'a share that opens the app lands on the crop screen',
    boot: (tester) => bootApp(tester, openedByShare: true),
    (harness) async {
      await harness.settleFrames();

      expect(
        harness.location,
        AppRoutes.previewWith(harness.photoPath, shared: true),
      );
      expect(find.byType(ImagePreviewScreen), findsOneWidget);
    },
  );

  journeyTest(
    'the launch fades, and does not land on the camera tile, for a share',
    boot: (tester) =>
        bootApp(tester, openedByShare: true, stopsAtFirstFrame: true),
    (harness) async {
      var landed = false;
      for (var frame = 0; frame < 180; frame++) {
        await harness.tester.pump(const Duration(milliseconds: 16));
        landed |= find.byType(LaunchLanding).evaluate().isNotEmpty;
      }

      expect(landed, isFalse);
    },
  );

  journeyTest(
    'a share that opens the app shows the crop as soon as the launch fades',
    boot: (tester) =>
        bootApp(tester, openedByShare: true, stopsAtFirstFrame: true),
    (harness) async {
      while (find.byType(LaunchScreen).evaluate().isNotEmpty) {
        await harness.tester.pump(const Duration(milliseconds: 16));
        final isFading = harness.tester
            .widgetList<FadeTransition>(
              find.ancestor(
                of: find.byType(LaunchScreen),
                matching: find.byType(FadeTransition),
              ),
            )
            .any((fade) => fade.opacity.value < 1);
        if (isFading) {
          expect(find.byType(ImagePreviewScreen), findsOneWidget);
          expect(find.text(_ar.homeScanTitle), findsNothing);
        }
      }

      expect(find.byType(ImagePreviewScreen), findsOneWidget);
    },
  );

  journeyTest('Home is gone from the first frame after a share arrives', (
    harness,
  ) async {
    harness.sharedImages.gate = Completer<void>();
    harness.sharedImages.share(_shared);
    await harness.tester.pump();
    await harness.tester.pump();

    expect(find.byType(SharedImageOpeningScreen), findsOneWidget);
    expect(find.text(_ar.homeScanTitle), findsNothing);

    harness.sharedImages.gate!.complete();
    await harness.tester.pump();
    await harness.tester.pump();

    expect(find.byType(ImagePreviewScreen), findsOneWidget);
    expect(find.text(_ar.homeScanTitle), findsNothing);
  });

  journeyTest('Back while the image is still opening drops it', (
    harness,
  ) async {
    harness.sharedImages.gate = Completer<void>();
    harness.sharedImages.share(_shared);
    await harness.tester.pump();
    await harness.tester.pump();

    await harness.pressBack();
    harness.sharedImages.gate!.complete();
    await harness.settleFrames();

    expect(harness.location, AppRoutes.home);
    expect(harness.sharedImages.returnCount, 1);
    expect(harness.deletedFiles, [_shared.path]);
  });

  journeyTest(
    'a share replaces a photo that was recovered at the same launch',
    boot: (tester) =>
        bootApp(tester, openedByShare: true, photoLostWithTheApp: true),
    (harness) async {
      await harness.settleFrames();

      expect(find.byType(ImagePreviewScreen), findsOneWidget);
      expect(harness.location, contains('shared=1'));
    },
  );

  for (final (name, route) in [
    ('Home', AppRoutes.home),
    ('another tab', AppRoutes.settings),
    ('the camera', '/capture?source=camera'),
    ('the reminder form', AppRoutes.reminderManual),
  ]) {
    journeyTest('a share that arrives on $name opens its crop over Home', (
      harness,
    ) async {
      if (route != AppRoutes.home) harness.router.push(route).ignore();
      await harness.settleFrames();

      await harness.share(_shared);

      expect(harness.location, _cropOf(_shared));
      harness.router.pop();
      await harness.settleFrames();
      expect(harness.location, AppRoutes.home);
    });
  }

  journeyTest('a shared paper is read, saved and opened', (harness) async {
    await harness.share(CapturedPhoto(harness.photoPath));

    await harness.continueFromCrop();
    await harness.settleExplainRun();

    final papers = await harness.savedPapers();
    expect(papers, hasLength(1));
    expect(
      harness.location,
      AppRoutes.paperWith(papers.single.id, fresh: true),
    );
  });

  journeyTest('a voice that is reading stops when a share arrives', (
    harness,
  ) async {
    await harness.share(CapturedPhoto(harness.photoPath));
    await harness.continueFromCrop();
    await harness.settleExplainRun();
    expect(harness.voice.readsStarted, 1);

    await harness.share(_sharedNext);

    expect(harness.location, _cropOf(_sharedNext));
    expect(harness.voice.cubit.isClosed, isTrue);
  });

  journeyTest('Back on the crop of a shared image returns to the sender', (
    harness,
  ) async {
    await harness.share(_shared);

    await harness.pressBack();

    expect(harness.sharedImages.returnCount, 1);
    expect(harness.location, AppRoutes.home);
    expect(harness.deletedFiles, contains(_shared.path));
  });

  journeyTest('Back on the crop of a photo taken here stays in the app', (
    harness,
  ) async {
    harness.router.push(AppRoutes.previewWith(harness.photoPath)).ignore();
    await harness.settleFrames();

    await harness.pressBack();

    expect(harness.sharedImages.returnCount, 0);
    expect(harness.location, AppRoutes.home);
  });

  journeyTest('a second share replaces the one still on the crop screen', (
    harness,
  ) async {
    await harness.share(_shared);
    await harness.share(_sharedNext);

    expect(harness.location, _cropOf(_sharedNext));
    expect(find.byType(ImagePreviewScreen), findsOneWidget);
    expect(harness.deletedFiles, contains(_shared.path));
    expect(harness.deletedFiles, isNot(contains(_sharedNext.path)));
    expect(harness.sharedImages.returnCount, 0);
  });

  journeyTest('an image that cannot be opened says there is a problem', (
    harness,
  ) async {
    harness.sharedImages.shareUnreadable();
    await harness.settleFrames();

    expect(find.text(_ar.analysisFailedTitle), findsOneWidget);
    expect(harness.hasSaid(VoiceLine.failService), isTrue);
  });

  group('without internet', () {
    Future<AppHarness> bootOffline(WidgetTester tester) =>
        bootApp(tester, connected: false);

    journeyTest('the share says so before the crop', boot: bootOffline, (
      harness,
    ) async {
      await harness.share(_shared);

      expect(harness.location, _offlinePage);
      expect(harness.hasSaid(VoiceLine.failOffline), isTrue);
      expect(harness.deletedFiles, isEmpty);
    });

    journeyTest(
      'retrying once connected opens the same image',
      boot: bootOffline,
      (harness) async {
        await harness.share(_shared);
        harness.connectivity.connected = true;

        await harness.tester.tap(find.text(_ar.actionRetry));
        await harness.settleFrames();

        expect(harness.location, _cropOf(_shared));
        expect(harness.deletedFiles, isEmpty);
      },
    );

    journeyTest(
      'retrying while still offline keeps the image',
      boot: bootOffline,
      (harness) async {
        await harness.share(_shared);

        await harness.tester.tap(find.text(_ar.actionRetry));
        await harness.settleFrames();

        expect(harness.location, _offlinePage);
        expect(harness.deletedFiles, isEmpty);
      },
    );

    journeyTest('leaving deletes the image', boot: bootOffline, (
      harness,
    ) async {
      await harness.share(_shared);

      await harness.tester.tap(find.text(_ar.analysisBackToHome));
      await harness.settleFrames();

      expect(harness.location, AppRoutes.home);
      expect(harness.deletedFiles, [_shared.path]);
    });

    journeyTest('Back deletes the image and lands on Home', boot: bootOffline, (
      harness,
    ) async {
      await harness.share(_shared);

      await harness.pressBack();

      expect(harness.location, AppRoutes.home);
      expect(harness.deletedFiles, [_shared.path]);
    });
  });

  journeyTest('a paper shared while another is being read is read after it', (
    harness,
  ) async {
    await harness.share(CapturedPhoto(harness.photoPath));
    await harness.continueFromCrop();
    expect(harness.location, AppRoutes.paperWaiting);
    expect(harness.explainRunning, isTrue);

    harness.sharedImages.share(_sharedNext);
    for (var i = 0; i < 6; i++) {
      await harness.tester.pump(const Duration(milliseconds: 100));
    }
    expect(harness.explainRunning, isTrue);
    expect(harness.location, _cropOf(_sharedNext));
    await harness.continueFromCrop();
    await harness.settleExplainRun();

    final papers = await harness.savedPapers();
    expect(papers, hasLength(2));
    expect(harness.backend.countOf(kExplainDocumentPath), 2);
    expect(harness.location, startsWith(AppRoutes.paper));
    expect(harness.voice.readsStarted, 1);
  });
}
