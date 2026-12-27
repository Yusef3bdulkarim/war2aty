import 'app_strings.dart';

const List<String> _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> _weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// English strings. Drafted by the agent for review (CLAUDE.md locked decision).
final class EnStrings implements AppStrings {
  const EnStrings();

  @override
  // The brand is «ورقتي» / War2aty, with the digit kept — owner's ruling on
  // Q16, 2026-10-06 (F27-T14). The English string carries the name as well as
  // the translated question: it is the OS task-switcher title and the splash
  // mark's screen-reader label, so for an English user it was the one place
  // the product's actual name could be heard, and it was missing.
  String get appName => 'War2aty — What Does My Paper Say?';

  @override
  String get bootstrapErrorTitle => 'We couldn\'t start';

  @override
  String get bootstrapErrorMessage =>
      'Something went wrong while getting things ready. Please try again.';

  @override
  String get bootstrapStageSession => 'Getting things ready';

  @override
  String get bootstrapStageConfig => 'Loading settings';

  @override
  String get bootstrapStageCleanup => 'Clearing temporary files';

  @override
  String get bootstrapStageReminders => 'Checking reminders';

  @override
  String get bootstrapStageUsage => 'Updating today\'s balance';

  @override
  String get actionRetry => 'Try again';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionBack => 'Back';

  @override
  String get stateLoading => 'One moment…';

  @override
  String get onboardingTitle => 'Understand your paper in simple steps';

  @override
  String get onboardingSubtitle =>
      'Photograph the everyday printed papers you get — an appointment, a '
      'bill, a government or school letter — and we will help you understand '
      'what matters in them.';

  @override
  String get onboardingKindAppointment => 'Appointment or booking';

  @override
  String get onboardingKindInvoice => 'Bill';

  @override
  String get onboardingKindGovernment => 'Government paper';

  @override
  String get onboardingKindEducation => 'School paper';

  @override
  String get onboardingStart => 'Get started';

  @override
  String get privacyTitle => 'Your privacy matters';

  @override
  String get privacyPointExtractText =>
      "When you're online, we send the photo of your paper to an outside "
      "service that reads the text from it. We don't keep the photo, but "
      'that service may keep it for a while, and its staff may review it to '
      'improve their service. Without internet, the photo is read only on '
      'your phone.';

  @override
  String get privacyPointTextOnly =>
      'We send your paper\'s text encrypted to outside services so we can '
      'understand it, and we do not keep the text. '
      'Staff at those services may review it to improve their service.';

  @override
  String get privacyPointImageOptIn =>
      'The photo is saved on your phone only if you agree to it.';

  @override
  String get privacyPointDeleteAnytime =>
      'You can delete your data at any time.';

  @override
  String get homeTitle => 'War2aty';

  @override
  String get homeScanTitle => 'Photograph your paper';

  @override
  String get homeScanSubtitle => "I'll read it to you and explain it out loud";

  @override
  String get homePickImage => 'Choose a photo from your phone';
  @override
  String get homeHowToTitle => 'See how';
  @override
  String get homeHowToSubtitle => 'A short video that shows you what to do';
  @override
  String homeLastPapersLeft(int papers) =>
      papers == 1 ? '1 paper left today' : '$papers papers left today';
  @override
  String homePaperDue(int days) =>
      days < 2 ? paperDaysLeft(days) : 'In ${paperDaysLeft(days)}';

  @override
  String get cameraPermissionTitle => 'Allow camera access';

  @override
  String get cameraPermissionMessage =>
      'We need the camera so you can photograph the paper and understand what '
      'it says.';

  @override
  String get cameraPermissionBlockedMessage =>
      'The camera is turned off in your phone settings. Open settings and '
      'allow the camera to photograph your paper.';

  @override
  String get cameraPermissionAllow => 'Allow camera';

  @override
  String get cameraPermissionOpenSettings => 'Open settings';

  @override
  String get cameraOpening => 'Opening the camera…';

  @override
  String get cameraFlashOff => 'Flash: off';

  @override
  String get cameraFlashAuto => 'Flash: auto';

  @override
  String get cameraFlashOn => 'Flash: on';

  @override
  String get cameraFocusHint => 'Tap the paper to bring it into focus';

  @override
  String get cameraPickFromPhone => 'Choose a photo from your phone';

  @override
  String get cameraShutterLabel => 'Take photo';

