import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:war2aty/app/app.dart';
import 'package:war2aty/app/di/service_locator.dart';
import 'package:war2aty/app/launch_status.dart';
import 'package:war2aty/app/notifications/reminder_notification_taps.dart';
import 'package:war2aty/app/router/app_router.dart';
import 'package:war2aty/app/share/shared_image_opener.dart';
import 'package:war2aty/app/shell/scaffold_with_nav_bar.dart';
import 'package:war2aty/core/accessibility/text_size.dart';
import 'package:war2aty/core/accessibility/text_size_cubit.dart';
import 'package:war2aty/core/accessibility/usecases/get_text_size.dart';
import 'package:war2aty/core/accessibility/usecases/set_text_size.dart';
import 'package:war2aty/core/audio/reading_speed_cubit.dart';
import 'package:war2aty/core/audio/usecases/get_default_reading_speed.dart';
import 'package:war2aty/core/audio/usecases/next_reading_speed.dart';
import 'package:war2aty/core/audio/usecases/set_default_reading_speed.dart';
import 'package:war2aty/core/env/app_environment.dart';
import 'package:war2aty/core/env/usecases/get_app_version.dart';
import 'package:war2aty/core/legal/presentation/legal_links_cubit.dart';
import 'package:war2aty/core/legal/system_legal_link_repository.dart';
import 'package:war2aty/core/legal/usecases/open_legal_link.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/papers/usecases/delete_all_papers.dart';
import 'package:war2aty/core/papers/usecases/watch_papers.dart';
import 'package:war2aty/core/permissions/permission_service.dart';
import 'package:war2aty/core/permissions/usecases/get_notification_permission.dart';
import 'package:war2aty/core/permissions/usecases/open_notification_permission_settings.dart';
import 'package:war2aty/core/reminders/usecases/delete_all_reminders.dart';
import 'package:war2aty/core/result/result.dart';
import 'package:war2aty/core/settings/usecases/delete_all_app_data.dart';
import 'package:war2aty/core/usage/usecases/watch_daily_usage.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/core/voice/usecases/set_narrator_voice.dart';
import 'package:war2aty/core/widgets/camera_tile.dart';
import 'package:war2aty/features/bootstrap/domain/entities/bootstrap_stage.dart';
import 'package:war2aty/features/bootstrap/domain/usecases/finish_launch.dart';
import 'package:war2aty/features/bootstrap/domain/usecases/initialize_app.dart';
import 'package:war2aty/features/bootstrap/presentation/cubit/app_update_cubit.dart';
import 'package:war2aty/features/bootstrap/presentation/cubit/bootstrap_cubit.dart';
import 'package:war2aty/features/bootstrap/presentation/widgets/launch_landing.dart';
import 'package:war2aty/features/capture/domain/entities/capture_source.dart';
import 'package:war2aty/features/capture/domain/usecases/check_capture_readiness.dart';
import 'package:war2aty/features/capture/domain/usecases/cleanup_capture_files.dart';
import 'package:war2aty/features/capture/domain/usecases/get_camera_permission.dart';
import 'package:war2aty/features/capture/domain/usecases/open_permission_settings.dart';
import 'package:war2aty/features/capture/domain/usecases/pick_image_from_gallery.dart';
import 'package:war2aty/features/capture/domain/usecases/receive_shared_image.dart';
import 'package:war2aty/features/capture/domain/usecases/request_camera_permission.dart';
import 'package:war2aty/features/capture/presentation/cubit/camera_permission_cubit.dart';
import 'package:war2aty/features/capture/presentation/cubit/capture_gate_cubit.dart';
import 'package:war2aty/features/capture/presentation/cubit/gallery_picker_cubit.dart';
import 'package:war2aty/features/home/presentation/cubit/home_cubit.dart';
import 'package:war2aty/features/home/presentation/screens/home_screen.dart';
import 'package:war2aty/features/paper/presentation/screens/papers_list_screen.dart';
import 'package:war2aty/features/reminders/presentation/screens/reminders_list_screen.dart';
import 'package:war2aty/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:war2aty/features/settings/presentation/screens/settings_screen.dart';

