import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/accessibility/text_size.dart';
import 'package:war2aty/core/accessibility/text_size_cubit.dart';
import 'package:war2aty/core/accessibility/usecases/get_text_size.dart';
import 'package:war2aty/core/accessibility/usecases/set_text_size.dart';
import 'package:war2aty/core/audio/reading_speed.dart';
import 'package:war2aty/core/audio/reading_speed_cubit.dart';
import 'package:war2aty/core/audio/usecases/get_default_reading_speed.dart';
import 'package:war2aty/core/audio/usecases/next_reading_speed.dart';
import 'package:war2aty/core/audio/usecases/set_default_reading_speed.dart';
import 'package:war2aty/core/env/app_environment.dart';
import 'package:war2aty/core/env/usecases/get_app_version.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/legal/legal_links.dart';
import 'package:war2aty/core/legal/presentation/legal_links_cubit.dart';
import 'package:war2aty/core/legal/system_legal_link_repository.dart';
import 'package:war2aty/core/legal/usecases/open_legal_link.dart';
import 'package:war2aty/core/localization/app_localizations.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/localization/en_strings.dart';
import 'package:war2aty/core/papers/usecases/delete_all_papers.dart';
import 'package:war2aty/core/permissions/permission_service.dart';
import 'package:war2aty/core/permissions/usecases/get_notification_permission.dart';
import 'package:war2aty/core/permissions/usecases/open_notification_permission_settings.dart';
import 'package:war2aty/core/reminders/usecases/delete_all_reminders.dart';
import 'package:war2aty/core/settings/usecases/delete_all_app_data.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/core/voice/usecases/set_narrator_voice.dart';
import 'package:war2aty/core/voice/voice_line.dart';
import 'package:war2aty/core/widgets/skeleton.dart';
import 'package:war2aty/core/widgets/settings_section.dart';
import 'package:war2aty/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:war2aty/features/settings/presentation/screens/settings_screen.dart';
import 'package:war2aty/features/settings/presentation/widgets/notifications_off_row.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';

import '../../../../support/fakes.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/ui_audit.dart';
import '../../../../support/voice_fakes.dart';

