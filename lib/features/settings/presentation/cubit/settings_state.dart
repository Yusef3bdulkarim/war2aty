import '../../../../core/permissions/permission_service.dart';
import '../../../../core/usage/daily_usage.dart';
import '../../../voice/domain/entities/narrator_voice.dart';

/// States of the settings screen (F11-T02 onward).
sealed class SettingsState {
  const SettingsState();
}

/// The persisted settings have not been read yet.
final class SettingsLoading extends SettingsState {
  const SettingsLoading();
}

/// Every setting this screen currently exposes, read and ready to draw.
///
/// One flat state for the whole screen rather than one per section: every
/// field here is a single persisted value with no loading/error shape of its
/// own (the same reasoning `HomeState` composing usage/documents/reminders
/// does not apply — those are streams that can independently fail; these are
/// plain settings reads that either succeed or keep the section's own
/// previous value).
final class SettingsReady extends SettingsState {
  const SettingsReady({
    required this.narratorVoice,
    required this.cameraPermission,
    required this.notificationPermission,
    required this.hideSensitiveNotificationDetails,
    required this.dailyUsage,
    required this.appVersion,
    this.previewingVoice,
  });

  final NarratorVoice narratorVoice;

  final NarratorVoice? previewingVoice;

  /// «إذن الكاميرا» (F11-T08).
  final PermissionOutcome cameraPermission;

  /// «إذن الإشعارات» (F11-T09).
  final PermissionOutcome notificationPermission;

  /// «إخفاء التفاصيل الحساسة من شاشة القفل» (F11-T10).
  final bool hideSensitiveNotificationDetails;

  /// Today's cached analysis quota, for the «حدود الاستخدام» row (F11-T12).
  /// `null` when nothing has been cached yet — a real state, not an error.
  final DailyUsage? dailyUsage;

  /// «الإصدار» line (F11-T12), read from the platform bundle at launch.
  final String appVersion;

  SettingsReady copyWith({
    NarratorVoice? narratorVoice,
    NarratorVoice? Function()? previewingVoice,
    PermissionOutcome? cameraPermission,
    PermissionOutcome? notificationPermission,
    bool? hideSensitiveNotificationDetails,
    DailyUsage? dailyUsage,
    bool clearDailyUsage = false,
    String? appVersion,
  }) => SettingsReady(
    narratorVoice: narratorVoice ?? this.narratorVoice,
    previewingVoice: previewingVoice == null
        ? this.previewingVoice
        : previewingVoice(),
    cameraPermission: cameraPermission ?? this.cameraPermission,
    notificationPermission:
        notificationPermission ?? this.notificationPermission,
    hideSensitiveNotificationDetails:
        hideSensitiveNotificationDetails ??
        this.hideSensitiveNotificationDetails,
    dailyUsage: clearDailyUsage ? null : dailyUsage ?? this.dailyUsage,
    appVersion: appVersion ?? this.appVersion,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SettingsReady &&
          other.narratorVoice == narratorVoice &&
          other.previewingVoice == previewingVoice &&
          other.cameraPermission == cameraPermission &&
          other.notificationPermission == notificationPermission &&
          other.hideSensitiveNotificationDetails ==
              hideSensitiveNotificationDetails &&
          other.dailyUsage == dailyUsage &&
          other.appVersion == appVersion;

  @override
  int get hashCode => Object.hash(
    narratorVoice,
    previewingVoice,
    cameraPermission,
    notificationPermission,
    hideSensitiveNotificationDetails,
    dailyUsage,
    appVersion,
  );
}
