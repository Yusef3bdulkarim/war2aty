import 'dart:io';

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/localization/app_localizations.dart';
import 'package:war2aty/core/localization/app_strings.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/localization/en_strings.dart';

/// Every member of [AppStrings], by name — each parameterised one called with
/// a representative argument. Both languages run through the same map, so
/// the parity and no-provider-name checks cover the whole interface.
///
/// 'covers every AppStrings member' below fails when a member is added to
/// the interface without an entry here (F20-T24: the old hand-kept list had
/// drifted to 104 of 385 members, leaving most copy unchecked).
final Map<String, String Function(AppStrings)> _accessors = {
  'appName': (s) => s.appName,
  'bootstrapErrorTitle': (s) => s.bootstrapErrorTitle,
  'bootstrapErrorMessage': (s) => s.bootstrapErrorMessage,
  'bootstrapStageSession': (s) => s.bootstrapStageSession,
  'bootstrapStageConfig': (s) => s.bootstrapStageConfig,
  'bootstrapStageCleanup': (s) => s.bootstrapStageCleanup,
  'bootstrapStageReminders': (s) => s.bootstrapStageReminders,
  'bootstrapStageUsage': (s) => s.bootstrapStageUsage,
  'actionRetry': (s) => s.actionRetry,
  'actionCancel': (s) => s.actionCancel,
  'actionBack': (s) => s.actionBack,
  'stateLoading': (s) => s.stateLoading,
  'privacyTitle': (s) => s.privacyTitle,
  'privacyPointSentOut': (s) => s.privacyPointSentOut,
  'privacyPointKeptOnPhone': (s) => s.privacyPointKeptOnPhone,
  'homeTitle': (s) => s.homeTitle,
  'homeScanSubtitle': (s) => s.homeScanSubtitle,
  'homeScanTitle': (s) => s.homeScanTitle,
  'homePickImage': (s) => s.homePickImage,
  'cameraPermissionTitle': (s) => s.cameraPermissionTitle,
  'cameraPermissionMessage': (s) => s.cameraPermissionMessage,
  'cameraPermissionBlockedMessage': (s) => s.cameraPermissionBlockedMessage,
  'cameraPermissionAllow': (s) => s.cameraPermissionAllow,
  'cameraPermissionOpenSettings': (s) => s.cameraPermissionOpenSettings,
  'cameraOpening': (s) => s.cameraOpening,
  'cameraFlashOff': (s) => s.cameraFlashOff,
  'cameraFlashAuto': (s) => s.cameraFlashAuto,
  'cameraFlashOn': (s) => s.cameraFlashOn,
  'cameraFocusHint': (s) => s.cameraFocusHint,
  'cameraPickFromPhone': (s) => s.cameraPickFromPhone,
  'cameraShutterLabel': (s) => s.cameraShutterLabel,
  'cameraCaptureErrorTitle': (s) => s.cameraCaptureErrorTitle,
  'cameraCaptureErrorMessage': (s) => s.cameraCaptureErrorMessage,
  'galleryOpening': (s) => s.galleryOpening,
  'galleryErrorTitle': (s) => s.galleryErrorTitle,
  'galleryErrorMessage': (s) => s.galleryErrorMessage,
  'previewRotateLabel': (s) => s.previewRotateLabel,
  'previewCropHandleTop': (s) => s.previewCropHandleTop,
  'previewCropHandleBottom': (s) => s.previewCropHandleBottom,
  'previewCropHandleLeft': (s) => s.previewCropHandleLeft,
  'previewCropHandleRight': (s) => s.previewCropHandleRight,
  'previewProcessing': (s) => s.previewProcessing,
  'previewErrorMessage': (s) => s.previewErrorMessage,
  'cropContinue': (s) => s.cropContinue,
  'cropVoiceHint': (s) => s.cropVoiceHint,
  'timeAm': (s) => s.timeAm,
  'timePm': (s) => s.timePm,
  'monthName': (s) => s.monthName(1),
  'reminderDueToday': (s) => s.reminderDueToday('9:00'),
  'reminderDueTomorrow': (s) => s.reminderDueTomorrow('9:00'),
  'reminderDueOn': (s) => s.reminderDueOn('1/9', '9:00'),
  'documentsEmptyTitle': (s) => s.documentsEmptyTitle,
  'documentsEmptySubtitle': (s) => s.documentsEmptySubtitle,
  'documentsEmptyCta': (s) => s.documentsEmptyCta,
  'documentsListErrorTitle': (s) => s.documentsListErrorTitle,
  'navHome': (s) => s.navHome,
  'navDocuments': (s) => s.navDocuments,
  'navReminders': (s) => s.navReminders,
  'navSettings': (s) => s.navSettings,
  'settingsDisplaySection': (s) => s.settingsDisplaySection,
  'settingsTextSizeLabel': (s) => s.settingsTextSizeLabel,
  'settingsTextSizeNormal': (s) => s.settingsTextSizeNormal,
  'settingsTextSizeLarge': (s) => s.settingsTextSizeLarge,
  'settingsTextSizeVeryLarge': (s) => s.settingsTextSizeVeryLarge,
  'settingsTextSizeNormalDescription': (s) =>
      s.settingsTextSizeNormalDescription,
  'settingsTextSizeLargeDescription': (s) => s.settingsTextSizeLargeDescription,
  'settingsTextSizeVeryLargeDescription': (s) =>
      s.settingsTextSizeVeryLargeDescription,
  'settingsAudioSection': (s) => s.settingsAudioSection,
  'settingsVoiceFemale': (s) => s.settingsVoiceFemale,
  'settingsVoiceMale': (s) => s.settingsVoiceMale,
  'settingsVoiceListen': (s) => s.settingsVoiceListen,
  'settingsVoiceStop': (s) => s.settingsVoiceStop,
  'settingsAudioPreviewFailedFeedback': (s) =>
      s.settingsAudioPreviewFailedFeedback,
  'settingsAudioSpeedLabel': (s) => s.settingsAudioSpeedLabel,
  'settingsSpeedSlower': (s) => s.settingsSpeedSlower,
  'settingsSpeedNormal': (s) => s.settingsSpeedNormal,
  'settingsSpeedFaster': (s) => s.settingsSpeedFaster,
  'settingsSpeedFastest': (s) => s.settingsSpeedFastest,
  'settingsNotificationsOffTitle': (s) => s.settingsNotificationsOffTitle,
  'settingsNotificationsOffMessage': (s) => s.settingsNotificationsOffMessage,
  'settingsDeleteAllAppDataLabel': (s) => s.settingsDeleteAllAppDataLabel,
  'settingsDeleteAllConfirmAction': (s) => s.settingsDeleteAllConfirmAction,
  'settingsDeleteAllAppDataConfirmTitle': (s) =>
      s.settingsDeleteAllAppDataConfirmTitle,
  'settingsDeleteAllAppDataConfirmMessage': (s) =>
      s.settingsDeleteAllAppDataConfirmMessage,
  'settingsDeleteAllAppDataSuccess': (s) => s.settingsDeleteAllAppDataSuccess,
  'settingsDeleteAllAppDataError': (s) => s.settingsDeleteAllAppDataError,
  'settingsAboutSection': (s) => s.settingsAboutSection,
  'settingsPrivacyPolicyLabel': (s) => s.settingsPrivacyPolicyLabel,
  'settingsTermsOfUseLabel': (s) => s.settingsTermsOfUseLabel,
  'settingsSupportLabel': (s) => s.settingsSupportLabel,
  'privacyFullPolicyLabel': (s) => s.privacyFullPolicyLabel,
  'legalPageOpenFailed': (s) => s.legalPageOpenFailed,
  'legalSupportOpenFailed': (s) => s.legalSupportOpenFailed('01064715451'),
  'supportWhatsAppMessage': (s) => s.supportWhatsAppMessage('1.1.0'),
  'updateRequiredTitle': (s) => s.updateRequiredTitle,
  'updateRequiredMessage': (s) => s.updateRequiredMessage,
  'updateRequiredAction': (s) => s.updateRequiredAction,
  'updateRequiredHearAgain': (s) => s.updateRequiredHearAgain,
  'updateStoreOpenFailed': (s) => s.updateStoreOpenFailed,
  'settingsVersionLabel': (s) => s.settingsVersionLabel('1.0.0'),
  'analysisResultBackLabel': (s) => s.analysisResultBackLabel,
  'analysisFailedTitle': (s) => s.analysisFailedTitle,
  'analysisFailedTipsTitle': (s) => s.analysisFailedTipsTitle,
  'analysisFailedTipWait': (s) => s.analysisFailedTipWait,
  'analysisFailedTipConnection': (s) => s.analysisFailedTipConnection,
  'analysisNoInternetTitle': (s) => s.analysisNoInternetTitle,
  'analysisNoInternetTipsTitle': (s) => s.analysisNoInternetTipsTitle,
  'analysisNoInternetTipWifi': (s) => s.analysisNoInternetTipWifi,
  'analysisNoInternetTipAirplane': (s) => s.analysisNoInternetTipAirplane,
  'analysisNoInternetTipSignal': (s) => s.analysisNoInternetTipSignal,
  'analysisStepPhoto': (s) => s.analysisStepPhoto,
  'analysisStepReading': (s) => s.analysisStepReading,
  'analysisStepExplanation': (s) => s.analysisStepExplanation,
  'analysisStepDone': (s) => s.analysisStepDone,
  'analysisStepWaitingForInternet': (s) => s.analysisStepWaitingForInternet,
  'analysisStepNotFinished': (s) => s.analysisStepNotFinished,
  'analysisStepsSemantics': (s) => s.analysisStepsSemantics('x'),
  'analysisLimitReachedTitle': (s) => s.analysisLimitReachedTitle,
  'analysisLimitResetsInLabel': (s) => s.analysisLimitResetsInLabel,
  'analysisLimitResetsIn': (s) => s.analysisLimitResetsIn(5, 12),
  'analysisLimitResetTime': (s) => s.analysisLimitResetTime,
  'analysisLimitRenewed': (s) => s.analysisLimitRenewed,
  'analysisLimitUsedOf': (s) => s.analysisLimitUsedOf(3),
  'analysisLimitTipsTitle': (s) => s.analysisLimitTipsTitle,
  'analysisLimitTipTomorrow': (s) => s.analysisLimitTipTomorrow,
  'analysisBackToHome': (s) => s.analysisBackToHome,
  'reminderFormTitleLabel': (s) => s.reminderFormTitleLabel,
  'reminderFromDocumentInfoHeading': (s) => s.reminderFromDocumentInfoHeading,
  'reminderEventDateLabel': (s) => s.reminderEventDateLabel,
  'reminderEventTimeLabel': (s) => s.reminderEventTimeLabel,
  'reminderEventTimeMissing': (s) => s.reminderEventTimeMissing,
  'reminderAlertsSectionLabel': (s) => s.reminderAlertsSectionLabel,
  'reminderAddAnotherAlert': (s) => s.reminderAddAnotherAlert,
  'reminderRemoveAlertLabel': (s) => s.reminderRemoveAlertLabel,
  'reminderNoteLabel': (s) => s.reminderNoteLabel,
  'reminderNoteHint': (s) => s.reminderNoteHint,
  'reminderSaveAction': (s) => s.reminderSaveAction,
  'reminderAlertOffsetThreeDays': (s) => s.reminderAlertOffsetThreeDays,
  'reminderAlertOffsetOneDay': (s) => s.reminderAlertOffsetOneDay,
  'reminderAlertOffsetTwoHours': (s) => s.reminderAlertOffsetTwoHours,
  'reminderAlertOffsetAtEventTime': (s) => s.reminderAlertOffsetAtEventTime,
  'reminderAlertOffsetCustom': (s) => s.reminderAlertOffsetCustom,
  'reminderAlertPickerTitle': (s) => s.reminderAlertPickerTitle,
  'reminderMissingEventTimeWarning': (s) => s.reminderMissingEventTimeWarning,
  'reminderSuggestedAlertTime': (s) => s.reminderSuggestedAlertTime('9:00'),
  'reminderAddAction': (s) => s.reminderAddAction,
  'reminderSuccessTitle': (s) => s.reminderSuccessTitle,
  'reminderSuccessViewAction': (s) => s.reminderSuccessViewAction,
  'reminderManualTitleHint': (s) => s.reminderManualTitleHint,
  'reminderDateLabel': (s) => s.reminderDateLabel,
  'reminderDatePickHint': (s) => s.reminderDatePickHint,
  'reminderTimeLabel': (s) => s.reminderTimeLabel,
  'reminderTimePickHint': (s) => s.reminderTimePickHint,
  'reminderNotifPermTitle': (s) => s.reminderNotifPermTitle,
  'reminderNotifPermMessage': (s) => s.reminderNotifPermMessage,
  'reminderNotifPermAllow': (s) => s.reminderNotifPermAllow,
  'reminderNotifPermSaveWithout': (s) => s.reminderNotifPermSaveWithout,
  'reminderNotificationDays': (s) => s.reminderNotificationDays(3),
  'reminderNotificationHours': (s) => s.reminderNotificationHours(2),
  'reminderNotificationMinutes': (s) => s.reminderNotificationMinutes(20),
  'reminderNotificationTitleDaysLeft': (s) =>
      s.reminderNotificationTitleDaysLeft('3', 'title'),
  'reminderNotificationTitleTomorrow': (s) =>
      s.reminderNotificationTitleTomorrow('title'),
  'reminderNotificationTitleIn': (s) =>
      s.reminderNotificationTitleIn('span', 'title'),
  'reminderNotificationTitleToday': (s) =>
      s.reminderNotificationTitleToday('title'),
  'reminderNotificationTitleNow': (s) =>
      s.reminderNotificationTitleNow('title'),
  'reminderNotificationHiddenTitleOf': (s) =>
      s.reminderNotificationHiddenTitleOf('title'),
  'reminderListTitle': (s) => s.reminderListTitle,
  'reminderTabUpcoming': (s) => s.reminderTabUpcoming,
  'reminderTabMissed': (s) => s.reminderTabMissed,
  'reminderTabCompleted': (s) => s.reminderTabCompleted,
  'reminderEmptyTitle': (s) => s.reminderEmptyTitle,
  'reminderEmptySubtitle': (s) => s.reminderEmptySubtitle,
  'reminderQuickCreateKicker': (s) => s.reminderQuickCreateKicker,
  'reminderQuickTomorrow': (s) => s.reminderQuickTomorrow,
  'reminderQuickNextWeek': (s) => s.reminderQuickNextWeek,
  'reminderQuickEndOfMonth': (s) => s.reminderQuickEndOfMonth,
  'reminderEmptyScanCta': (s) => s.reminderEmptyScanCta,
  'reminderEmptyScanHint': (s) => s.reminderEmptyScanHint,
  'reminderEmptyMissedTitle': (s) => s.reminderEmptyMissedTitle,
  'reminderEmptyMissedSubtitle': (s) => s.reminderEmptyMissedSubtitle,
  'reminderEmptyCompletedTitle': (s) => s.reminderEmptyCompletedTitle,
  'reminderEmptyCompletedSubtitle': (s) => s.reminderEmptyCompletedSubtitle,
  'reminderEmptyBackToUpcoming': (s) => s.reminderEmptyBackToUpcoming,
  'reminderStatusUpcoming': (s) => s.reminderStatusUpcoming,
  'reminderStatusMissed': (s) => s.reminderStatusMissed,
  'reminderStatusCompleted': (s) => s.reminderStatusCompleted,
  'reminderCompleteAction': (s) => s.reminderCompleteAction,
  'reminderSnoozeAction': (s) => s.reminderSnoozeAction,
  'reminderListErrorTitle': (s) => s.reminderListErrorTitle,
  'reminderDetailsTitle': (s) => s.reminderDetailsTitle,
  'reminderDetailsDateLabel': (s) => s.reminderDetailsDateLabel,
  'reminderDetailsTimeLabel': (s) => s.reminderDetailsTimeLabel,
  'reminderDetailsAlertLabel': (s) => s.reminderDetailsAlertLabel,
  'reminderDetailsDescriptionLabel': (s) => s.reminderDetailsDescriptionLabel,
  'reminderDetailsNotFoundTitle': (s) => s.reminderDetailsNotFoundTitle,
  'reminderDetailsNotFoundMessage': (s) => s.reminderDetailsNotFoundMessage,
  'reminderDetailsErrorTitle': (s) => s.reminderDetailsErrorTitle,
  'reminderDetailsErrorMessage': (s) => s.reminderDetailsErrorMessage,
  'reminderDetailsBackToList': (s) => s.reminderDetailsBackToList,
  'reminderDetailsCompleteAction': (s) => s.reminderDetailsCompleteAction,
  'reminderDetailsSnoozeAction': (s) => s.reminderDetailsSnoozeAction,
  'reminderDetailsDeleteAction': (s) => s.reminderDetailsDeleteAction,
  'reminderSnoozeSheetTitle': (s) => s.reminderSnoozeSheetTitle,
  'reminderSnoozeSheetSubtitle': (s) => s.reminderSnoozeSheetSubtitle,
  'reminderSnoozeOptionOneHour': (s) => s.reminderSnoozeOptionOneHour,
  'reminderSnoozeOptionTomorrow': (s) => s.reminderSnoozeOptionTomorrow,
  'reminderSnoozeOptionCustom': (s) => s.reminderSnoozeOptionCustom,
  'reminderDeleteSheetTitle': (s) => s.reminderDeleteSheetTitle,
  'reminderDeleteSheetMessage': (s) => s.reminderDeleteSheetMessage,
  'reminderDeleteSheetConfirm': (s) => s.reminderDeleteSheetConfirm,
  'reminderDeleteSheetCancel': (s) => s.reminderDeleteSheetCancel,
  'reminderCompletedFeedback': (s) => s.reminderCompletedFeedback,
  'reminderSnoozedFeedback': (s) => s.reminderSnoozedFeedback,
  'reminderDeletedFeedback': (s) => s.reminderDeletedFeedback,
  'reminderActionFailedFeedback': (s) => s.reminderActionFailedFeedback,
  'audioReaderPauseLabel': (s) => s.audioReaderPauseLabel,
  'audioReaderResumeLabel': (s) => s.audioReaderResumeLabel,
  'audioReaderNoArabicVoiceTitle': (s) => s.audioReaderNoArabicVoiceTitle,
  'audioReaderNoArabicVoiceMessage': (s) => s.audioReaderNoArabicVoiceMessage,
  'audioReaderNoArabicVoiceAction': (s) => s.audioReaderNoArabicVoiceAction,
  'audioReaderNoArabicVoiceDismiss': (s) => s.audioReaderNoArabicVoiceDismiss,
  'paperOfflineMessage': (s) => s.paperOfflineMessage,
  'paperServiceFailedMessage': (s) => s.paperServiceFailedMessage,
  'paperLimitReachedMessage': (s) => s.paperLimitReachedMessage,
  'paperLimitReachedMessageWithLimit': (s) =>
      s.paperLimitReachedMessageWithLimit(3),
  'paperServiceUsedUpTitle': (s) => s.paperServiceUsedUpTitle,
  'paperServiceUsedUpMessage': (s) => s.paperServiceUsedUpMessage,
  'paperWaitingSentence': (s) => s.paperWaitingSentence,
  'paperDateToday': (s) => s.paperDateToday,
  'paperDateYesterday': (s) => s.paperDateYesterday,
  'homeHowToTitle': (s) => s.homeHowToTitle,
  'homeHowToSubtitle': (s) => s.homeHowToSubtitle,
  'videoPause': (s) => s.videoPause,
  'videoResume': (s) => s.videoResume,
  'videoClose': (s) => s.videoClose,
  'homeLastPapersLeft': (s) => s.homeLastPapersLeft(2),
  'homePaperDue': (s) => s.homePaperDue(3),
  'paperDaysLeft': (s) => s.paperDaysLeft(3),
  'papersCount': (s) => s.papersCount(3),
  'paperListenAction': (s) => s.paperListenAction,
  'paperStopListeningAction': (s) => s.paperStopListeningAction,
  'paperDetailsAction': (s) => s.paperDetailsAction,
  'paperRowPlayLabel': (s) => s.paperRowPlayLabel,
  'paperRowStopLabel': (s) => s.paperRowStopLabel,
  'paperDeleteLabel': (s) => s.paperDeleteLabel,
  'paperDeleteConfirmTitle': (s) => s.paperDeleteConfirmTitle,
  'paperDeleteConfirmMessage': (s) => s.paperDeleteConfirmMessage,
  'paperDeletedMessage': (s) => s.paperDeletedMessage,
  'paperDeleteFailedMessage': (s) => s.paperDeleteFailedMessage,
  'weekdayName': (s) => s.weekdayName(4),
  'paperAppointmentTime': (s) => s.paperAppointmentTime(10, 0),
  'paperScreenNotFoundTitle': (s) => s.paperScreenNotFoundTitle,
  'paperScreenNotFoundMessage': (s) => s.paperScreenNotFoundMessage,
  'paperScreenErrorTitle': (s) => s.paperScreenErrorTitle,
  'paperScreenErrorMessage': (s) => s.paperScreenErrorMessage,
  'paperExplainCardTitle': (s) => s.paperExplainCardTitle,
  'paperTodoCardTitle': (s) => s.paperTodoCardTitle,
  'paperCautionCardTitle': (s) => s.paperCautionCardTitle,
  'paperCardSpeakingLabel': (s) => s.paperCardSpeakingLabel,
  'paperDateCardTitle': (s) => s.paperDateCardTitle,
  'paperDateCardBellLabel': (s) => s.paperDateCardBellLabel,
  'paperContactCardTitle': (s) => s.paperContactCardTitle,
  'paperContactCardCallLabel': (s) =>
      s.paperContactCardCallLabel('مدرسة النور'),
  'paperContactCardCallFailedMessage': (s) =>
      s.paperContactCardCallFailedMessage,
  'paperPlaceCardTitle': (s) => s.paperPlaceCardTitle,
  'paperPlaceCardEnlargeLabel': (s) => s.paperPlaceCardEnlargeLabel,
  'paperPlayerPreparingLabel': (s) => s.paperPlayerPreparingLabel,
  'paperPlayerReplayLabel': (s) => s.paperPlayerReplayLabel,
  'paperPlayerWaveformLabel': (s) => s.paperPlayerWaveformLabel,
  'paperPlayerSpeedLabel': (s) => s.paperPlayerSpeedLabel,
};