void main() {
  const ar = ArStrings();

  late FakeTextSizeStore textSizeStore;
  late FakeDefaultReadingSpeedStore speedStore;
  late ReadingSpeedCubit speedCubit;
  late FakeNarratorVoiceStore voiceStore;
  late FakeFixedLinePlayer linePlayer;
  late FakeNotificationPermissionRepository notificationPermissionRepo;
  late FakePapersRepository papersRepository;
  late FakeRemindersRepository remindersRepository;
  late FakeReminderScheduler reminderScheduler;
  late FakeAppSettingsRepository settingsRepository;
  late SettingsCubit cubit;
  late TextSizeCubit textSizeCubit;
  late LegalLinksCubit legalLinksCubit;
  late FakeExternalLinkService links;

  setUp(() {
    textSizeStore = FakeTextSizeStore();
    speedStore = FakeDefaultReadingSpeedStore();
    speedCubit = ReadingSpeedCubit(
      GetDefaultReadingSpeed(speedStore),
      SetDefaultReadingSpeed(speedStore),
      const NextReadingSpeed(),
    );
    voiceStore = FakeNarratorVoiceStore();
    linePlayer = FakeFixedLinePlayer();
    notificationPermissionRepo = FakeNotificationPermissionRepository();
    papersRepository = FakePapersRepository();
    remindersRepository = FakeRemindersRepository();
    reminderScheduler = FakeReminderScheduler();
    settingsRepository = FakeAppSettingsRepository();
    cubit = SettingsCubit(
      getNarratorVoice: GetNarratorVoice(voiceStore),
      setNarratorVoice: SetNarratorVoice(voiceStore),
      speakFixedLine: speakerThrough(linePlayer),
      getNotificationPermission: GetNotificationPermission(
        notificationPermissionRepo,
      ),
      openNotificationSettings: OpenNotificationPermissionSettings(
        notificationPermissionRepo,
      ),
      deleteAllAppData: DeleteAllAppData(
        DeleteAllPapers(papersRepository),
        DeleteAllReminders(remindersRepository, reminderScheduler),
        settingsRepository,
      ),
      getAppVersion: GetAppVersion(
        AppEnvironment.dev(isAndroid: false, appVersion: '2.3.1'),
      ),
    );
    textSizeCubit = TextSizeCubit(
      getTextSize: GetTextSize(textSizeStore),
      setTextSize: SetTextSize(textSizeStore),
    );
    // F27-T20: «شروط الاستخدام» and «الدعم والتواصل» leave the app, so the
    // screen now needs the cubit `WaraqtiApp` provides at the root.
    links = FakeExternalLinkService();
    legalLinksCubit = LegalLinksCubit(
      openLegalLink: OpenLegalLink(SystemLegalLinkRepository(links)),
    );
  });

  tearDown(() {
    legalLinksCubit.close();
    cubit.close();
    textSizeCubit.close();
    speedCubit.close();
  });

  Future<void> pumpLoadedScreen(
    WidgetTester tester, {
    Locale locale = AppLocalizations.arabic,
    TextScaler? textScaler,
    VoidCallback? onOpenPrivacyPolicy,
  }) async {
    await textSizeCubit.load();
    await speedCubit.load();
    await pumpApp(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<SettingsCubit>.value(value: cubit),
          BlocProvider<TextSizeCubit>.value(value: textSizeCubit),
          BlocProvider<ReadingSpeedCubit>.value(value: speedCubit),
          BlocProvider<LegalLinksCubit>.value(value: legalLinksCubit),
        ],
        // A bare `Scaffold`, matching the real app: `SettingsScreen` itself
        // draws no `Scaffold` (unlike `AnalysisResultScreen`), relying on the
        // bottom-nav shell's own — needed here so «تجربة الصوت»'s failure
        // snackbar (F11-T07) has somewhere to attach to.
        child: Scaffold(
          body: SettingsScreen(onOpenPrivacyPolicy: onOpenPrivacyPolicy),
        ),
      ),
      locale: locale,
      textScaler: textScaler,
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    Locale locale = AppLocalizations.arabic,
    TextScaler? textScaler,
    VoidCallback? onOpenPrivacyPolicy,
  }) async {
    await cubit.load();
    await pumpLoadedScreen(
      tester,
      locale: locale,
      textScaler: textScaler,
      onOpenPrivacyPolicy: onOpenPrivacyPolicy,
    );
  }

  auditScreenLayout(
    'SettingsScreen',
    (tester, locale, scaler) =>
        pumpScreen(tester, locale: locale, textScaler: scaler),
  );

  group('the loading skeleton (perceived-hang fix)', () {
    testWidgets(
      'shows a skeleton for each SettingsCubit-backed section instead of a '
      'bare gap, without holding back the sections that load elsewhere',
      (tester) async {
        // Deliberately skips `cubit.load()` — `pumpScreen` always awaits it
        // first, which is exactly the case this regression slipped through:
        // it only ever exercised the screen *after* SettingsCubit had
        // already reached SettingsReady.
        await textSizeCubit.load();
        await pumpApp(
          tester,
          MultiBlocProvider(
            providers: [
              BlocProvider<SettingsCubit>.value(value: cubit),
              BlocProvider<TextSizeCubit>.value(value: textSizeCubit),
              BlocProvider<ReadingSpeedCubit>.value(value: speedCubit),
              BlocProvider<LegalLinksCubit>.value(value: legalLinksCubit),
            ],
            child: const Scaffold(body: SettingsScreen()),
          ),
          // The skeleton's Shimmer repeats indefinitely — pumpAndSettle
          // would never return (same reasoning `upcoming_reminder_card_test`
          // already documents for its own skeleton).
          settle: false,
        );

        expect(find.text(ar.settingsDisplaySection), findsOneWidget);
        expect(find.text(ar.settingsAboutSection), findsOneWidget);
        expect(find.text(ar.settingsAudioSection), findsNothing);
        expect(find.byType(Shimmer), findsOneWidget);
        expect(find.bySemanticsLabel(ar.stateLoading), findsOneWidget);
      },
    );

    testWidgets('gives way to the real sections once load() settles', (
      tester,
    ) async {
      await pumpScreen(tester);

      expect(find.byType(Shimmer), findsNothing);
      expect(find.text(ar.settingsAudioSection), findsOneWidget);
      expect(find.text(ar.settingsAboutSection), findsOneWidget);
    });
  });

  testWidgets('shows the page heading', (tester) async {
    await pumpScreen(tester);

    expect(find.text(ar.navSettings), findsOneWidget);
  });

  testWidgets('the heading is announced as a header', (tester) async {
    await pumpScreen(tester);

    expect(
      tester.getSemantics(find.text(ar.navSettings)),
      isSemantics(isHeader: true),
    );
  });

  testWidgets('lays out under Large Text and in English', (tester) async {
    await pumpScreen(
      tester,
      locale: AppLocalizations.english,
      textScaler: const TextScaler.linear(2),
    );

    expect(find.text(const EnStrings().navSettings), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('the text-size row (F11-T05)', () {
    testWidgets('shows the display section with normal selected by default', (
      tester,
    ) async {
      await pumpScreen(tester);

      expect(find.text(ar.settingsDisplaySection), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(SettingsValueRow, ar.settingsTextSizeLabel),
          matching: find.text(ar.settingsTextSizeNormal),
        ),
        findsOneWidget,
      );
    });

    testWidgets('reflects a persisted large size', (tester) async {
      await textSizeStore.writeSize(TextSize.large);
      await textSizeCubit.load();
      await pumpScreen(tester);

      expect(find.text(ar.settingsTextSizeLarge), findsOneWidget);
    });

    testWidgets('tapping the row opens the text-size picker sheet', (
      tester,
    ) async {
      await pumpScreen(tester);

      await tester.tap(find.text(ar.settingsTextSizeLabel));
      await tester.pumpAndSettle();

      // All three options visible in the sheet.
      expect(find.text(ar.settingsTextSizeNormalDescription), findsOneWidget);
      expect(find.text(ar.settingsTextSizeLargeDescription), findsOneWidget);
      expect(
        find.text(ar.settingsTextSizeVeryLargeDescription),
        findsOneWidget,
      );
    });

    testWidgets('selecting veryLarge persists and updates the row', (
      tester,
    ) async {
      await pumpScreen(tester);

      // Open picker.
      await tester.tap(find.text(ar.settingsTextSizeLabel));
      await tester.pumpAndSettle();

      // Pick very large.
      await tester.tap(find.text(ar.settingsTextSizeVeryLarge).last);
      await tester.pumpAndSettle();

      // Sheet dismissed, row updated.
      expect(find.text(ar.settingsTextSizeVeryLargeDescription), findsNothing);
      expect(find.text(ar.settingsTextSizeVeryLarge), findsOneWidget);
      expect(await textSizeStore.readSize(), TextSize.veryLarge);
    });
  });

  group('the voice and the speed', () {
    Finder voiceRow(String name) => find.bySemanticsLabel(name);
    Finder listenTo(String name) =>
        find.bySemanticsLabel('${ar.settingsVoiceListen} $name');
    Finder stop(String name) =>
        find.bySemanticsLabel('${ar.settingsVoiceStop} $name');
    Finder speedOption(String name) =>
        find.bySemanticsLabel('${ar.settingsAudioSpeedLabel} $name');

    Future<void> tapOn(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('the female voice is chosen until the other row is tapped', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpScreen(tester);

      expect(
        tester.getSemantics(voiceRow(ar.settingsVoiceFemale)),
        isSemantics(isButton: true, isSelected: true),
      );

      await tapOn(tester, voiceRow(ar.settingsVoiceMale));

      expect(voiceStore.voice, NarratorVoice.male);
      expect(
        tester.getSemantics(voiceRow(ar.settingsVoiceMale)),
        isSemantics(isButton: true, isSelected: true),
      );
      semantics.dispose();
    });

    testWidgets('«اسمع» becomes a stop button while its voice plays', (
      tester,
    ) async {
      linePlayer.playToEndGate = Completer<void>();
      await pumpScreen(tester);

      await tapOn(tester, listenTo(ar.settingsVoiceMale));

      expect(linePlayer.played, [
        VoiceLine.voicePreview.assetPathIn(NarratorVoice.male),
      ]);
      expect(listenTo(ar.settingsVoiceFemale), findsOneWidget);

      await tapOn(tester, stop(ar.settingsVoiceMale));

      expect(linePlayer.playing, isNull);
      expect(listenTo(ar.settingsVoiceMale), findsOneWidget);
      expect(voiceStore.voice, isNull);
    });

    testWidgets('a failed preview says so', (tester) async {
      linePlayer.failure = const AudioPlaybackFailure();
      await pumpScreen(tester);

      await tapOn(tester, listenTo(ar.settingsVoiceFemale));

      expect(find.text(ar.settingsAudioPreviewFailedFeedback), findsOneWidget);
      expect(listenTo(ar.settingsVoiceFemale), findsOneWidget);
    });

    testWidgets('a tapped speed is chosen and persisted', (tester) async {
      await pumpScreen(tester);

      await tapOn(tester, speedOption(ar.settingsSpeedFaster));

      expect(speedCubit.state, ReadingSpeed.faster);
      expect(await speedStore.readSpeed(), ReadingSpeed.faster);
    });

    testWidgets('very large text keeps every choice on the screen', (
      tester,
    ) async {
      await pumpScreen(tester, textScaler: const TextScaler.linear(2));

      await tapOn(tester, speedOption(ar.settingsSpeedFastest));

      expect(speedCubit.state, ReadingSpeed.fastest);
      expect(voiceRow(ar.settingsVoiceMale), findsOneWidget);
    });
  });

  group('the notifications row', () {
    Finder row() => find.byType(NotificationsOffRow);

    testWidgets('is not there while notifications are allowed', (tester) async {
      await pumpScreen(tester);

      expect(row(), findsNothing);
    });

    testWidgets('says so above everything else when they are off', (
      tester,
    ) async {
      notificationPermissionRepo.status = PermissionOutcome.denied;
      await pumpScreen(tester);

      expect(find.text(ar.settingsNotificationsOffTitle), findsOneWidget);
      expect(find.text(ar.settingsNotificationsOffMessage), findsOneWidget);
      expect(
        tester.getBottomLeft(row()).dy,
        lessThanOrEqualTo(
          tester.getTopLeft(find.text(ar.settingsAudioSection)).dy,
        ),
      );
    });

    testWidgets('opens the phone settings', (tester) async {
      notificationPermissionRepo.status = PermissionOutcome.permanentlyDenied;
      await pumpScreen(tester);

      await tester.tap(row());
      await tester.pumpAndSettle();

      expect(notificationPermissionRepo.openSettingsCount, 1);
    });

    testWidgets('leaves once the user comes back having allowed them', (
      tester,
    ) async {
      notificationPermissionRepo.status = PermissionOutcome.denied;
      await pumpScreen(tester);

      notificationPermissionRepo.status = PermissionOutcome.granted;
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(row(), findsNothing);
    });

    testWidgets('is not shown for a permission given before Settings was '
        'first opened', (tester) async {
      notificationPermissionRepo.status = PermissionOutcome.denied;
      await cubit.load();
      notificationPermissionRepo.status = PermissionOutcome.granted;

      await pumpLoadedScreen(tester);

      expect(row(), findsNothing);
    });

    auditScreenLayout('SettingsScreen with notifications off', (
      tester,
      locale,
      scaler,
    ) {
      notificationPermissionRepo.status = PermissionOutcome.denied;
      return pumpScreen(tester, locale: locale, textScaler: scaler);
    });
  });

  group('delete all app data (F11-T11)', () {
    testWidgets('confirming clears everything and shows a snackbar', (
      tester,
    ) async {
      await pumpScreen(tester);

      await tester.ensureVisible(find.text(ar.settingsDeleteAllAppDataLabel));
      await tester.tap(find.text(ar.settingsDeleteAllAppDataLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(ar.settingsDeleteAllConfirmAction));
      await tester.pumpAndSettle();

      expect(papersRepository.deleteAllCalled, isTrue);
      expect(remindersRepository.deleteAllCalled, isTrue);
      expect(settingsRepository.clearCalled, isTrue);
      expect(find.text(ar.settingsDeleteAllAppDataSuccess), findsOneWidget);
    });

    testWidgets('cancel dismisses without clearing anything', (tester) async {
      await pumpScreen(tester);

      await tester.ensureVisible(find.text(ar.settingsDeleteAllAppDataLabel));
      await tester.tap(find.text(ar.settingsDeleteAllAppDataLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(ar.actionCancel));
      await tester.pumpAndSettle();

      expect(settingsRepository.clearCalled, isFalse);
    });
  });

  group('the about section (F11-T12)', () {
    testWidgets('shows support, the two legal pages and the version', (
      tester,
    ) async {
      await pumpScreen(tester);

      expect(find.text(ar.settingsAboutSection), findsOneWidget);
      expect(find.byType(SettingsNavRow), findsNWidgets(3));
      expect(find.text(ar.settingsPrivacyPolicyLabel), findsOneWidget);
      expect(find.text(ar.settingsTermsOfUseLabel), findsOneWidget);
      expect(find.text(ar.settingsSupportLabel), findsOneWidget);
      expect(find.text(ar.settingsVersionLabel('2.3.1')), findsOneWidget);
    });

    testWidgets('«شروط الاستخدام» opens the published terms page (F27-T20)', (
      tester,
    ) async {
      await pumpScreen(tester);

      await tester.ensureVisible(find.text(ar.settingsTermsOfUseLabel));
      await tester.tap(find.text(ar.settingsTermsOfUseLabel));
      await tester.pumpAndSettle();

      // The URL itself: a row wired to the wrong page would pass any
      // assertion weaker than this.
      expect(links.opened, [Uri.parse(termsOfUseUrl)]);
    });

    testWidgets('«الدعم والتواصل» opens WhatsApp with the message started', (
      tester,
    ) async {
      await pumpScreen(tester);

      await tester.ensureVisible(find.text(ar.settingsSupportLabel));
      await tester.tap(find.text(ar.settingsSupportLabel));
      await tester.pumpAndSettle();

      final opened = links.opened.single;
      expect(opened.host, 'wa.me');
      expect(opened.path, '/201064715451');
      expect(
        opened.queryParameters['text'],
        'السلام عليكم، أنا بكلمك من تطبيق ورقتي (الإصدار 2.3.1).\nرسالتي: ',
      );
    });

    testWidgets('a row that cannot open says so, and names the number', (
      tester,
    ) async {
      // CLAUDE.md §A3, and the reason the support case has its own message:
      // a user with no WhatsApp still needs to know where to write.
      links.result = false;
      await pumpScreen(tester);

      await tester.ensureVisible(find.text(ar.settingsSupportLabel));
      await tester.tap(find.text(ar.settingsSupportLabel));
      await tester.pumpAndSettle();

      expect(
        find.text(ar.legalSupportOpenFailed(supportWhatsAppNumber)),
        findsOneWidget,
      );
    });

    testWidgets('tapping «سياسة الخصوصية» calls the router callback', (
      tester,
    ) async {
      var opened = false;
      await pumpScreen(tester, onOpenPrivacyPolicy: () => opened = true);

      await tester.ensureVisible(find.text(ar.settingsPrivacyPolicyLabel));
      await tester.tap(find.text(ar.settingsPrivacyPolicyLabel));
      await tester.pumpAndSettle();

      expect(opened, isTrue);
    });
  });
}
