import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/localization/app_localizations.dart';
import 'package:war2aty/core/theme/app_theme.dart';

void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<void> loadAppFont(WidgetTester tester) => tester.runAsync(() {
  final cairo = File('assets/fonts/Cairo.ttf').readAsBytesSync();
  return (FontLoader(
    'Cairo',
  )..addFont(Future.value(ByteData.sublistView(cairo)))).load();
});

/// Pumps [child] inside a fully-configured app shell: theme, Cairo, the
/// localization delegates, and a locale (Arabic by default → RTL). Use this
/// for widget tests so screens see the same environment as the real app.
/// Set [settle] to false for screens with a continuously repeating animation —
/// `pumpAndSettle` never returns while one is running.
/// With [settle] false, [framesAfterMount] says how many frames to run after
/// mounting: the default of 1 lets a repeating animation get going, while 0
/// stops at the mount frame itself. Pass 0 to assert a loading placeholder —
/// the localization delegates resolve synchronously, so a screen is fully built
/// on the mount frame, and one more frame is enough for a fake repository's
/// microtask-fast answer to have already replaced the placeholder.
/// Pass [textScaler] to check a screen under Large Text (a project
/// requirement for every new screen).
/// Pass [navigatorObservers] for a screen that reacts to `RouteAware`
/// callbacks (e.g. `appRouteObserver`) — a plain `home:` widget otherwise
/// sits under a `Navigator` with no observers attached.
Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  Locale locale = AppLocalizations.arabic,
  bool settle = true,
  int framesAfterMount = 1,
  TextScaler? textScaler,
  List<NavigatorObserver> navigatorObservers = const [],
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      theme: AppTheme.light(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.delegates,
      navigatorObservers: navigatorObservers,
      home: textScaler == null
          ? child
          : Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child,
              ),
            ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    for (var i = 0; i < framesAfterMount; i++) {
      await tester.pump();
    }
  }
}