import '../support/app_update.dart';
import '../support/fakes.dart';
import '../support/paper_cards_voice.dart';
import '../support/pump_app.dart';
import '../support/ui_audit.dart';
import '../support/voice_fakes.dart';

void main() {
  setUp(getIt.reset);
  tearDown(getIt.reset);

  /// Whether the deferred launch housekeeping has run (F27-P01).
  var housekeepingRan = false;
  setUp(() => housekeepingRan = false);

  /// Boots the real app widget.
  Future<void> pumpShell(
    WidgetTester tester, {
    bool hasReminderTap = false,
    bool settle = true,
  }) async {
    final usage = FakeUsageRepository();
    addTearDown(usage.dispose);
    registerPaperCardsVoice();
    getIt
      // An empty launch sequence succeeds immediately, so the shell is shown.
      ..registerFactory<BootstrapCubit>(
        () => BootstrapCubit(
          InitializeApp(const []),
          finishLaunch: FinishLaunch([
            BootstrapStep(BootstrapStage.usage, () async {
              housekeepingRan = true;
              return const Ok(null);
            }, critical: false),
          ]),
        ),
      )
      ..registerFactory<AppUpdateCubit>(() => appUpdateCubit(usage: usage))
      ..registerFactory<HomeCubit>(
        () => HomeCubit(
          watchDailyUsage: WatchDailyUsage(usage),
          watchPapers: WatchPapers(FakePapersRepository()),
        ),
      )
      ..registerFactory<CaptureGateCubit>(
        () => CaptureGateCubit(
          checkCaptureReadiness: CheckCaptureReadiness(
            FakeConnectivityService(),
            usage,
          ),
        ),
      )
      // Denied, so tapping «صوّر ورقتك» lands on the permission sheet — the
      // state a first-time user is actually in.
      ..registerFactory<CameraPermissionCubit>(() {
        final permissions = FakeCameraPermissionRepository(
          status: PermissionOutcome.denied,
        );
        return CameraPermissionCubit(
          getCameraPermission: GetCameraPermission(permissions),
          requestCameraPermission: RequestCameraPermission(permissions),
          openPermissionSettings: OpenPermissionSettings(permissions),
          speakFixedLine: speakerThrough(FakeFixedLinePlayer()),
        );
      })
      // The picker is held open (never completes), so navigating into the
      // gallery route stays there instead of immediately popping on a result.
      ..registerFactory<GalleryPickerCubit>(
        () => GalleryPickerCubit(
          pickImageFromGallery: PickImageFromGallery(
            FakeImagePickerService()..gate = Completer<void>(),
          ),
        ),
      )
      ..registerFactory<TextSizeCubit>(() {
        final store = FakeTextSizeStore();
        return TextSizeCubit(
          getTextSize: GetTextSize(store),
          setTextSize: SetTextSize(store),
        );
      })
      ..registerFactory<ReadingSpeedCubit>(() {
        final store = FakeDefaultReadingSpeedStore();
        return ReadingSpeedCubit(
          GetDefaultReadingSpeed(store),
          SetDefaultReadingSpeed(store),
          const NextReadingSpeed(),
        );
      })
      ..registerFactory<SettingsCubit>(() {
        final voiceStore = FakeNarratorVoiceStore();
        final notificationPermissions = FakeNotificationPermissionRepository(
          status: PermissionOutcome.denied,
        );
        final papersRepository = FakePapersRepository();
        final remindersRepository = FakeRemindersRepository();
        final reminderScheduler = FakeReminderScheduler();
        final settingsRepository = FakeAppSettingsRepository();
        return SettingsCubit(
          getNarratorVoice: GetNarratorVoice(voiceStore),
          setNarratorVoice: SetNarratorVoice(voiceStore),
          speakFixedLine: speakerThrough(FakeFixedLinePlayer()),
          getNotificationPermission: GetNotificationPermission(
            notificationPermissions,
          ),
          openNotificationSettings: OpenNotificationPermissionSettings(
            notificationPermissions,
          ),
          deleteAllAppData: DeleteAllAppData(
            DeleteAllPapers(papersRepository),
            DeleteAllReminders(remindersRepository, reminderScheduler),
            settingsRepository,
          ),
          getAppVersion: GetAppVersion(AppEnvironment.dev(isAndroid: false)),
        );
      })
      // F27-T20: app-scoped in `WaraqtiApp`, so every test that builds it
      // needs one. A fake that records rather than leaving the app.
      ..registerFactory<LegalLinksCubit>(
        () => LegalLinksCubit(
          openLegalLink: OpenLegalLink(
            SystemLegalLinkRepository(FakeExternalLinkService()),
          ),
        ),
      )
      ..registerLazySingleton<ReminderNotificationTaps>(
        ReminderNotificationTaps.new,
      )
      ..registerLazySingleton<LaunchStatus>(LaunchStatus.new)
      ..registerLazySingleton<GoRouter>(
        () => createAppRouter(launchStatus: getIt()),
      )
      ..registerLazySingleton<SharedImageOpener>(() {
        final service = FakeSharedImageService();
        final readiness = CheckCaptureReadiness(
          FakeConnectivityService(),
          FakeUsageRepository(),
        );
        return SharedImageOpener(
          service: service,
          receiveSharedImage: ReceiveSharedImage(service, readiness),
          checkCaptureReadiness: readiness,
          cleanupFiles: CleanupCaptureFiles(FakeCaptureFileCleanup()),
          router: getIt(),
        );
      });
    if (hasReminderTap) getIt<ReminderNotificationTaps>().open('r1');
    if (settle) reduceMotion(tester);
    await tester.pumpWidget(const WaraqtiApp());
    if (settle) await tester.pumpAndSettle();
  }

  TextDirection navDirection(WidgetTester tester) =>
      Directionality.of(tester.element(find.byType(ScaffoldWithNavBar)));

  /// The design's bar is custom-drawn, so it is found by its shell widget
  /// rather than by Material's [NavigationBar].
  Finder navBar() => find.byType(ScaffoldWithNavBar);

  // F27-T15: the app replaces the root `MediaQuery.textScaler` with its own,
  // and used to do so unconditionally -- so a phone set to 200 % in Android's
  // accessibility settings rendered this app at 100 %. `resolveTextScaler` is
  // unit-tested next to `TextSize`; this is the wiring, through the real app.
  group('the OS text size reaches the tree (F27-T15)', () {
    /// The scaler every screen below the app builder actually sees.
    double effectiveScale(WidgetTester tester) =>
        MediaQuery.textScalerOf(
          tester.element(find.byType(ScaffoldWithNavBar)),
        ).scale(14) /
        14;

    testWidgets('a phone set larger than the in-app choice wins', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpShell(tester);

      // `TextSize.normal` is what the fake store answers, so before this the
      // tree saw 1.0 here however large the phone's setting was.
      expect(effectiveScale(tester), closeTo(2, 0.0001));
    });

    testWidgets('a phone past the audited ceiling is capped, not obeyed', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpShell(tester);

      expect(effectiveScale(tester), closeTo(kMaxTextScale, 0.0001));
    });

    testWidgets('a phone at its default still renders at the design size', (
      tester,
    ) async {
      await pumpShell(tester);

      expect(effectiveScale(tester), closeTo(1, 0.0001));
    });
  });

  testWidgets('the tab names are whole at the largest text', (tester) async {
    await loadAppFont(tester);
    setAuditSurface(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpShell(tester);

    const strings = ArStrings();
    for (final name in [
      strings.navHome,
      strings.navDocuments,
      strings.navReminders,
      strings.navSettings,
    ]) {
      final label = tester.renderObject<RenderParagraph>(find.text(name).last);
      expect(label.didExceedMaxLines, isFalse, reason: name);
    }
  });

  Future<void> pumpUntilTealLeaves(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('the launch lands on the camera tile of Home', (tester) async {
    await pumpShell(tester, settle: false);
    await pumpUntilTealLeaves(tester);

    final landing = tester.widget<LaunchLanding>(find.byType(LaunchLanding));
    expect(landing.tile, tester.getRect(find.byType(CameraTile)));

    await tester.pumpAndSettle();
    expect(find.byType(LaunchLanding), findsNothing);
  });

  testWidgets('a launch from a reminder fades instead of landing', (
    tester,
  ) async {
    await pumpShell(tester, settle: false, hasReminderTap: true);
    await pumpUntilTealLeaves(tester);

    expect(find.byType(CameraTile), findsOneWidget);
    expect(find.byType(LaunchLanding), findsNothing);
    getIt<ReminderNotificationTaps>().take();
    await tester.pumpAndSettle();
  });

  testWidgets('a first launch opens Home, with no page before it', (
    tester,
  ) async {
    await pumpShell(tester);

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('boots to a 4-tab shell in Arabic (RTL)', (tester) async {
    await pumpShell(tester);
    const ar = ArStrings();

    expect(navBar(), findsOneWidget);
    expect(find.text(ar.navHome), findsWidgets);
    expect(find.text(ar.navDocuments), findsWidgets);
    expect(find.text(ar.navReminders), findsWidgets);
    expect(find.text(ar.navSettings), findsWidgets);
    expect(navDirection(tester), TextDirection.rtl);
  });

  testWidgets('stays Arabic on a phone set to English', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await pumpShell(tester);

    expect(find.text(const ArStrings().navSettings), findsWidgets);
    expect(navDirection(tester), TextDirection.rtl);
  });

  testWidgets('the nav bar is opaque, so nothing shows through it (F27-T21)', (
    tester,
  ) async {
    // It was 94% opaque over a blur. Home's content runs on under the bar,
    // and its cards' shadows showed through as faint grey smudges — visible
    // in the store screenshots, and reading as dirt rather than glass. The
    // owner chose an opaque bar.
    await pumpShell(tester);

    expect(
      find.descendant(of: navBar(), matching: find.byType(BackdropFilter)),
      findsNothing,
      reason: 'a blur only exists to be seen through',
    );

    final bars = tester
        .widgetList<DecoratedBox>(
          find.descendant(of: navBar(), matching: find.byType(DecoratedBox)),
        )
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .where(
          (decoration) =>
              decoration.border != null &&
              decoration.shape == BoxShape.rectangle,
        );
    expect(bars, hasLength(1), reason: 'the bar is the one bordered box');
    expect(bars.single.color?.a, 1.0, reason: 'fully opaque');
  });

  testWidgets('runs the deferred housekeeping once the shell is up (F27-P01)', (
    tester,
  ) async {
    await pumpShell(tester);

    // It is held back until the splash has faded off the first screen, so its
    // platform work cannot stutter the animation; then it runs.
    expect(housekeepingRan, isTrue);
  });

  testWidgets('builds only the Home tab at launch (F27-P01)', (tester) async {
    await pumpShell(tester);

    // The other tabs are built the first time they are opened, so none of
    // their work lands in the launch's first frames.
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(PapersListScreen, skipOffstage: false), findsNothing);
    expect(find.byType(RemindersListScreen, skipOffstage: false), findsNothing);
    expect(find.byType(SettingsScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('asks for dark status-bar icons on the light screens', (
    tester,
  ) async {
    await pumpShell(tester);

    // The app-wide default (F21). Without it, white icons asked for by the
    // result hero or the camera would stay on over Home's light surface.
    final regions = tester.widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
    );
    expect(regions, isNotEmpty);
    expect(
      regions.map((region) => region.value),
      everyElement(SystemUiOverlayStyle.dark),
    );
  });

  testWidgets('the settings tab opens the real settings screen (F11-T01)', (
    tester,
  ) async {
    await pumpShell(tester);
    const ar = ArStrings();

    await tester.tap(find.text(ar.navSettings).last);
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  group('a settings sheet on a small phone at the largest text', () {
    const ar = ArStrings();

    Future<double> openAndFindBottomOf(
      WidgetTester tester, {
      required String row,
      required String lastThingInTheSheet,
    }) async {
      await loadAppFont(tester);
      setAuditSurface(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpShell(tester);
      await tester.tap(find.text(ar.navSettings).last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(row));
      await tester.pumpAndSettle();
      final centre = tester.getCenter(find.text(row));
      if (centre.dy > 520) {
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          Offset(0, 300 - centre.dy),
        );
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text(row));
      await tester.pumpAndSettle();
      final last = find.text(lastThingInTheSheet).last;
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      expect(last.hitTestable(), findsOneWidget);
      return tester.getBottomLeft(last).dy;
    }

    testWidgets('shows the way out of deleting everything', (tester) async {
      final bottom = await openAndFindBottomOf(
        tester,
        row: ar.settingsDeleteAllAppDataLabel,
        lastThingInTheSheet: ar.actionCancel,
      );

      expect(bottom, lessThan(kAuditPhoneSize.height));
    });

    testWidgets('opens over the bottom bar', (tester) async {
      await openAndFindBottomOf(
        tester,
        row: ar.settingsTextSizeLabel,
        lastThingInTheSheet: ar.settingsTextSizeVeryLargeDescription,
      );

      expect(find.text(ar.navHome).hitTestable(), findsNothing);
    });

    testWidgets('a chosen text size closes it and keeps Settings open', (
      tester,
    ) async {
      await openAndFindBottomOf(
        tester,
        row: ar.settingsTextSizeLabel,
        lastThingInTheSheet: ar.settingsTextSizeVeryLargeDescription,
      );

      await tester.tap(find.text(ar.settingsTextSizeVeryLargeDescription));
      await tester.pumpAndSettle();

      expect(find.text(ar.settingsTextSizeVeryLargeDescription), findsNothing);
      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  });

  group('into capture', () {
    const ar = ArStrings();

    testWidgets('the scan card opens capture with the camera', (tester) async {
      await pumpShell(tester);

      await tester.tap(find.text(ar.homeScanTitle));
      await tester.pumpAndSettle();

      expect(
        getIt<GoRouter>().state.uri.toString(),
        AppRoutes.captureWith(CaptureSource.camera),
      );
    });

    testWidgets('«اختار صورة» opens capture with the gallery', (tester) async {
      await pumpShell(tester);

      await tester.ensureVisible(find.text(ar.homePickImage));
      await tester.tap(find.text(ar.homePickImage));
      // The gallery route holds a spinner behind the system picker, which never
      // settles — pump frames rather than settling.
      await tester.pump();
      await tester.pump();

      expect(
        getIt<GoRouter>().state.uri.toString(),
        AppRoutes.captureWith(CaptureSource.gallery),
      );
    });

    testWidgets('capture takes the whole screen, without the nav bar', (
      tester,
    ) async {
      await pumpShell(tester);

      await tester.tap(find.text(ar.homeScanTitle));
      await tester.pumpAndSettle();

      // Scanning is a task to finish and leave, not a place to browse.
      expect(navBar(), findsNothing);
    });

    testWidgets('the camera asks permission before anything else', (
      tester,
    ) async {
      await pumpShell(tester);

      await tester.tap(find.text(ar.homeScanTitle));
      await tester.pumpAndSettle();

      expect(find.text(ar.cameraPermissionTitle), findsOneWidget);
    });

    testWidgets('leaving capture returns to Home, not out of the app', (
      tester,
    ) async {
      await pumpShell(tester);

      await tester.tap(find.text(ar.homeScanTitle));
      await tester.pumpAndSettle();

      // The pushed screen must offer a way back rather than trapping the user.
      await tester.tap(find.byTooltip(ar.actionBack));
      await tester.pumpAndSettle();

      expect(navBar(), findsOneWidget);
      expect(find.text(ar.homeTitle), findsOneWidget);
    });
  });
}
