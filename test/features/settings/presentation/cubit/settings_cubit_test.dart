import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/documents/usecases/delete_all_documents.dart';
import 'package:war2aty/core/env/app_environment.dart';
import 'package:war2aty/core/env/usecases/get_app_version.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/permissions/permission_service.dart';
import 'package:war2aty/core/permissions/usecases/get_notification_permission.dart';
import 'package:war2aty/core/permissions/usecases/open_notification_permission_settings.dart';
import 'package:war2aty/core/reminders/usecases/delete_all_reminders.dart';
import 'package:war2aty/core/reminders/usecases/get_hide_sensitive_notification_details.dart';
import 'package:war2aty/core/reminders/usecases/set_hide_sensitive_notification_details.dart';
import 'package:war2aty/core/result/result.dart';
import 'package:war2aty/core/settings/usecases/delete_all_app_data.dart';
import 'package:war2aty/core/usage/usecases/get_daily_usage.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/core/voice/usecases/set_narrator_voice.dart';
import 'package:war2aty/core/voice/voice_line.dart';
import 'package:war2aty/features/capture/domain/usecases/get_camera_permission.dart';
import 'package:war2aty/features/capture/domain/usecases/open_permission_settings.dart';
import 'package:war2aty/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:war2aty/features/settings/presentation/cubit/settings_state.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';

import '../../../../support/fakes.dart';
import '../../../../support/voice_fakes.dart';

