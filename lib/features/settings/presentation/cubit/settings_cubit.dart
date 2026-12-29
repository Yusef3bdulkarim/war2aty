import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/env/usecases/get_app_version.dart';
import '../../../../core/permissions/permission_service.dart';
import '../../../../core/permissions/usecases/get_notification_permission.dart';
import '../../../../core/permissions/usecases/open_notification_permission_settings.dart';
import '../../../../core/settings/usecases/delete_all_app_data.dart';
import '../../../../core/voice/usecases/get_narrator_voice.dart';
import '../../../../core/voice/usecases/set_narrator_voice.dart';
import '../../../../core/voice/usecases/speak_fixed_line.dart';
import '../../../../core/voice/voice_line.dart';
import '../../../voice/domain/entities/narrator_voice.dart';
import 'settings_state.dart';

/// Drives the settings screen (F11-T02 onward). Depends on use cases only.
final class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({
    required GetNarratorVoice getNarratorVoice,
    required SetNarratorVoice setNarratorVoice,
    required SpeakFixedLine speakFixedLine,
    required GetNotificationPermission getNotificationPermission,
    required OpenNotificationPermissionSettings openNotificationSettings,
    required DeleteAllAppData deleteAllAppData,
    required GetAppVersion getAppVersion,
  }) : _getNarratorVoice = getNarratorVoice,
       _setNarratorVoice = setNarratorVoice,
       _speakFixedLine = speakFixedLine,
       _getNotificationPermission = getNotificationPermission,
       _openNotificationSettings = openNotificationSettings,
       _deleteAllAppData = deleteAllAppData,
       _getAppVersion = getAppVersion,
       super(const SettingsLoading());

  final GetNarratorVoice _getNarratorVoice;
  final SetNarratorVoice _setNarratorVoice;
  final SpeakFixedLine _speakFixedLine;
  final GetNotificationPermission _getNotificationPermission;
  final OpenNotificationPermissionSettings _openNotificationSettings;
  final DeleteAllAppData _deleteAllAppData;
  final GetAppVersion _getAppVersion;

  /// Reads every persisted setting once, on screen mount.
  ///
  /// Every read below is kicked off together rather than one `await` after
  /// another — they don't depend on each other, so waiting on them
  /// sequentially only added up their latencies for no reason (the settings
  /// screen visibly stalling on open, F11 perceived-hang bug).
  Future<void> load() async {
    final narratorVoiceFuture = _getNarratorVoice();
    final notificationsAreOffFuture = _areNotificationsOff();

    final narratorVoice = await narratorVoiceFuture;
    final notificationsAreOff = await notificationsAreOffFuture;
    if (isClosed) return;
    emit(
      SettingsReady(
        narratorVoice: narratorVoice,
        notificationsAreOff: notificationsAreOff,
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

  Future<void> refreshNotifications() async {
    final notificationsAreOff = await _areNotificationsOff();
    final current = state;
    if (isClosed || current is! SettingsReady) return;
    emit(current.copyWith(notificationsAreOff: notificationsAreOff));
  }

  Future<void> openNotificationSettings() => _openNotificationSettings();

  Future<bool> _areNotificationsOff() async {
    final permission = (await _getNotificationPermission()).valueOrNull;
    return permission != null && permission != PermissionOutcome.granted;
  }

  /// «حذف كل بيانات التطبيق» (F11-T11).
  ///
  /// Answers whether it succeeded, for the screen to say so: a permanent
  /// delete is never left unexplained.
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