  @override
  String get cameraCaptureErrorTitle => 'We could not open the camera';

  @override
  String get cameraCaptureErrorMessage =>
      'Something went wrong with the camera. Try again, or go back and choose '
      'a photo from your phone.';

  @override
  String get galleryOpening => 'Opening your photos…';

  @override
  String get galleryErrorTitle => 'We could not open your photos';

  @override
  String get galleryErrorMessage =>
      'Something went wrong opening your photos. Try again.';

  @override
  String get previewRotateLabel => 'Rotate the photo';

  @override
  String get cropContinue => 'Confirm';

  @override
  String get cropVoiceHint => 'Tap to confirm';

  @override
  String get cropHelpLabel => 'Help';

  @override
  String get previewCropHandleTop => 'Crop handle, top';

  @override
  String get previewCropHandleBottom => 'Crop handle, bottom';

  @override
  String get previewCropHandleLeft => 'Crop handle, left';

  @override
  String get previewCropHandleRight => 'Crop handle, right';

  @override
  String get previewProcessing => 'Preparing the photo…';

  @override
  String get previewErrorMessage =>
      'We could not prepare the photo. Try again.';

  @override
  String get timeAm => 'AM';

  @override
  String get timePm => 'PM';

  @override
  String monthName(int month) => _monthNames[month - 1];

  @override
  String reminderDueToday(String time) => 'Today at $time';

  @override
  String reminderDueTomorrow(String time) => 'Tomorrow at $time';

  @override
  String reminderDueOn(String date, String time) => 'On $date at $time';

  @override
  String get documentCategoryAppointment => 'Appointment';

  @override
  String get documentCategoryInvoice => 'Bill';

  @override
  String get documentCategoryGovernment => 'Government';

  @override
  String get documentCategoryEducation => 'School';

  @override
  String get documentCategoryOther => 'Other';

  @override
  @override
  String get documentsEmptyTitle => 'No papers saved yet';

  @override
  String get documentsEmptySubtitle =>
      'Photograph a paper and you will find it here.';

  @override
  String get documentsEmptyCta => 'Photograph a paper';

  @override
  String get documentsListErrorTitle =>
      "Couldn't load your documents right now.";

  @override
  String get navHome => 'Home';

  @override
  String get navDocuments => 'My documents';

  @override
  String get navReminders => 'Reminders';

  @override
  String get navSettings => 'Settings';

  @override
  String get settingsGeneralSection => 'General';

  @override
  String get settingsLanguageLabel => 'App language';

  @override
  String get languageArabic => 'Arabic';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsPrivacySection => 'Privacy';

  // Display / Accessibility (F11-T05)
  @override
  String get settingsDisplaySection => 'Display';

  @override
  String get settingsTextSizeLabel => 'Text size';

  @override
  String get settingsTextSizeNormal => 'Normal';

  @override
  String get settingsTextSizeLarge => 'Large';

  @override
  String get settingsTextSizeVeryLarge => 'Very large';

  @override
  String get settingsTextSizeNormalDescription => "The app's default text size";

  @override
  String get settingsTextSizeLargeDescription =>
      'A bit bigger — easier to read';

  @override
  String get settingsTextSizeVeryLargeDescription =>
      'The largest size — for when you need the clearest text';

  // Accessibility (F11-T06)
  @override
  String get settingsAccessibilitySection => 'Accessibility';

  @override
  String get settingsHighContrastLabel => 'High contrast';

  // Audio & reading defaults (F11-T07)
  @override
  String get settingsAudioSection => 'Audio & reading';

  @override
  String get settingsVoiceFemale => 'Female voice';

  @override
  String get settingsVoiceMale => 'Male voice';

  @override
  String get settingsVoiceListen => 'Listen';

  @override
  String get settingsVoiceStop => 'Stop';

  @override
  String get settingsAudioPreviewFailedFeedback =>
      'Could not play the voice sample right now.';

  @override
  String get settingsAudioSpeedLabel => 'Reading speed';

  @override
  String get settingsSpeedSlower => 'Slow';

  @override
  String get settingsSpeedNormal => 'Normal';

  @override
  String get settingsSpeedFaster => 'Faster';

  @override
  String get settingsSpeedFastest => 'Fast';

