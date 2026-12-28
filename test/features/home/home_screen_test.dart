import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/localization/app_localizations.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/papers/usecases/watch_papers.dart';
import 'package:war2aty/core/theme/app_colors.dart';
import 'package:war2aty/core/theme/app_typography.dart';
import 'package:war2aty/core/usage/usecases/watch_daily_usage.dart';
import 'package:war2aty/core/widgets/clock_chip.dart';
import 'package:war2aty/features/home/presentation/cubit/home_cubit.dart';
import 'package:war2aty/features/home/presentation/screens/home_screen.dart';
import 'package:war2aty/features/home/presentation/widgets/how_to_button.dart';
import 'package:war2aty/features/home/presentation/widgets/how_to_card.dart';
import 'package:war2aty/features/home/presentation/widgets/photo_card.dart';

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
  late int videos;

  setUp(() {
    usage = FakeUsageRepository();
    papers = FakePapersRepository();
    scans = 0;
    picks = 0;
    loads = 0;
    videos = 0;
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
        clock: () => DateTime(2026, 12, 27),
      )..start(),
      child: HomeScreen(
        onScan: () => scans++,
        onPickImage: () => picks++,
        onHowTo: () => videos++,
        onContentLoaded: () => loads++,
        lastPaperBuilder: (_, paper, now) =>
            Text('${paper.id} · ${now.day}/${now.month}'),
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

  auditScreenLayout('HomeScreen, with papers', (tester, locale, scaler) {
    papers.emit([savedPaperWith()]);
    return pumpHome(tester, locale: locale, textScaler: scaler);
  });

  auditScreenLayout('HomeScreen', (tester, locale, scaler) {
    usage.emit(usageWith(limit: 5, remaining: 2));
    return pumpHome(tester, locale: locale, textScaler: scaler);
  });

  auditScreenLayout(
    'HomeScreen, on a very small phone',
    (tester, locale, scaler) =>
        pumpHome(tester, locale: locale, textScaler: scaler),
    size: const Size(320, 568),
  );

  for (final (name, colors) in [
    ('the normal', AppColors.light),
    ('the high contrast', AppColors.highContrast),
  ]) {
    test('the letter stands out from its desk in $name palette', () {
      expect(colors.photoDesk, isNot(colors.card));
      expect(colors.photoDesk, isNot(colors.surface));
    });
  }

  testWidgets('the title is as large as the titles of the other tabs', (
    tester,
  ) async {
    await pumpHome(tester);

    final title = tester.widget<Text>(find.text(ar.homeTitle));

    expect(title.style?.fontSize, AppTypography.headlineLarge.fontSize);
  });

  testWidgets('the photo card photographs wherever it is pressed', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.text(ar.homeScanTitle));
    await tester.tapAt(
      tester.getTopLeft(find.byType(PhotoCard)) + const Offset(40, 40),
    );

    expect((scans, picks), (2, 0));
  });

  testWidgets('the gallery row picks a photo', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.text(ar.homePickImage));

    expect((scans, picks), (0, 1));
  });

  testWidgets('a screen reader hears one photo button with its line', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpHome(tester);

    expect(
      tester.getSemantics(
        find.bySemanticsLabel('${ar.homeScanTitle}، ${ar.homeScanSubtitle}'),
      ),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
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
    expect(find.byType(ClockChip), findsNothing);
    expect(find.text(ar.homeScanSubtitle), findsOneWidget);

    usage.emit(usageWith(limit: 5, remaining: 2));
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(ClockChip, ar.homeLastPapersLeft(2)),
      findsOneWidget,
    );
    expect(find.text(ar.homeScanSubtitle), findsNothing);
  });

  testWidgets('before the first paper the video is a card of its own', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.byType(HowToCard), findsOneWidget);
    expect(find.byType(HowToButton), findsNothing);
  });

  testWidgets('after the first paper the video is a button in the header', (
    tester,
  ) async {
    papers.emit([savedPaperWith()]);
    await pumpHome(tester);

    expect(find.byType(HowToButton), findsOneWidget);
    expect(find.byType(HowToCard), findsNothing);
  });

  testWidgets('shows the newest paper only', (tester) async {
    papers.emit([savedPaperWith(id: 'p2'), savedPaperWith()]);
    await pumpHome(tester);

    expect(find.text('p2 · 27/12'), findsOneWidget);
    expect(find.text('p1 · 27/12'), findsNothing);
  });

  testWidgets('papers that cannot be read leave the camera and the button', (
    tester,
  ) async {
    papers.emitFailure();
    await pumpHome(tester);

    await tester.tap(find.text(ar.homeScanTitle));

    expect(scans, 1);
    expect(find.byType(HowToButton), findsOneWidget);
  });

  testWidgets('the video card opens the video', (tester) async {
    await pumpHome(tester);

    await tester.ensureVisible(find.byType(HowToCard));
    await tester.tap(find.byType(HowToCard));

    expect(videos, 1);
  });

  testWidgets('the video button in the header opens the video', (tester) async {
    papers.emit([savedPaperWith()]);
    await pumpHome(tester);

    await tester.tap(find.byType(HowToButton));

    expect(videos, 1);
  });

  testWidgets('a screen reader can open the video', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHome(tester);

    expect(
      tester.getSemantics(find.byType(HowToCard)),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('nothing on Home moves by itself', (tester) async {
    await pumpMovingHome(tester);
    await tester.pump(const Duration(seconds: 1));

    expect(tester.hasRunningAnimations, isFalse);
  });
}
