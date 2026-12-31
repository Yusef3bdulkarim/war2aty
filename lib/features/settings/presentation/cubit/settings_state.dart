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
    required this.notificationsAreOff,
    required this.appVersion,
    this.previewingVoice,
  });

  final NarratorVoice narratorVoice;

  final NarratorVoice? previewingVoice;

  final bool notificationsAreOff;

  /// «الإصدار» line (F11-T12), read from the platform bundle at launch.
  final String appVersion;

  SettingsReady copyWith({
    NarratorVoice? narratorVoice,
    NarratorVoice? Function()? previewingVoice,
    bool? notificationsAreOff,
    String? appVersion,
  }) => SettingsReady(
    narratorVoice: narratorVoice ?? this.narratorVoice,
    previewingVoice: previewingVoice == null
        ? this.previewingVoice
        : previewingVoice(),
    notificationsAreOff: notificationsAreOff ?? this.notificationsAreOff,
    appVersion: appVersion ?? this.appVersion,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SettingsReady &&
          other.narratorVoice == narratorVoice &&
          other.previewingVoice == previewingVoice &&
          other.notificationsAreOff == notificationsAreOff &&
          other.appVersion == appVersion;

  @override
  int get hashCode => Object.hash(
    narratorVoice,
    previewingVoice,
    notificationsAreOff,
    appVersion,
  );
}
