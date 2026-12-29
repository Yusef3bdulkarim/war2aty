import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/app/di/service_locator.dart';
import 'package:war2aty/core/legal/legal_links.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/platform/external_link_service.dart';
import 'package:war2aty/core/voice/voice_line.dart';
import 'package:war2aty/features/bootstrap/presentation/screens/update_required_screen.dart';
import 'package:war2aty/features/explain/data/datasources/edge_function_explain_remote_data_source.dart';
import 'package:war2aty/features/home/presentation/screens/home_screen.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

const _ar = ArStrings();

extension on AppHarness {
  int get timesSaid => fixedLines.played
      .where((asset) => asset.contains(VoiceLine.updateRequired.id))
      .length;
}

void main() {
  setUp(getIt.reset);
  tearDown(getIt.reset);

  journeyTest(
    'an app known to be too old opens on the update page, and says so',
    boot: (tester) => bootApp(
      tester,
      minimumAppVersion: '9.0.0',
      savedMinimumAppVersion: '9.0.0',
    ),
    (harness) async {
      await harness.settleFrames();

      expect(find.byType(UpdateRequiredScreen), findsOneWidget);
      expect(find.text(_ar.updateRequiredTitle), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
      expect(harness.timesSaid, 1);
    },
  );

  journeyTest(
    'the page stays without internet',
    boot: (tester) => bootApp(
      tester,
      connected: false,
      savedMinimumAppVersion: '9.0.0',
      minimumAppVersion: '9.0.0',
    ),
    (harness) async {
      await harness.settleFrames();

      expect(find.byType(UpdateRequiredScreen), findsOneWidget);
    },
  );

  journeyTest(
    'an app that learns it is too old as it opens moves to the page',
    boot: (tester) => bootApp(tester, minimumAppVersion: '9.0.0'),
    (harness) async {
      await harness.settleFrames();

      expect(find.byType(UpdateRequiredScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
      expect(harness.timesSaid, 1);
    },
  );

  journeyTest(
    'a minimum lowered on the server opens the app again',
    boot: (tester) => bootApp(tester, savedMinimumAppVersion: '9.0.0'),
    (harness) async {
      await harness.settleFrames();

      expect(find.byType(UpdateRequiredScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  journeyTest(
    'a share does not open anything over the update page',
    boot: (tester) => bootApp(
      tester,
      openedByShare: true,
      minimumAppVersion: '9.0.0',
      savedMinimumAppVersion: '9.0.0',
    ),
    (harness) async {
      await harness.settleFrames();

      expect(find.byType(UpdateRequiredScreen), findsOneWidget);
    },
  );

  journeyTest(
    'the button opens the store, and the line can be heard again',
    boot: (tester) => bootApp(
      tester,
      minimumAppVersion: '9.0.0',
      savedMinimumAppVersion: '9.0.0',
    ),
    (harness) async {
      await harness.settleFrames();

      await harness.tester.tap(find.text(_ar.updateRequiredHearAgain));
      await harness.settleFrames();
      expect(harness.timesSaid, 2);

      await harness.tester.tap(find.text(_ar.updateRequiredAction));
      await harness.settleFrames();
      final links = getIt<ExternalLinkService>() as FakeExternalLinkService;
      expect(links.opened, [Uri.parse(storePageUrl)]);
    },
  );

  journeyTest(
    'a store that cannot be opened says so',
    boot: (tester) => bootApp(
      tester,
      minimumAppVersion: '9.0.0',
      savedMinimumAppVersion: '9.0.0',
    ),
    (harness) async {
      (getIt<ExternalLinkService>() as FakeExternalLinkService).result = false;
      await harness.settleFrames();

      await harness.tester.tap(find.text(_ar.updateRequiredAction));
      await harness.settleFrames();

      expect(
        find.widgetWithText(SnackBar, _ar.updateStoreOpenFailed),
        findsOneWidget,
      );
    },
  );

  journeyTest('a paper refused because the app is too old moves to the page', (
    harness,
  ) async {
    harness.backend
      ..minimumAppVersion = '9.0.0'
      ..reply(
        kExplainDocumentPath,
        EdgeReply.error(400, 'UNSUPPORTED_APP_VERSION'),
      );

    await harness.tester.tap(find.text(_ar.homeScanTitle));
    await harness.tester.pumpAndSettle();
    await harness.tester.tap(find.bySemanticsLabel(_ar.cameraShutterLabel));
    await harness.settleFrames();
    await harness.tester.tap(find.text(_ar.cropContinue));
    await harness.settleFrames();
    await harness.settleExplainRun();
    await harness.settleFrames();

    expect(find.byType(UpdateRequiredScreen), findsOneWidget);
  });
}
