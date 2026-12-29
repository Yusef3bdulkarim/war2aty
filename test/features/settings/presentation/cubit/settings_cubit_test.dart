import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/env/app_environment.dart';
import 'package:war2aty/core/env/usecases/get_app_version.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/papers/usecases/delete_all_papers.dart';
import 'package:war2aty/core/permissions/permission_service.dart';
import 'package:war2aty/core/permissions/usecases/get_notification_permission.dart';
import 'package:war2aty/core/permissions/usecases/open_notification_permission_settings.dart';
import 'package:war2aty/core/reminders/usecases/delete_all_reminders.dart';
import 'package:war2aty/core/result/result.dart';
import 'package:war2aty/core/settings/usecases/delete_all_app_data.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/core/voice/usecases/set_narrator_voice.dart';
import 'package:war2aty/core/voice/voice_line.dart';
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
    FakeNotificationPermissionRepository? notificationPermissionRepo,
    FakePapersRepository? papersRepository,
    FakeRemindersRepository? remindersRepository,
    FakeReminderScheduler? reminderScheduler,
    FakeAppSettingsRepository? settingsRepository,
    String appVersion = '1.0.0',
  }) {
    final voice = voiceStore ?? FakeNarratorVoiceStore();
    final notificationPermission =
        notificationPermissionRepo ?? FakeNotificationPermissionRepository();
    final papers = papersRepository ?? FakePapersRepository();
    final reminders = remindersRepository ?? FakeRemindersRepository();
    final scheduler = reminderScheduler ?? FakeReminderScheduler();
    final settings = settingsRepository ?? FakeAppSettingsRepository();
    final cubit = SettingsCubit(
      getNarratorVoice: GetNarratorVoice(voice),
      setNarratorVoice: SetNarratorVoice(voice),
      speakFixedLine: speakerThrough(linePlayer ?? FakeFixedLinePlayer()),
      getNotificationPermission: GetNotificationPermission(
        notificationPermission,
      ),
      openNotificationSettings: OpenNotificationPermissionSettings(
        notificationPermission,
      ),
      deleteAllAppData: DeleteAllAppData(
        DeleteAllPapers(papers),
        DeleteAllReminders(reminders, scheduler),
        settings,
      ),
      getAppVersion: GetAppVersion(
        AppEnvironment.dev(isAndroid: false, appVersion: appVersion),
      ),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  const readyDefaults = SettingsReady(
    narratorVoice: NarratorVoice.female,
    notificationsAreOff: false,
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

  group('notifications being off', () {
    bool areOff(SettingsCubit cubit) =>
        (cubit.state as SettingsReady).notificationsAreOff;

    for (final permission in [
      PermissionOutcome.denied,
      PermissionOutcome.permanentlyDenied,
    ]) {
      test('is known from a ${permission.name} permission', () async {
        final cubit = buildCubit(
          notificationPermissionRepo: FakeNotificationPermissionRepository(
            status: permission,
          ),
        );

        await cubit.load();

        expect(areOff(cubit), isTrue);
      });
    }

    test('is not claimed when the permission cannot be read', () async {
      final cubit = buildCubit(
        notificationPermissionRepo: FakeNotificationPermissionRepository(
          fails: true,
        ),
      );

      await cubit.load();

      expect(areOff(cubit), isFalse);
    });

    test('ends once a refresh finds them allowed', () async {
      final repo = FakeNotificationPermissionRepository(
        status: PermissionOutcome.denied,
      );
      final cubit = buildCubit(notificationPermissionRepo: repo);
      await cubit.load();

      repo.status = PermissionOutcome.granted;
      await cubit.refreshNotifications();

      expect(cubit.state, readyDefaults);
    });

    test(
      'a refresh keeps a preview that started while it was reading',
      () async {
        final player = FakeFixedLinePlayer()..playToEndGate = Completer<void>();
        final cubit = buildCubit(linePlayer: player);
        await cubit.load();

        final refreshed = cubit.refreshNotifications();
        final played = cubit.previewVoice(NarratorVoice.male);
        await refreshed;

        expect(
          (cubit.state as SettingsReady).previewingVoice,
          NarratorVoice.male,
        );
        player.playToEndGate!.complete();
        await played;
      },
    );

    test('a refresh before load() is a no-op', () async {
      final cubit = buildCubit();

      await cubit.refreshNotifications();

      expect(cubit.state, const SettingsLoading());
    });

    test('opening the phone settings survives a failure', () async {
      final repo = FakeNotificationPermissionRepository(
        status: PermissionOutcome.permanentlyDenied,
        fails: true,
      );
      final cubit = buildCubit(notificationPermissionRepo: repo);
      await cubit.load();

      await cubit.openNotificationSettings();

      expect(repo.openSettingsCount, 1);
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
    test('load() reads the platform version', () async {
      final cubit = buildCubit(appVersion: '2.3.1');

      await cubit.load();

      expect((cubit.state as SettingsReady).appVersion, '2.3.1');
    });
  });
}