  // Permissions (F11-T08)
  @override
  String get settingsPermissionsSection => 'Permissions & notifications';
  @override
  String get settingsCameraPermissionLabel => 'Camera permission';
  @override
  String get settingsPermissionGranted => 'Allowed';
  @override
  String get settingsPermissionDenied => 'Not allowed';
  @override
  String get settingsPermissionBlocked => 'Blocked';
  @override
  String get settingsOpenCameraSettingsLabel => 'Open camera settings';

  // Permissions (F11-T09)
  @override
  String get settingsNotificationPermissionLabel => 'Notification permission';
  @override
  String get settingsOpenNotificationSettingsLabel =>
      'Open notification settings';

  // Notification privacy (F11-T10)
  @override
  String get settingsNotificationPrivacyLabel =>
      'Hide sensitive details on the lock screen';
  @override
  String get settingsNotificationPrivacyDescription =>
      "Only the reminder's name will show, not your note.";

  @override
  String get settingsDeleteAllDocumentsLabel => 'Delete all documents';
  @override
  String get settingsDeleteAllAppDataLabel => 'Delete all app data';
  @override
  String get settingsDeleteAllRemindersLabel => 'Delete all reminders';

  @override
  String get settingsDeleteAllConfirmAction => 'Delete all';

  @override
  String get settingsDeleteAllDocumentsConfirmTitle => 'Delete all documents?';
  @override
  String get settingsDeleteAllDocumentsConfirmMessage =>
      'This will permanently delete every saved document and its picture — '
      "you won't be able to get them back.";
  @override
  String get settingsDeleteAllDocumentsSuccess => 'All documents deleted.';
  @override
  String get settingsDeleteAllDocumentsError =>
      "Couldn't delete the documents. Try again.";

  @override
  String get settingsDeleteAllAppDataConfirmTitle => 'Delete all app data?';
  @override
  String get settingsDeleteAllAppDataConfirmMessage =>
      'This will permanently delete every document and reminder, and reset '
      'every app setting to its default.';
  @override
  String get settingsDeleteAllAppDataSuccess => 'All app data deleted.';
  @override
  String get settingsDeleteAllAppDataError =>
      "Couldn't delete the app data. Try again.";

  @override
  String get settingsDeleteAllRemindersConfirmTitle => 'Delete all reminders?';
  @override
  String get settingsDeleteAllRemindersConfirmMessage =>
      'This will permanently delete upcoming, missed, and completed '
      'reminders.';
  @override
  String get settingsDeleteAllRemindersSuccess => 'All reminders deleted.';
  @override
  String get settingsDeleteAllRemindersError =>
      "Couldn't delete the reminders. Try again.";

  @override
  String get settingsAboutSection => 'About';

  @override
  String get settingsPrivacyPolicyLabel => 'Privacy policy';

  @override
  String get settingsTermsOfUseLabel => 'Terms of use';

  @override
  String get settingsSupportLabel => 'Support and contact';

  @override
  String get privacyFullPolicyLabel => 'Read the full privacy policy';

  @override
  String get legalPageOpenFailed =>
      "We couldn't open the page. Check that you have a browser and try again.";

  @override
  String legalSupportOpenFailed(String address) =>
      "We couldn't open your mail app. Write to us at $address";

  @override
  String get settingsSupportedDocumentTypesLabel => 'Supported paper types';

  @override
  String get settingsUsageLimitLabel => 'Usage limit';

  @override
  String settingsUsageLimitValue(int used, int limit) => '$used / $limit';

  @override
  String get settingsUsageLimitUnavailable => 'Not available right now';

  @override
  String settingsVersionLabel(String version) => 'Version $version';

