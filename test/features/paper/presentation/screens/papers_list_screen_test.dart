import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/audio/reading_speed_cubit.dart';
import 'package:war2aty/core/audio/usecases/get_default_reading_speed.dart';
import 'package:war2aty/core/audio/usecases/next_reading_speed.dart';
import 'package:war2aty/core/audio/usecases/open_system_tts_settings.dart';
import 'package:war2aty/core/audio/usecases/set_default_reading_speed.dart';
import 'package:war2aty/core/localization/app_localizations.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/papers/usecases/record_paper_reading.dart';
import 'package:war2aty/core/papers/usecases/watch_papers.dart';
import 'package:war2aty/core/theme/app_colors.dart';
import 'package:war2aty/core/voice/voice_playback_cubit.dart';
import 'package:war2aty/core/voice/voice_playback_state.dart';
import 'package:war2aty/features/paper/presentation/cubit/paper_voice_failure_cubit.dart';
import 'package:war2aty/features/paper/presentation/cubit/papers_list_cubit.dart';
import 'package:war2aty/features/paper/presentation/screens/papers_list_screen.dart';
import 'package:war2aty/features/paper/presentation/widgets/papers_empty_state.dart';
import 'package:war2aty/features/paper/presentation/widgets/papers_list_header.dart';

import '../../../../support/fakes.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/ui_audit.dart';
import '../../../../support/voice_fakes.dart';
import '../../../../support/voice_playback_rig.dart';

