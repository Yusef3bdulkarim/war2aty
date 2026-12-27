import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/localization/app_localizations.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/papers/usecases/watch_papers.dart';
import 'package:war2aty/core/usage/usecases/watch_daily_usage.dart';
import 'package:war2aty/features/home/presentation/cubit/home_cubit.dart';
import 'package:war2aty/features/home/presentation/screens/home_screen.dart';

import '../../support/fakes.dart';
import '../../support/pump_app.dart';
import '../../support/ui_audit.dart';

void main() {
  const ar = ArStrings();

  late FakeUsageRepository usage;
  late FakePapersRepository papers;
  late int scans;
  late int picks;
  late int loads;

  setUp(() {
    usage = FakeUsageRepository();
    papers = FakePapersRepository();
    scans = 0;
    picks = 0;
    loads = 0;
  });
  tearDown(() async {
    await usage.dispose();
    await papers.dispose();
  });

  Future<void> pumpMovingHome(
    WidgetTester tester, {
    Locale locale = AppLocalizations.arabic,
    TextScaler? textScaler,
    bool settle = false,
  }) => pumpApp(
    tester,
    BlocProvider<HomeCubit>(
      create: (_) => HomeCubit(
        watchDailyUsage: WatchDailyUsage(usage),
        watchPapers: WatchPapers(papers),
      )..start(),
      child: HomeScreen(
        onScan: () => scans++,
        onPickImage: () => picks++,
        onContentLoaded: () => loads++,
      ),
    ),
    locale: locale,
    textScaler: textScaler,
    settle: settle,
    framesAfterMount: 4,
  );

  Future<void> pumpHome(
    WidgetTester tester, {
    Locale locale = AppLocalizations.arabic,
    TextScaler? textScaler,
  }) {
    reduceMotion(tester);
    return pumpMovingHome(
      tester,
      locale: locale,
      textScaler: textScaler,
      settle: true,
    );
  }

  auditScreenLayout('HomeScreen', (tester, locale, scaler) {
    usage.emit(usageWith(limit: 5, remaining: 2));
    return pumpHome(tester, locale: locale, textScaler: scaler);
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('the gallery circle leaves the scan label clear at ×$scale', (
      tester,
    ) async {
      await loadAppFont(tester);
      setAuditSurface(tester);
      await pumpHome(tester, textScaler: TextScaler.linear(scale));

      final label = tester.getRect(find.text(ar.homeScanTitle));
      final gallery = tester.getRect(find.bySemanticsLabel(ar.homePickImage));

      expect(
        (label.bottomLeft - gallery.center).distance,
        greaterThan(gallery.width / 2),
      );
    });
  }

  testWidgets('the title fits one line on a small phone', (tester) async {
    setAuditSurface(tester, kAuditPhoneSize);
    await pumpHome(tester);

    final title = tester.getSize(find.text(ar.homeGreetingTitle));

    expect(title.height, lessThan(40));
  });

  testWidgets('the shutter photographs and the small circle picks', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.bySemanticsLabel(ar.homeScanTitle));
    await tester.tap(find.bySemanticsLabel(ar.homePickImage));

    expect((scans, picks), (1, 1));
  });

  testWidgets('tells the launch screen once that it is whole', (tester) async {
    await pumpHome(tester);
    usage.emit(usageWith(limit: 5, remaining: 2));
    await tester.pumpAndSettle();

    expect(loads, 1);
  });

  testWidgets('says how many papers are left only near the end of the day', (
    tester,
  ) async {
    usage.emit(usageWith(limit: 5, remaining: 3));
    await pumpHome(tester);
    expect(find.text(ar.homeLastPapersLeft(2)), findsNothing);

    usage.emit(usageWith(limit: 5, remaining: 2));
    await tester.pumpAndSettle();

    expect(find.text(ar.homeLastPapersLeft(2)), findsOneWidget);
  });

  testWidgets('the shutter keeps pulsing', (tester) async {
    await pumpMovingHome(tester);
    await tester.pump(const Duration(minutes: 1));

    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('the pulse respects reduced motion', (tester) async {
    await pumpHome(tester);

    expect(tester.hasRunningAnimations, isFalse);
  });
}
