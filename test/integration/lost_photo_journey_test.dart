import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/app/di/service_locator.dart';
import 'package:war2aty/app/router/app_router.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/features/bootstrap/presentation/widgets/launch_landing.dart';
import 'package:war2aty/features/capture/presentation/screens/image_preview_screen.dart';

import '../support/app_harness.dart';

const _ar = ArStrings();

void main() {
  setUp(getIt.reset);
  tearDown(getIt.reset);

  journeyTest(
    'a photo chosen while Android had closed the app opens on the crop screen',
    boot: (tester) => bootApp(tester, photoLostWithTheApp: true),
    (harness) async {
      await harness.settleFrames();

      expect(harness.location, AppRoutes.previewWith(harness.photoPath));
      expect(find.byType(ImagePreviewScreen), findsOneWidget);
    },
  );

  journeyTest(
    'leaving the crop screen of a recovered photo lands on Home',
    boot: (tester) => bootApp(tester, photoLostWithTheApp: true),
    (harness) async {
      await harness.settleFrames();

      harness.router.pop();
      await harness.settleFrames();

      expect(harness.location, AppRoutes.home);
      expect(find.text(_ar.homeScanTitle), findsOneWidget);
    },
  );

  journeyTest(
    'the launch fades, and does not land on the camera tile, when a recovered '
    'photo is about to open',
    boot: (tester) =>
        bootApp(tester, photoLostWithTheApp: true, stopsAtFirstFrame: true),
    (harness) async {
      var landed = false;
      for (var frame = 0; frame < 180; frame++) {
        await harness.tester.pump(const Duration(milliseconds: 16));
        landed |= find.byType(LaunchLanding).evaluate().isNotEmpty;
      }
      await harness.settleFrames();

      expect(landed, isFalse);
      expect(harness.location, AppRoutes.previewWith(harness.photoPath));
    },
  );
}