void main() {
  const ar = ArStrings();

  late FakePapersRepository papers;
  late PapersListCubit listCubit;
  late PaperVoiceFailureCubit failureCubit;
  late ReadingSpeedCubit speedCubit;
  late VoicePlaybackRig rig;
  late ValueNotifier<bool> onScreen;
  late List<String> opened;
  late int scans;
  late Completer<bool> paperClosed;

  setUp(() {
    papers = FakePapersRepository();
    listCubit = PapersListCubit(
      WatchPapers(papers),
      RecordPaperReading(papers),
      speakerThrough(FakeFixedLinePlayer()),
      clock: () => DateTime.utc(2026, 12, 26, 10),
    )..start();
    failureCubit = PaperVoiceFailureCubit(
      speakerThrough(FakeFixedLinePlayer()),
      OpenSystemTtsSettings(FakeSystemTtsSettings(), FakeTextToSpeechService()),
    );
    final speeds = FakeDefaultReadingSpeedStore();
    speedCubit = ReadingSpeedCubit(
      GetDefaultReadingSpeed(speeds),
      SetDefaultReadingSpeed(speeds),
      const NextReadingSpeed(),
    );
    rig = VoicePlaybackRig();
    onScreen = ValueNotifier(true);
    opened = [];
    scans = 0;
    paperClosed = Completer<bool>();
  });

  tearDown(() {
    unawaited(listCubit.close());
    unawaited(failureCubit.close());
    unawaited(speedCubit.close());
    unawaited(rig.dispose());
    onScreen.dispose();
  });

  Future<void> pumpMovingList(
    WidgetTester tester, {
    Locale locale = AppLocalizations.arabic,
    TextScaler? textScaler,
    bool settle = false,
    AppColors colors = AppColors.light,
  }) => pumpApp(
    tester,
    MultiBlocProvider(
      providers: [
        BlocProvider<PapersListCubit>.value(value: listCubit),
        BlocProvider<VoicePlaybackCubit>.value(value: rig.cubit),
        BlocProvider<PaperVoiceFailureCubit>.value(value: failureCubit),
        BlocProvider<ReadingSpeedCubit>.value(value: speedCubit),
      ],
      child: ValueListenableBuilder(
        valueListenable: onScreen,
        builder: (context, enabled, child) =>
            TickerMode(enabled: enabled, child: child!),
        child: AppColorsScope(
          colors: colors,
          child: PapersListScreen(
            onScan: () => scans++,
            onOpenPaper: (id) {
              opened.add(id);
              return paperClosed.future;
            },
          ),
        ),
      ),
    ),
    locale: locale,
    textScaler: textScaler,
    settle: settle,
    framesAfterMount: 4,
  );

  Future<void> pumpList(
    WidgetTester tester, {
    Locale locale = AppLocalizations.arabic,
    TextScaler? textScaler,
    AppColors colors = AppColors.light,
  }) {
    reduceMotion(tester);
    return pumpMovingList(
      tester,
      locale: locale,
      textScaler: textScaler,
      settle: true,
      colors: colors,
    );
  }

  Future<void> settleVoice(WidgetTester tester) async {
    await tester.runAsync(rig.settle);
    await tester.pump();
    await tester.pump();
  }

  void seedTwoPapers() => papers.emit([
    savedPaperWith(eventDay: DateTime.utc(2026, 12, 29)),
    savedPaperWith(id: 'p2', savedAt: DateTime.utc(2026, 10, 28, 9)),
  ]);

  Finder playButtons() => find.bySemanticsLabel(ar.paperRowPlayLabel);
  Finder stopButtons() => find.bySemanticsLabel(
    RegExp('${ar.paperRowStopLabel}|${ar.paperPlayerPreparingLabel}'),
  );

  auditScreenLayout('PapersListScreen', (tester, locale, scaler) {
    seedTwoPapers();
    return pumpList(tester, locale: locale, textScaler: scaler);
  });

  auditScreenLayout(
    'PapersListScreen, empty',
    (tester, locale, scaler) =>
        pumpList(tester, locale: locale, textScaler: scaler),
  );

  auditScreenLayout('PapersListScreen, playing', (
    tester,
    locale,
    scaler,
  ) async {
    seedTwoPapers();
    await pumpList(tester, locale: locale, textScaler: scaler);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded).first);
    await settleVoice(tester);
  });

  testWidgets('a card shows the days left and the day it was saved', (
    tester,
  ) async {
    seedTwoPapers();
    await pumpList(tester);

    expect(find.text('3 أيام'), findsOneWidget);
    expect(find.text('16/11'), findsOneWidget);
    expect(find.text('28/10'), findsOneWidget);
  });

  testWidgets('a card shows the start of the explanation', (tester) async {
    papers.emit([savedPaperWith()]);
    await pumpList(tester);

    expect(find.text('الفقرة الأولى.'), findsOneWidget);
  });

  testWidgets('the header counts the papers', (tester) async {
    seedTwoPapers();
    await pumpList(tester);

    expect(find.text(ar.navDocuments), findsOneWidget);
    expect(find.text('مستندين'), findsOneWidget);
  });

  testWidgets('the empty list has no header', (tester) async {
    await pumpList(tester);

    expect(find.byType(PapersListHeader), findsNothing);
  });

  testWidgets('the details link opens the paper', (tester) async {
    seedTwoPapers();
    await pumpList(tester);

    await tester.tap(find.text(ar.paperDetailsAction).last);

    expect(opened, ['p2']);
  });

  testWidgets('listening does not open the paper', (tester) async {
    seedTwoPapers();
    await pumpList(tester);

    await tester.tap(find.text(ar.paperListenAction).first);
    await settleVoice(tester);

    expect(opened, isEmpty);
    expect(rig.readsStarted, 1);
  });

  testWidgets('a screen reader finds one button to open and one to listen', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    papers.emit([savedPaperWith(eventDay: DateTime.utc(2026, 12, 29))]);
    await pumpList(tester);

    final open = find.bySemanticsLabel(
      'فاتورة كهرباء، 3 أيام، 16/11، ${ar.paperDetailsAction}',
    );
    expect(
      tester.getSemantics(open),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(playButtons()),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(find.bySemanticsLabel(ar.paperDetailsAction), findsNothing);
    handle.dispose();
  });

  testWidgets('the cards follow the high contrast palette', (tester) async {
    seedTwoPapers();
    await pumpList(tester, colors: AppColors.highContrast);

    final title = tester.widget<Text>(find.text('فاتورة كهرباء').first);
    expect(title.style?.color, AppColors.highContrast.ink);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a card opens its paper', (tester) async {
    seedTwoPapers();
    await pumpList(tester);

    await tester.tap(find.text('28/10'));

    expect(opened, ['p2']);
  });

  testWidgets('a double tap opens the paper once', (tester) async {
    seedTwoPapers();
    await pumpList(tester);

    await tester.tap(find.text('28/10'));
    await tester.tap(find.text('28/10'));

    expect(opened, ['p2']);
  });

  testWidgets('the empty list offers to photograph a paper', (tester) async {
    await pumpList(tester);

    await tester.tap(find.text(ar.documentsEmptyCta));

    expect(find.text(ar.documentsEmptyTitle), findsOneWidget);
    expect(scans, 1);
  });

  testWidgets('the drawing in the empty list opens the camera too', (
    tester,
  ) async {
    await pumpList(tester);

    await tester.tap(find.byType(PapersEmptyArt));

    expect(scans, 1);
  });

  testWidgets('the drawing in the empty list keeps moving', (tester) async {
    await pumpMovingList(tester);
    await tester.pump(const Duration(minutes: 1));

    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('the drawing holds still under reduced motion', (tester) async {
    await pumpList(tester);

    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a failed read offers to try again', (tester) async {
    papers.emitFailure();
    await pumpList(tester);
    papers.emit([savedPaperWith()]);

    await tester.tap(find.text(ar.actionRetry));
    await settleVoice(tester);

    expect(find.text('فاتورة كهرباء'), findsOneWidget);
  });

  testWidgets('playing a second paper stops the first', (tester) async {
    seedTwoPapers();
    await pumpList(tester);

    await tester.tap(playButtons().first);
    await settleVoice(tester);
    expect(stopButtons(), findsOneWidget);

    await tester.tap(playButtons().first);
    await settleVoice(tester);

    expect(stopButtons(), findsOneWidget);
    expect(playButtons(), findsOneWidget);
    expect(rig.readsStarted, 2);
  });

  testWidgets('leaving the tab stops the voice', (tester) async {
    seedTwoPapers();
    await pumpList(tester);
    await tester.tap(playButtons().first);
    await settleVoice(tester);
    expect(rig.cubit.state, isNot(const VoicePlaybackIdle()));

    onScreen.value = false;
    await tester.pump();
    await settleVoice(tester);

    expect(rig.cubit.state, const VoicePlaybackIdle());
  });

  testWidgets('opening a paper stops the voice', (tester) async {
    seedTwoPapers();
    await pumpList(tester);
    await tester.tap(playButtons().first);
    await settleVoice(tester);

    await tester.tap(find.text('28/10'));
    await settleVoice(tester);

    expect(rig.cubit.state, const VoicePlaybackIdle());
    expect(playButtons(), findsNWidgets(2));
  });

  testWidgets('a reading that ends is recorded and frees the card', (
    tester,
  ) async {
    seedTwoPapers();
    await pumpList(tester);
    await tester.tap(playButtons().first);
    await settleVoice(tester);

    rig.finishRead();
    for (var i = 0; i < 12; i++) {
      await settleVoice(tester);
    }

    expect(papers.lastRecordedId, 'p1');
    expect(playButtons(), findsNWidgets(2));
  });
}