const _heardOnlyThroughScreenReaders = {
  'bootstrapStageSession',
  'bootstrapStageConfig',
  'bootstrapStageCleanup',
  'bootstrapStageUsage',
  'videoPause',
  'videoResume',
  'paperRowStopLabel',
  'paperDateCardBellLabel',
  'paperPlayerPreparingLabel',
};

void main() {
  const ar = ArStrings();
  const en = EnStrings();

  test('no Arabic shown on a screen carries tashkeel', () {
    final tashkeel = RegExp('[\u064B-\u0652\u0670]');
    final marked = [
      for (final MapEntry(key: name, value: get) in _accessors.entries)
        if (!_heardOnlyThroughScreenReaders.contains(name) &&
            tashkeel.hasMatch(get(ar)))
          name,
    ];

    expect(marked, isEmpty);
  });

  group('AppStrings parity', () {
    test('every Arabic key is non-empty', () {
      for (final get in _accessors.values) {
        expect(get(ar).trim(), isNotEmpty);
      }
    });

    test('every English key is non-empty', () {
      for (final get in _accessors.values) {
        expect(get(en).trim(), isNotEmpty);
      }
    });

    test('Arabic and English differ (translations, not copies)', () {
      expect(ar.appName, isNot(en.appName));
      expect(ar.actionCancel, isNot(en.actionCancel));
    });

    test('the app name carries the brand in both languages (F27-T14)', () {
      // Q16, ruled 2026-10-06: the name stays as it is, digit included —
      // «ورقتي» in Arabic, War2aty in Latin. `appName` is the OS
      // task-switcher title and the splash mark's screen-reader label, so it
      // is where a user meets the name; a rename that missed one of these
      // would leave the product calling itself two things.
      expect(ar.appName, contains('ورقتي'));
      expect(en.appName, contains('War2aty'));

      // The spelling is the decision. These are the transliterations it was
      // chosen over, and the design file's own name is one of them — so it
      // must not leak into user-facing copy.
      for (final wrong in const ['Waraqti', 'Waraqty', 'Warqty']) {
        expect(en.appName, isNot(contains(wrong)));
      }
    });

    test('covers every AppStrings member', () {
      // Read from the interface's source, so a new string cannot slip past
      // the checks in this file by being left out of [_accessors].
      final source = File(
        'lib/core/localization/app_strings.dart',
      ).readAsStringSync();
      final declared = RegExp(
        r'^  String (?:get )?(\w+)[;(]',
        multiLine: true,
      ).allMatches(source).map((m) => m.group(1)!).toSet();

      expect(declared, isNotEmpty);
      expect(_accessors.keys.toSet(), declared);
    });
  });

  // ── the reminders empty state quotes real controls (F29-T03) ───────────
  //
  // Both of these sentences tell the user to press a specific button. The
  // first draft of the second one quoted «خلّصته», a label that exists
  // nowhere in the app — the card's action reads «تم التنفيذ». Copy that
  // names a control the user cannot find is worse than copy that names none,
  // and these users are the least able to absorb the mismatch, so the
  // quotation is pinned to the label itself rather than to a literal.
  group('the number of papers agrees with its noun', () {
    const wordsByCount = {
      1: 'مستند واحد',
      2: 'مستندين',
      3: '3 مستندات',
      10: '10 مستندات',
      11: '11 مستند',
      100: '100 مستند',
      103: '103 مستندات',
    };
    for (final MapEntry(key: count, value: words) in wordsByCount.entries) {
      test('$count is «$words»', () => expect(ar.papersCount(count), words));
    }

    test('English has a singular', () {
      expect(en.papersCount(1), '1 document');
      expect(en.papersCount(2), '2 documents');
    });
  });

  group('the reminders empty state points at controls that exist', () {
    test('the hint quotes the header button by its real label', () {
      expect(ar.reminderEmptyScanHint, contains(ar.reminderAddAction));
      expect(en.reminderEmptyScanHint, contains(en.reminderAddAction));
    });

    test('the completed bucket quotes the card action by its real label', () {
      expect(
        ar.reminderEmptyCompletedSubtitle,
        contains(ar.reminderCompleteAction),
      );
      expect(
        en.reminderEmptyCompletedSubtitle,
        contains(en.reminderCompleteAction),
      );
    });
  });

  // ── the privacy contract (F18-T02) ──────────────────────────────────────
  group('privacy copy tells the truth about the paper', () {
    test('no copy claims the photo or the text goes unseen', () {
      const falseClaims = [
        'محدش بيشوف',
        'محدش بيقرا',
        'nobody sees',
        'nobody reads',
        'no person ever sees',
      ];
      for (final MapEntry(key: name, value: get) in _accessors.entries) {
        for (final claim in falseClaims) {
          expect(get(ar), isNot(contains(claim)), reason: name);
          expect(get(en).toLowerCase(), isNot(contains(claim)), reason: name);
        }
      }
    });

    test('it says the photo and the text go out and may be kept and read', () {
      expect(ar.privacyPointSentOut, contains('بنبعت صورتها ونصها'));
      expect(ar.privacyPointSentOut, contains('ممكن تحتفظ بيهم فترة'));
      expect(ar.privacyPointSentOut, contains('يراجعهم موظفين'));

      expect(
        en.privacyPointSentOut,
        contains('we send its photo and its text'),
      );
      expect(en.privacyPointSentOut, contains('may keep them for a while'));
      expect(en.privacyPointSentOut, contains('staff may review them'));
    });

    test('it says we keep neither, and what stays on the phone', () {
      expect(ar.privacyPointSentOut, contains('إحنا مابنحفظهمش عندنا'));
      expect(en.privacyPointSentOut, contains("We don't keep them"));
      expect(ar.privacyPointKeptOnPhone, contains('على موبايلك'));
      expect(en.privacyPointKeptOnPhone, contains('on your phone'));
    });

    test('no copy still says a paper is read without internet', () {
      for (final MapEntry(key: name, value: get) in _accessors.entries) {
        expect(get(ar), isNot(contains('بتتقري على موبايلك')), reason: name);
      }
    });

    test('no user-facing privacy copy names a provider', () {
      // §7, unchanged since F13-T18 and binding on every string here.
      const providers = [
        'Azure',
        'Google',
        'Gemini',
        'Mistral',
        'Groq',
        'Cloudflare',
        'OpenAI',
      ];

      for (final get in _accessors.values) {
        for (final name in providers) {
          expect(
            get(ar).toLowerCase(),
            isNot(contains(name.toLowerCase())),
            reason: '$name must never appear in Arabic user-facing copy',
          );
          expect(
            get(en).toLowerCase(),
            isNot(contains(name.toLowerCase())),
            reason: '$name must never appear in English user-facing copy',
          );
        }
      }
    });
  });

  group('AppStringsDelegate', () {
    const delegate = AppStringsDelegate();

    test('loads synchronously, so the first frame paints the app', () {
      // `Localizations` renders an empty Container — the bare window background,
      // no app UI — until every delegate's future completes. A plain `async`
      // body always returns a real Future, which costs a guaranteed blank frame
      // at launch. This is the regression guard: the type is the contract.
      for (final locale in AppLocalizations.supportedLocales) {
        expect(
          delegate.load(locale),
          isA<SynchronousFuture<AppStrings>>(),
          reason: 'load() must not become an async function',
        );
      }
    });

    test('resolves the right implementation per locale', () async {
      expect(await delegate.load(AppLocalizations.arabic), isA<ArStrings>());
      expect(await delegate.load(AppLocalizations.english), isA<EnStrings>());
    });

    test('supports exactly the declared locales', () {
      expect(delegate.isSupported(AppLocalizations.arabic), isTrue);
      expect(delegate.isSupported(AppLocalizations.english), isTrue);
      expect(delegate.isSupported(const Locale('fr')), isFalse);
    });
  });
}
