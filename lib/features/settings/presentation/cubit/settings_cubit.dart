import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/documents/usecases/delete_all_documents.dart';
import '../../../../core/env/usecases/get_app_version.dart';
import '../../../../core/permissions/permission_service.dart';
import '../../../../core/permissions/usecases/get_notification_permission.dart';
import '../../../../core/permissions/usecases/open_notification_permission_settings.dart';
import '../../../../core/reminders/usecases/delete_all_reminders.dart';
import '../../../../core/reminders/usecases/get_hide_sensitive_notification_details.dart';
import '../../../../core/reminders/usecases/set_hide_sensitive_notification_details.dart';
import '../../../../core/settings/usecases/delete_all_app_data.dart';
import '../../../../core/usage/usecases/get_daily_usage.dart';
import '../../../../core/voice/usecases/get_narrator_voice.dart';
import '../../../../core/voice/usecases/set_narrator_voice.dart';
import '../../../../core/voice/usecases/speak_fixed_line.dart';
import '../../../../core/voice/voice_line.dart';
import '../../../capture/domain/usecases/get_camera_permission.dart';
import '../../../capture/domain/usecases/open_permission_settings.dart';
import '../../../voice/domain/entities/narrator_voice.dart';
import 'settings_state.dart';

/// Drives the settings screen (F11-T02 onward). Depends on use cases only.
final class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({
    required GetNarratorVoice getNarratorVoice,
    required SetNarratorVoice setNarratorVoice,
    required SpeakFixedLine speakFixedLine,
    required GetCameraPermission getCameraPermission,
    required OpenPermissionSettings openPermissionSettings,
    required GetNotificationPermission getNotificationPermission,
    required OpenNotificationPermissionSettings openNotificationSettings,
    required GetHideSensitiveNotificationDetails
    getHideSensitiveNotificationDetails,
    required SetHideSensitiveNotificationDetails
    setHideSensitiveNotificationDetails,
    required DeleteAllDocuments deleteAllDocuments,
    required DeleteAllReminders deleteAllReminders,
    required DeleteAllAppData deleteAllAppData,
    required GetDailyUsage getDailyUsage,
    required GetAppVersion getAppVersion,
  }) : _getNarratorVoice = getNarratorVoice,
       _setNarratorVoice = setNarratorVoice,
       _speakFixedLine = speakFixedLine,
       _getCameraPermission = getCameraPermission,
       _openPermissionSettings = openPermissionSettings,
       _getNotificationPermission = getNotificationPermission,
       _openNotificationSettings = openNotificationSettings,
       _getHideSensitiveNotificationDetails =
           getHideSensitiveNotificationDetails,
       _setHideSensitiveNotificationDetails =
           setHideSensitiveNotificationDetails,
       _deleteAllDocuments = deleteAllDocuments,
       _deleteAllReminders = deleteAllReminders,
       _deleteAllAppData = deleteAllAppData,
       _getDailyUsage = getDailyUsage,
       _getAppVersion = getAppVersion,
       super(const SettingsLoading());

  final GetNarratorVoice _getNarratorVoice;
  final SetNarratorVoice _setNarratorVoice;
  final SpeakFixedLine _speakFixedLine;
  final GetCameraPermission _getCameraPermission;
  final OpenPermissionSettings _openPermissionSettings;
  final GetNotificationPermission _getNotificationPermission;
  final OpenNotificationPermissionSettings _openNotificationSettings;
  final GetHideSensitiveNotificationDetails
  _getHideSensitiveNotificationDetails;
  final SetHideSensitiveNotificationDetails
  _setHideSensitiveNotificationDetails;
  final DeleteAllDocuments _deleteAllDocuments;
  final DeleteAllReminders _deleteAllReminders;
  final DeleteAllAppData _deleteAllAppData;
  final GetDailyUsage _getDailyUsage;
  final GetAppVersion _getAppVersion;

  /// Reads every persisted setting once, on screen mount.
  ///
  /// Every read below is kicked off together rather than one `await` after
  /// another — they don't depend on each other, so waiting on them
  /// sequentially only added up their latencies for no reason (the settings
  /// screen visibly stalling on open, F11 perceived-hang bug).
  Future<void> load() async {
    final narratorVoiceFuture = _getNarratorVoice();
    final cameraPermissionFuture = _getCameraPermission();
    final notificationPermissionFuture = _getNotificationPermission();
    final hideSensitiveNotificationDetailsFuture =
        _getHideSensitiveNotificationDetails();
    final dailyUsageFuture = _getDailyUsage();

    final narratorVoice = await narratorVoiceFuture;
    final cameraPermission =
        (await cameraPermissionFuture).valueOrNull ?? PermissionOutcome.denied;
    final notificationPermission =
        (await notificationPermissionFuture).valueOrNull ??
        PermissionOutcome.denied;
    final hideSensitiveNotificationDetails =
        await hideSensitiveNotificationDetailsFuture;
    final dailyUsage = (await dailyUsageFuture).valueOrNull;
    if (isClosed) return;
    emit(
      SettingsReady(
        narratorVoice: narratorVoice,
        cameraPermission: cameraPermission,
        notificationPermission: notificationPermission,
        hideSensitiveNotificationDetails: hideSensitiveNotificationDetails,
        dailyUsage: dailyUsage,
        appVersion: _getAppVersion(),
      ),
    );
  }

  Future<void> chooseNarratorVoice(NarratorVoice voice) async {
    final current = state;
    if (current is! SettingsReady) return;
    emit(current.copyWith(narratorVoice: voice));
    await _setNarratorVoice(voice);
  }

  Future<bool> previewVoice(NarratorVoice voice) async {
    final current = state;
    if (current is! SettingsReady) return false;
    emit(current.copyWith(previewingVoice: () => voice));
    final outcome = await _speakFixedLine.playToEnd(
      VoiceLine.voicePreview,
      voice: voice,
    );
    final latest = state;
    final wasInterrupted =
        isClosed || latest is! SettingsReady || latest.previewingVoice != voice;
    if (wasInterrupted) return true;
    emit(latest.copyWith(previewingVoice: () => null));
    return outcome.isOk;
  }

  Future<void> stopVoicePreview() async {
    final current = state;
    if (current is! SettingsReady) return;
    emit(current.copyWith(previewingVoice: () => null));
    await _speakFixedLine.stop();
  }

  @override
  Future<void> close() {
    unawaited(_speakFixedLine.stop());
    return super.close();
  }

  /// Re-reads «إذن الكاميرا» without prompting (F11-T08) — call this on app
  /// resume, since the OS settings app is a round trip out of the process
  /// and only a re-check on return notices what changed there.
  ///
  /// Falls back to [PermissionOutcome.denied] on a failed read, the same
  /// policy [load] already applies — a transient failure here is treated
  /// exactly like a transient failure during the initial load rather than
  /// keeping the last known-good value.
  Future<void> refreshCameraPermission() async {
    final current = state;
    if (current is! SettingsReady) return;
    final cameraPermission =
        (await _getCameraPermission()).valueOrNull ?? PermissionOutcome.denied;
    if (isClosed) return;
    emit(current.copyWith(cameraPermission: cameraPermission));
  }

  /// «فتح إعدادات الكاميرا» (F11-T08).
  ///
  /// No result surfaces here — [refreshCameraPermission] on app resume is
  /// what reflects whatever the user changed there, the same contract
  /// `CameraPermissionCubit.allow()` already uses for this same use case.
  Future<void> openCameraSettings() => _openPermissionSettings().then((_) {});

  /// Re-reads «إذن الإشعارات» without prompting (F11-T09) — same reasoning
  /// and same denied-on-failure fallback as [refreshCameraPermission].
  Future<void> refreshNotificationPermission() async {
    final current = state;
    if (current is! SettingsReady) return;
    final notificationPermission =
        (await _getNotificationPermission()).valueOrNull ??
        PermissionOutcome.denied;
    if (isClosed) return;
    emit(current.copyWith(notificationPermission: notificationPermission));
  }

  /// «فتح إعدادات الإشعارات» (F11-T09) — same contract as
  /// [openCameraSettings].
  Future<void> openNotificationSettings() =>
      _openNotificationSettings().then((_) {});

  /// Toggles «إخفاء التفاصيل الحساسة من شاشة القفل» (F11-T10) — persists the
  /// same setting `FlutterLocalNotificationsReminderScheduler` already reads
  /// on every reminder fire (F09-T14).
  ///
  /// Same emit-first pattern as [chooseNarratorVoice].
  Future<void> setHideSensitiveNotificationDetails(bool hide) async {
    final current = state;
    if (current is! SettingsReady) return;
    emit(current.copyWith(hideSensitiveNotificationDetails: hide));
    await _setHideSensitiveNotificationDetails(hide);
  }

  /// «حذف كل المستندات» (F11-T11) — after the user confirms on the sheet.
  ///
  /// Answers whether it succeeded, for the screen to show a snackbar rather
  /// than leave a permanent delete unexplained (no silent failures, CLAUDE.md
  /// §A3). No-ops before [load], the same guard every setter uses.
  Future<bool> deleteAllDocuments() async {
    if (state is! SettingsReady) return false;
    return (await _deleteAllDocuments()).isOk;
  }

  /// «حذف كل التذكيرات» (F11-T11). Same contract as [deleteAllDocuments].
  Future<bool> deleteAllReminders() async {
    if (state is! SettingsReady) return false;
    return (await _deleteAllReminders()).isOk;
  }

  /// «حذف كل بيانات التطبيق» (F11-T11). Same contract as [deleteAllDocuments].
  ///
  /// On success, every setting this screen owns has just reverted to its
  /// default — [load] re-reads them so the screen reflects that immediately
  /// rather than showing stale values until the next launch.
  Future<bool> deleteAllAppData() async {
    if (state is! SettingsReady) return false;
    final result = await _deleteAllAppData();
    if (result.isOk) await load();
    return result.isOk;
  }
}