  // Analysis result
  @override
  String get analysisResultBackLabel => 'Back';
  @override
  String get analysisFailedTitle => 'Something went wrong while explaining';
  @override
  String get analysisFailedTipsTitle => 'If it keeps happening';
  @override
  String get analysisFailedTipWait => 'Wait a minute and try again';
  @override
  String get analysisFailedTipConnection =>
      'Make sure your internet is working well';
  @override
  String get analysisNoInternetTitle => 'You are offline right now';
  @override
  String get analysisNoInternetTipsTitle => 'Try these';
  @override
  String get analysisNoInternetTipWifi => 'Turn on Wi-Fi or mobile data';
  @override
  String get analysisNoInternetTipAirplane => 'Make sure airplane mode is off';
  @override
  String get analysisNoInternetTipSignal =>
      'If the signal is weak, move closer to the router or try another spot';
  @override
  String get analysisStepPhoto => 'Photo';
  @override
  String get analysisStepReading => 'Reading';
  @override
  String get analysisStepExplanation => 'Explanation';
  @override
  String get analysisStepDone => 'Done';
  @override
  String get analysisStepWaitingForInternet => 'Waiting for internet';
  @override
  String get analysisStepNotFinished => 'Not finished';
  @override
  String analysisStepsSemantics(String explanation) =>
      'Photo done, reading done, explanation: $explanation';
  @override
  String get analysisLimitReachedTitle => "You have used today's analyses";
  @override
  String get analysisLimitResetsInLabel => 'Your analyses renew in';
  @override
  String analysisLimitResetsIn(int hours, int minutes) => [
    if (hours > 0) hours == 1 ? '1 hour' : '$hours hours',
    if (minutes > 0) minutes == 1 ? '1 minute' : '$minutes minutes',
  ].join(' and ');
  @override
  String get analysisLimitResetTime => 'At midnight, Egypt time';
  @override
  String get analysisLimitRenewed => 'Your analyses have renewed';
  @override
  String analysisLimitUsedOf(int limit) => 'Used $limit of $limit today';
  @override
  String get analysisLimitTipsTitle => 'What you can do now';
  @override
  String get analysisLimitTipTomorrow =>
      'Keep the paper and photograph it again tomorrow, once your analyses '
      'renew';
  @override
  String get analysisBackToHome => 'Back to home';
  @override
  String get paperOfflineMessage =>
      'We need the internet to explain this paper.';
  @override
  String get paperServiceFailedMessage =>
      'We could not finish explaining this paper right now.';
  @override
  String get paperLimitReachedMessage =>
      "You have used all of today's analyses.";
  @override
  String paperLimitReachedMessageWithLimit(int limit) => limit == 1
      ? 'You get 1 smart analysis a day, and you have used it.'
      : 'You get $limit smart analyses a day, and you have used them all.';
  @override
  String get paperWaitingSentence => "Hold on, I'm reading your paper.";
  @override
  String get paperDateToday => 'Today';
  @override
  String get paperDateYesterday => 'Yesterday';
  @override
  String paperDaysLeft(int days) => switch (days) {
    0 => 'Today',
    1 => 'Tomorrow',
    _ => '$days days',
  };
  @override
  String papersCount(int count) =>
      count == 1 ? '1 document' : '$count documents';
  @override
  String get paperListenAction => 'Listen';
  @override
  String get paperStopListeningAction => 'Stop';
  @override
  String get paperDetailsAction => 'Details';
  @override
  String get paperRowPlayLabel => 'Play the explanation';
  @override
  String get paperRowStopLabel => 'Stop the explanation';
  @override
  String get paperDeleteLabel => 'Delete this paper';
  @override
  String get paperDeleteConfirmTitle => 'Delete this paper?';
  @override
  String get paperDeleteConfirmMessage =>
      'The paper and its photo will be removed from your phone for good.';
  @override
  String get paperDeletedMessage => 'The paper was removed.';
  @override
  String get paperDeleteFailedMessage =>
      "Couldn't delete the paper. Try again.";
  @override
  String weekdayName(int weekday) => _weekdayNames[weekday - 1];
  @override
  String paperAppointmentTime(int hour, int minute) {
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final period = hour < 12 ? timeAm : timePm;
    return minute == 0
        ? '$displayHour $period'
        : '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  @override
  String get paperHelpLabel => 'See how to use this screen';
  @override
  String get paperScreenNotFoundTitle => "This paper isn't there";
  @override
  String get paperScreenNotFoundMessage => 'It may have been deleted.';
  @override
  String get paperScreenErrorTitle => "Couldn't open the paper";
  @override
  String get paperScreenErrorMessage =>
      'Something went wrong loading it. Try again.';

  @override
  String get paperExplainCardTitle => 'What the paper says';
  @override
  String get paperTodoCardTitle => 'What to do';
  @override
  String get paperCautionCardTitle => 'Keep in mind';
  @override
  String get paperCardSpeakingLabel => 'Being read now';
  @override
  String get paperDateCardTitle => 'Date';
  @override
  String get paperDateCardBellLabel => 'Remind me about this';
  @override
  String get paperContactCardTitle => 'Who to call';
  @override
  String paperContactCardCallLabel(String name) => 'Call $name';
  @override
  String get paperContactCardCallFailedMessage =>
      "Couldn't open the phone dialer.";
  @override
  String get paperPlaceCardTitle => 'Where to go';
  @override
  String get paperPlaceCardEnlargeLabel => 'Enlarge the address for the driver';
  @override
  String get paperPlayerPreparingLabel => 'Getting the reading ready';
  @override
  String get paperPlayerReplayLabel => 'Listen again';
  @override
  String get paperPlayerWaveformLabel => 'Audio position';
  @override
  String get paperPlayerSpeedLabel => 'Audio speed';

  // Reminder form (F09-T02)
  @override
  String get reminderFormTitleLabel => 'Reminder title';
  @override
  String get reminderFromDocumentInfoHeading => 'From the document';
  @override
  String get reminderEventDateLabel => 'Event date';
  @override
  String get reminderEventTimeLabel => 'Event time';
  @override
  String get reminderEventTimeMissing => 'Not on the document';
  @override
  String get reminderAlertsSectionLabel => 'Alert times';
  @override
  String get reminderAddAnotherAlert => 'Add another alert';
  @override
  String get reminderRemoveAlertLabel => 'Remove this alert';
  @override
  String get reminderNoteLabel => 'Note';
  @override
  String get reminderNoteHint => 'Add anything you need to remember.';
  @override
  String get reminderSaveAction => 'Save reminder';
  @override
  String get reminderAlertOffsetThreeDays => '3 days before';
  @override
  String get reminderAlertOffsetOneDay => '1 day before';
  @override
  String get reminderAlertOffsetTwoHours => '2 hours before';
  @override
  String get reminderAlertOffsetAtEventTime => 'At the event time';
  @override
  String get reminderAlertOffsetCustom => 'Custom time';
  @override
  String get reminderAlertPickerTitle => 'Choose an alert time';
  @override
  String get reminderMissingEventTimeWarning =>
      'The document did not give a time. Choose the right time for the alert.';
  @override
  String reminderSuggestedAlertTime(String time) =>
      'Suggested: remind me at $time';
  @override
  String get reminderAddAction => 'Add reminder';
  @override
  String get reminderSuccessTitle => 'Reminder created.';
  @override
  String get reminderSuccessViewAction => 'View reminder';
  @override
  String get reminderManualTitleHint => 'e.g. Pay the electricity bill';
  @override
  String get reminderDateLabel => 'Date';
  @override
  String get reminderDatePickHint => 'Choose a date';
  @override
  String get reminderTimeLabel => 'Time';
  @override
  String get reminderTimePickHint => 'Choose a time';
  @override
  String get reminderNotifPermTitle => 'Allow notifications';
  @override
  String get reminderNotifPermMessage =>
      'So we can remind you at the time you chose.';
  @override
  String get reminderNotifPermAllow => 'Allow notifications';
  @override
  String get reminderNotifPermSaveWithout => 'Save without a notification';
  @override
  String reminderNotificationDays(int days) =>
      days == 1 ? '1 day' : '$days days';
  @override
  String reminderNotificationHours(int hours) =>
      hours == 1 ? 'an hour' : '$hours hours';
  @override
  String reminderNotificationMinutes(int minutes) =>
      minutes == 1 ? 'a minute' : '$minutes minutes';
  @override
  String reminderNotificationTitleDaysLeft(String days, String title) =>
      'In $days: $title';
  @override
  String reminderNotificationTitleTomorrow(String title) =>
      'Due tomorrow: $title';
  @override
  String reminderNotificationTitleIn(String span, String title) =>
      'In $span: $title';
  @override
  String reminderNotificationTitleToday(String title) => 'Today: $title';
  @override
  String reminderNotificationTitleNow(String title) => 'Now: $title';
  @override
  String reminderNotificationHiddenTitleOf(String title) =>
      'You have a reminder for $title';
  @override
  String get reminderListTitle => 'Reminders';
  @override
  String get reminderTabUpcoming => 'Upcoming';
  @override
  String get reminderTabMissed => 'Missed';
  @override
  String get reminderTabCompleted => 'Completed';
  @override
  String get reminderEmptyTitle => 'No reminders yet';
  @override
  String get reminderEmptySubtitle =>
      'Pick a ready date and start right away — you can change it afterwards.';
  @override
  String get reminderQuickCreateKicker => 'Quick reminder';
  @override
  String get reminderQuickTomorrow => 'Tomorrow';
  @override
  String get reminderQuickNextWeek => 'In a week';
  @override
  String get reminderQuickEndOfMonth => 'End of the month';
  @override
  String get reminderEmptyScanCta => 'Photograph a paper';
  @override
  String get reminderEmptyScanHint =>
      'Or tap "Add reminder" above and set everything yourself.';
  @override
  String get reminderEmptyMissedTitle => 'Nothing has slipped past you';
  @override
  String get reminderEmptyMissedSubtitle =>
      'Every reminder is still on time. If one is missed, it shows up here.';
  @override
  String get reminderEmptyCompletedTitle =>
      "You haven't finished a reminder yet";
  @override
  String get reminderEmptyCompletedSubtitle =>
      'As soon as you tap "Mark done" on a reminder, it moves here.';
  @override
  String get reminderEmptyBackToUpcoming => 'See upcoming reminders';
  @override
  String get reminderStatusUpcoming => 'Upcoming';
  @override
  String get reminderStatusMissed => 'Missed';
  @override
  String get reminderStatusCompleted => 'Done';
  @override
  String get reminderCompleteAction => 'Mark done';
  @override
  String get reminderSnoozeAction => 'Snooze';
  @override
  String get reminderListErrorTitle =>
      "We couldn't load your reminders right now.";

  // Reminder details (F09-T12)
  @override
  String get reminderDetailsTitle => 'Reminder details';
  @override
  String get reminderDetailsDateLabel => 'Date';
  @override
  String get reminderDetailsTimeLabel => 'Time';
  @override
  String get reminderDetailsAlertLabel => 'Alert time';
  @override
  String get reminderDetailsDescriptionLabel => 'Note';
  @override
  String get reminderDetailsNotFoundTitle => 'Reminder not found';
  @override
  String get reminderDetailsNotFoundMessage =>
      'This reminder may have been deleted, or the link is invalid.';
  @override
  String get reminderDetailsErrorTitle => 'Something went wrong';
  @override
  String get reminderDetailsErrorMessage =>
      "We couldn't show this reminder right now. Please try again.";
  @override
  String get reminderDetailsBackToList => 'Back to reminders';
  @override
  String get reminderDetailsCompleteAction => 'Mark done';
  @override
  String get reminderDetailsSnoozeAction => 'Snooze';
  @override
  String get reminderDetailsDeleteAction => 'Delete';

  // Snooze sheet (F09-T12)
  @override
  String get reminderSnoozeSheetTitle => 'Snooze reminder';
  @override
  String get reminderSnoozeSheetSubtitle =>
      'Snoozing changes the alert time only, not the original event date.';
  @override
  String get reminderSnoozeOptionOneHour => 'In 1 hour';
  @override
  String get reminderSnoozeOptionTomorrow => 'Tomorrow at the same time';
  @override
  String get reminderSnoozeOptionCustom => 'Choose a new time';

  // Delete confirmation sheet (F09-T12)
  @override
  String get reminderDeleteSheetTitle => 'Delete reminder?';
  @override
  String get reminderDeleteSheetMessage =>
      'This is permanent — you will not be able to get this reminder back.';
  @override
  String get reminderDeleteSheetConfirm => 'Delete';
  @override
  String get reminderDeleteSheetCancel => 'Cancel';

  // Action feedback (F09-T12)
  @override
  String get reminderCompletedFeedback => 'Marked as done.';
  @override
  String get reminderSnoozedFeedback => 'Reminder snoozed.';
  @override
  String get reminderDeletedFeedback => 'Reminder deleted.';
  @override
  String get reminderActionFailedFeedback =>
      'Something went wrong. Please try again.';

  @override
  String get audioReaderPauseLabel => 'Pause';
  @override
  String get audioReaderResumeLabel => 'Resume reading';

  // No Arabic reading voice on the device (F30-T07).
  @override
  String get audioReaderNoArabicVoiceTitle => 'This phone has no Arabic voice';
  @override
  String get audioReaderNoArabicVoiceMessage =>
      'To read the paper aloud, the phone needs an Arabic reading voice '
      'installed. You can add one in the phone\'s settings, then come back '
      'and try again.';
  @override
  String get audioReaderNoArabicVoiceAction => 'Open phone settings';
  @override
  String get audioReaderNoArabicVoiceDismiss => 'Not now';
}