void main() {
  // Builds a cubit over fake stores and registers its close() teardown.
  SettingsCubit buildCubit({
    FakeNarratorVoiceStore? voiceStore,
    FakeFixedLinePlayer? linePlayer,
    FakeCameraPermissionRepository? cameraPermissionRepo,
    FakeNotificationPermissionRepository? notificationPermissionRepo,
    FakeNotificationPrivacyStore? notificationPrivacyStore,
    FakeDocumentsRepository? documentsRepository,
    FakeRemindersRepository? remindersRepository,
    FakeReminderScheduler? reminderScheduler,
    FakeAppSettingsRepository? settingsRepository,
    FakeUsageRepository? usageRepository,
    String appVersion = '1.0.0',
  }) {
    final voice = voiceStore ?? FakeNarratorVoiceStore();
    final cameraPermission =
        cameraPermissionRepo ??
        FakeCameraPermissionRepository(status: PermissionOutcome.granted);
    final notificationPermission =
        notificationPermissionRepo ?? FakeNotificationPermissionRepository();
    final notificationPrivacy =
        notificationPrivacyStore ?? FakeNotificationPrivacyStore();
    final documents = documentsRepository ?? FakeDocumentsRepository();
    final reminders = remindersRepository ?? FakeRemindersRepository();
    final scheduler = reminderScheduler ?? FakeReminderScheduler();
    final settings = settingsRepository ?? FakeAppSettingsRepository();
    final usage = usageRepository ?? FakeUsageRepository();
    final cubit = SettingsCubit(
      getNarratorVoice: GetNarratorVoice(voice),
      setNarratorVoice: SetNarratorVoice(voice),
      speakFixedLine: speakerThrough(linePlayer ?? FakeFixedLinePlayer()),
      getCameraPermission: GetCameraPermission(cameraPermission),
      openPermissionSettings: OpenPermissionSettings(cameraPermission),
      getNotificationPermission: GetNotificationPermission(
        notificationPermission,
      ),
      openNotificationSettings: OpenNotificationPermissionSettings(
        notificationPermission,
      ),
      getHideSensitiveNotificationDetails: GetHideSensitiveNotificationDetails(
        notificationPrivacy,
      ),
      setHideSensitiveNotificationDetails: SetHideSensitiveNotificationDetails(
        notificationPrivacy,
      ),
      deleteAllDocuments: DeleteAllDocuments(documents),
      deleteAllReminders: DeleteAllReminders(reminders, scheduler),
      deleteAllAppData: DeleteAllAppData(
        DeleteAllDocuments(documents),
        DeleteAllReminders(reminders, scheduler),
        settings,
      ),
      getDailyUsage: GetDailyUsage(usage),
      getAppVersion: GetAppVersion(
        AppEnvironment.dev(isAndroid: false, appVersion: appVersion),
      ),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  const readyDefaults = SettingsReady(
    narratorVoice: NarratorVoice.female,
    cameraPermission: PermissionOutcome.granted,
    notificationPermission: PermissionOutcome.granted,
    hideSensitiveNotificationDetails: true,
    dailyUsage: null,
    appVersion: '1.0.0',
  );

  test('starts loading', () {
    expect(buildCubit().state, const SettingsLoading());
  });

  test('load() reads the persisted settings, falling back to their '
      'defaults', () async {
    final cubit = buildCubit();
    await cubit.load();

    expect(cubit.state, readyDefaults);
  });

  group('the reading voice', () {
    final femalePreview = VoiceLine.voicePreview.assetPathIn(
      NarratorVoice.female,
    );
    final malePreview = VoiceLine.voicePreview.assetPathIn(NarratorVoice.male);

    NarratorVoice? previewing(SettingsCubit cubit) =>
        (cubit.state as SettingsReady).previewingVoice;

    test('choosing a voice shows it and persists it', () async {
      final store = FakeNarratorVoiceStore();
      final cubit = buildCubit(voiceStore: store);
      await cubit.load();

      await cubit.chooseNarratorVoice(NarratorVoice.male);

      expect(
        cubit.state,
        readyDefaults.copyWith(narratorVoice: NarratorVoice.male),
      );
      expect(store.voice, NarratorVoice.male);
    });

    test('a preview plays its own voice and does not choose it', () async {
      final player = FakeFixedLinePlayer()..playToEndGate = Completer<void>();
      final cubit = buildCubit(linePlayer: player);
      await cubit.load();

      final played = cubit.previewVoice(NarratorVoice.male);
      await pumpEventQueue();
      expect(previewing(cubit), NarratorVoice.male);

      player.playToEndGate!.complete();

      expect(await played, isTrue);
      expect(player.played, [malePreview]);
      expect(cubit.state, readyDefaults);
    });

    test('starting one preview takes over from the other', () async {
      final player = FakeFixedLinePlayer()..playToEndGate = Completer<void>();
      final cubit = buildCubit(linePlayer: player);
      await cubit.load();

      final first = cubit.previewVoice(NarratorVoice.female);
      await pumpEventQueue();
      final firstGate = player.playToEndGate!;
      player.playToEndGate = Completer<void>();
      final second = cubit.previewVoice(NarratorVoice.male);
      firstGate.complete();

      expect(await first, isTrue);
      await pumpEventQueue();
      expect(previewing(cubit), NarratorVoice.male);
      expect(player.played, [femalePreview, malePreview]);

      player.playToEndGate!.complete();
      await second;
    });

    test(
      'stopping a preview silences it without reporting a failure',
      () async {
        final player = FakeFixedLinePlayer()..playToEndGate = Completer<void>();
        final cubit = buildCubit(linePlayer: player);
        await cubit.load();
        final played = cubit.previewVoice(NarratorVoice.female);
        await pumpEventQueue();

        await cubit.stopVoicePreview();

        expect(player.playing, isNull);
        expect(previewing(cubit), isNull);
        expect(await played, isTrue);
      },
    );

    test('a preview that cannot play reports it', () async {
      final cubit = buildCubit(
        linePlayer: FakeFixedLinePlayer()
          ..failure = const AudioPlaybackFailure(),
      );
      await cubit.load();

      expect(await cubit.previewVoice(NarratorVoice.female), isFalse);
      expect(previewing(cubit), isNull);
    });
  });

  group('camera permission status (F11-T08)', () {
    test('load() reflects a denied camera permission', () async {
      final cubit = buildCubit(
        cameraPermissionRepo: FakeCameraPermissionRepository(
          status: PermissionOutcome.denied,
        ),
      );

      await cubit.load();

      expect(
        cubit.state,
        readyDefaults.copyWith(cameraPermission: PermissionOutcome.denied),
      );
    });

    test('load() reflects a permanently-denied camera permission', () async {
      final cubit = buildCubit(
        cameraPermissionRepo: FakeCameraPermissionRepository(
          status: PermissionOutcome.permanentlyDenied,
        ),
      );

      await cubit.load();

      expect(
        cubit.state,
        readyDefaults.copyWith(
          cameraPermission: PermissionOutcome.permanentlyDenied,
        ),
      );
    });

    test('load() falls back to denied when the read fails', () async {
      final cubit = buildCubit(
        cameraPermissionRepo: FakeCameraPermissionRepository(
          status: PermissionOutcome.granted,
          fails: true,
        ),
      );

      await cubit.load();

      expect(
        cubit.state,
        readyDefaults.copyWith(cameraPermission: PermissionOutcome.denied),
      );
    });

    test('refreshCameraPermission() updates only cameraPermission', () async {
      final repo = FakeCameraPermissionRepository(
        status: PermissionOutcome.denied,
      );
      final cubit = buildCubit(cameraPermissionRepo: repo);
      await cubit.load();

      repo.status = PermissionOutcome.granted;
      await cubit.refreshCameraPermission();

      expect(
        cubit.state,
        readyDefaults.copyWith(cameraPermission: PermissionOutcome.granted),
      );
    });

    test('refreshCameraPermission() before load() is a no-op', () async {
      final cubit = buildCubit();

      await cubit.refreshCameraPermission();

      expect(cubit.state, const SettingsLoading());
    });

    test('refreshCameraPermission() falls back to denied, same as load(), '
        'when the re-check fails after a successful load()', () async {
      final repo = FakeCameraPermissionRepository(
        status: PermissionOutcome.granted,
      );
      final cubit = buildCubit(cameraPermissionRepo: repo);
      await cubit.load();
      expect(cubit.state, readyDefaults);

      repo.fails = true;
      await cubit.refreshCameraPermission();

      expect(
        cubit.state,
        readyDefaults.copyWith(cameraPermission: PermissionOutcome.denied),
      );
    });

    test('openCameraSettings() calls through to the repository', () async {
      final repo = FakeCameraPermissionRepository(
        status: PermissionOutcome.permanentlyDenied,
      );
      final cubit = buildCubit(cameraPermissionRepo: repo);
      await cubit.load();

      await cubit.openCameraSettings();

      expect(repo.openSettingsCount, 1);
    });

    test(
      'openCameraSettings() does not throw when the repository fails',
      () async {
        final repo = FakeCameraPermissionRepository(
          status: PermissionOutcome.permanentlyDenied,
          fails: true,
        );
        final cubit = buildCubit(cameraPermissionRepo: repo);
        await cubit.load();

        await cubit.openCameraSettings();

        expect(repo.openSettingsCount, 1);
      },
    );
  });

  group('notification permission status (F11-T09)', () {
    test('load() reflects a denied notification permission', () async {
      final cubit = buildCubit(
        notificationPermissionRepo: FakeNotificationPermissionRepository(
          status: PermissionOutcome.denied,
        ),
      );

      await cubit.load();

      expect(
        cubit.state,
        readyDefaults.copyWith(
          notificationPermission: PermissionOutcome.denied,
        ),
      );
    });

    test(
      'load() reflects a permanently-denied notification permission',
      () async {
        final cubit = buildCubit(
          notificationPermissionRepo: FakeNotificationPermissionRepository(
            status: PermissionOutcome.permanentlyDenied,
          ),
        );

        await cubit.load();

        expect(
          cubit.state,
          readyDefaults.copyWith(
            notificationPermission: PermissionOutcome.permanentlyDenied,
          ),
        );
      },
    );

    test('load() falls back to denied when the read fails', () async {
      final cubit = buildCubit(
        notificationPermissionRepo: FakeNotificationPermissionRepository(
          fails: true,
        ),
      );

      await cubit.load();

      expect(
        cubit.state,
        readyDefaults.copyWith(
          notificationPermission: PermissionOutcome.denied,
        ),
      );
    });

    test(
      'refreshNotificationPermission() updates only notificationPermission',
      () async {
        final repo = FakeNotificationPermissionRepository(
          status: PermissionOutcome.denied,
        );
        final cubit = buildCubit(notificationPermissionRepo: repo);
        await cubit.load();

        repo.status = PermissionOutcome.granted;
        await cubit.refreshNotificationPermission();

        expect(
          cubit.state,
          readyDefaults.copyWith(
            notificationPermission: PermissionOutcome.granted,
          ),
        );
      },
    );

    test('refreshNotificationPermission() before load() is a no-op', () async {
      final cubit = buildCubit();

      await cubit.refreshNotificationPermission();

      expect(cubit.state, const SettingsLoading());
    });

    test('refreshNotificationPermission() falls back to denied, same as '
        'load(), when the re-check fails after a successful load()', () async {
      final repo = FakeNotificationPermissionRepository();
      final cubit = buildCubit(notificationPermissionRepo: repo);
      await cubit.load();
      expect(cubit.state, readyDefaults);

      repo.fails = true;
      await cubit.refreshNotificationPermission();

      expect(
        cubit.state,
        readyDefaults.copyWith(
          notificationPermission: PermissionOutcome.denied,
        ),
      );
    });

    test(
      'openNotificationSettings() calls through to the repository',
      () async {
        final repo = FakeNotificationPermissionRepository(
          status: PermissionOutcome.permanentlyDenied,
        );
        final cubit = buildCubit(notificationPermissionRepo: repo);
        await cubit.load();

        await cubit.openNotificationSettings();

        expect(repo.openSettingsCount, 1);
      },
    );

    test(
      'openNotificationSettings() does not throw when the repository fails',
      () async {
        final repo = FakeNotificationPermissionRepository(
          status: PermissionOutcome.permanentlyDenied,
          fails: true,
        );
        final cubit = buildCubit(notificationPermissionRepo: repo);
        await cubit.load();

        await cubit.openNotificationSettings();

        expect(repo.openSettingsCount, 1);
      },
    );
  });

  group('notification-privacy toggle (F11-T10)', () {
    test('load() defaults to hidden (on)', () async {
      final cubit = buildCubit();

      await cubit.load();

      expect(cubit.state, readyDefaults);
    });

    test('load() reflects a previously revealed choice', () async {
      final cubit = buildCubit(
        notificationPrivacyStore: FakeNotificationPrivacyStore(false),
      );

      await cubit.load();

      expect(
        cubit.state,
        readyDefaults.copyWith(hideSensitiveNotificationDetails: false),
      );
    });

    test('setHideSensitiveNotificationDetails() emits and persists', () async {
      final store = FakeNotificationPrivacyStore();
      final cubit = buildCubit(notificationPrivacyStore: store);
      await cubit.load();

      await cubit.setHideSensitiveNotificationDetails(false);

      expect(
        cubit.state,
        readyDefaults.copyWith(hideSensitiveNotificationDetails: false),
      );
      expect(await store.readHideSensitiveDetails(), isFalse);
    });

    test(
      'setHideSensitiveNotificationDetails() before load() is a no-op',
      () async {
        final store = FakeNotificationPrivacyStore();
        final cubit = buildCubit(notificationPrivacyStore: store);

        await cubit.setHideSensitiveNotificationDetails(false);

        expect(cubit.state, const SettingsLoading());
        expect(await store.readHideSensitiveDetails(), isNull);
      },
    );
  });

  group('delete all documents (F11-T11)', () {
    test('deleteAllDocuments() calls through to the repository', () async {
      final repo = FakeDocumentsRepository();
      final cubit = buildCubit(documentsRepository: repo);
      await cubit.load();

      final ok = await cubit.deleteAllDocuments();

      expect(ok, isTrue);
      expect(repo.deleteAllCalled, isTrue);
    });

    test('deleteAllDocuments() answers false on failure', () async {
      final repo = FakeDocumentsRepository()
        ..deleteAllOutcome = const Err(LocalDatabaseFailure());
      final cubit = buildCubit(documentsRepository: repo);
      await cubit.load();

      final ok = await cubit.deleteAllDocuments();

      expect(ok, isFalse);
    });

    test('deleteAllDocuments() before load() is a no-op', () async {
      final repo = FakeDocumentsRepository();
      final cubit = buildCubit(documentsRepository: repo);

      final ok = await cubit.deleteAllDocuments();

      expect(ok, isFalse);
      expect(repo.deleteAllCalled, isFalse);
    });
  });

  group('delete all reminders (F11-T11)', () {
    test('deleteAllReminders() calls through and reconciles', () async {
      final repo = FakeRemindersRepository();
      final scheduler = FakeReminderScheduler();
      final cubit = buildCubit(
        remindersRepository: repo,
        reminderScheduler: scheduler,
      );
      await cubit.load();

      final ok = await cubit.deleteAllReminders();

      expect(ok, isTrue);
      expect(repo.deleteAllCalled, isTrue);
      expect(scheduler.reconcileCount, 1);
    });

    test('deleteAllReminders() answers false on failure', () async {
      final repo = FakeRemindersRepository()
        ..deleteAllOutcome = const Err(LocalDatabaseFailure());
      final cubit = buildCubit(remindersRepository: repo);
      await cubit.load();

      final ok = await cubit.deleteAllReminders();

      expect(ok, isFalse);
    });

    test('deleteAllReminders() before load() is a no-op', () async {
      final repo = FakeRemindersRepository();
      final cubit = buildCubit(remindersRepository: repo);

      final ok = await cubit.deleteAllReminders();

      expect(ok, isFalse);
      expect(repo.deleteAllCalled, isFalse);
    });
  });

  group('delete all app data (F11-T11)', () {
    test('deleteAllAppData() clears everything and reloads', () async {
      final settings = FakeAppSettingsRepository();
      final cubit = buildCubit(settingsRepository: settings);
      await cubit.load();

      final ok = await cubit.deleteAllAppData();

      expect(ok, isTrue);
      expect(settings.clearCalled, isTrue);
      // load() re-ran after the wipe, so the state is still SettingsReady —
      // not left stale from before the wipe.
      expect(cubit.state, isA<SettingsReady>());
    });

    test('deleteAllAppData() does not reload on failure', () async {
      final settings = FakeAppSettingsRepository()
        ..clearOutcome = const Err(LocalDatabaseFailure());
      final cubit = buildCubit(settingsRepository: settings);
      await cubit.load();
      final before = cubit.state;

      final ok = await cubit.deleteAllAppData();

      expect(ok, isFalse);
      expect(cubit.state, same(before));
    });

    test('deleteAllAppData() before load() is a no-op', () async {
      final settings = FakeAppSettingsRepository();
      final cubit = buildCubit(settingsRepository: settings);

      final ok = await cubit.deleteAllAppData();

      expect(ok, isFalse);
      expect(settings.clearCalled, isFalse);
    });
  });

  group('about section (F11-T12)', () {
    test('load() reflects nothing cached yet as a null dailyUsage', () async {
      final cubit = buildCubit();

      await cubit.load();

      expect(cubit.state, readyDefaults);
      expect((cubit.state as SettingsReady).dailyUsage, isNull);
    });

    test('load() reflects today\'s cached quota', () async {
      final usage = FakeUsageRepository(
        seed: usageWith(limit: 3, remaining: 2),
      );
      final cubit = buildCubit(usageRepository: usage);

      await cubit.load();

      expect(
        (cubit.state as SettingsReady).dailyUsage,
        usageWith(limit: 3, remaining: 2),
      );
    });

    test('load() reads the platform version', () async {
      final cubit = buildCubit(appVersion: '2.3.1');

      await cubit.load();

      expect((cubit.state as SettingsReady).appVersion, '2.3.1');
    });
  });
}
