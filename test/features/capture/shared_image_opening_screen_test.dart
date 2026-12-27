import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/features/capture/presentation/screens/shared_image_opening_screen.dart';

import '../../support/pump_app.dart';
import '../../support/ui_audit.dart';

const _ar = ArStrings();

double _spinnerOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find.ancestor(
        of: find.byType(CircularProgressIndicator),
        matching: find.byType(Opacity),
      ),
    )
    .opacity;

void main() {
  auditScreenLayout(
    'SharedImageOpeningScreen',
    (tester, locale, scaler) => pumpApp(
      tester,
      const SharedImageOpeningScreen(),
      locale: locale,
      textScaler: scaler,
      settle: false,
    ),
  );

  testWidgets('an image that opens quickly never shows a spinner', (
    tester,
  ) async {
    await pumpApp(tester, const SharedImageOpeningScreen(), settle: false);
    await tester.pump(const Duration(milliseconds: 500));

    expect(_spinnerOpacity(tester), 0);
  });

  testWidgets('an image that takes long shows a spinner', (tester) async {
    await pumpApp(tester, const SharedImageOpeningScreen(), settle: false);
    await tester.pump(const Duration(milliseconds: 1000));

    expect(_spinnerOpacity(tester), 1);
  });

  testWidgets('a screen reader is told that the image is being prepared', (
    tester,
  ) async {
    await pumpApp(tester, const SharedImageOpeningScreen(), settle: false);

    expect(find.bySemanticsLabel(_ar.previewProcessing), findsOneWidget);
  });
}
