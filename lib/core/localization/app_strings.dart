/// Abstract localization contract.
///
/// Every user-facing string is a getter here. Each concrete locale
/// ([ArStrings], [EnStrings]) `implements` this interface, so the compiler
/// forces every key to be defined in every language — a missing translation
/// is a compile error, not a runtime surprise. No code generation.
abstract interface class AppStrings {
  String get appName;

  // Launch failure
  String get bootstrapErrorTitle;
  String get bootstrapErrorMessage;

  /// Launch progress, announced to assistive technology. Discrete getters
  /// (rather than a method taking a stage) keep this interface free of any
  /// feature-layer type.
  String get bootstrapStageSession;
  String get bootstrapStageConfig;
  String get bootstrapStageCleanup;
  String get bootstrapStageReminders;
  String get bootstrapStageUsage;

  // Actions
  String get actionRetry;
  String get actionCancel;
  String get actionBack;

  // Generic states
  String get stateLoading;

  // Onboarding (first run)
  String get onboardingTitle;
  String get onboardingSubtitle;

  /// The four document kinds shown as cards on the intro page.
  String get onboardingKindAppointment;
  String get onboardingKindInvoice;
  String get onboardingKindGovernment;
  String get onboardingKindEducation;

  String get onboardingStart;
  String get privacyTitle;

  /// The four promises listed on the privacy page, in display order.
  ///
  /// [privacyPointExtractText] says what happens to the PHOTO (F20-T24): sent
  /// to an outside reader when online — which may keep it for a while and let
  /// its staff review it — and read only on the phone when offline.
  /// [privacyPointTextOnly] says what happens to the TEXT (F18-T02): it goes out
  /// to be understood, and the staff of those services may review it.
  /// Neither point may claim nobody sees what is sent, and neither may name a
  /// provider.
  String get privacyPointExtractText;
  String get privacyPointTextOnly;

  /// Saving the photo ON THE PHONE needs the user's consent. Scoped to the
  /// phone on purpose: the online reader may keep a copy for a while
  /// ([privacyPointExtractText]), so an unscoped "not saved" would be false.
  String get privacyPointImageOptIn;
  String get privacyPointDeleteAnytime;

  // Home
  String get homeTitle;
  String get homeScanTitle;
  String get homeScanSubtitle;
  String get homePickImage;
  String get homeHowToTitle;
  String get homeHowToSubtitle;
  String homeLastPapersLeft(int papers);
  String homePaperDue(int days);

  // Capture — camera permission
  String get cameraPermissionTitle;

  /// Why the camera is needed, shown before the system prompt appears.
  String get cameraPermissionMessage;

  /// Shown instead once the OS has stopped prompting, so the button that now
  /// opens Settings is not a surprise.
  String get cameraPermissionBlockedMessage;

  String get cameraPermissionAllow;
  String get cameraPermissionOpenSettings;

  // Capture — viewfinder
  /// Announced while the camera is opening.
  String get cameraOpening;

  /// The flash button's state, spelled out after a tap and read to a screen
  /// reader (F24).
  String get cameraFlashOff;
  String get cameraFlashAuto;
  String get cameraFlashOn;

  /// The focus hint, shown once per camera visit (F24).
  String get cameraFocusHint;

  /// The camera's shortcut to the phone's photos, and the same choice on the
  /// camera error page (F24).
  String get cameraPickFromPhone;

  /// Accessibility label for the shutter button.
  String get cameraShutterLabel;

  /// Shown when the camera cannot be opened or a shot fails.
  String get cameraCaptureErrorTitle;
  String get cameraCaptureErrorMessage;

  // Capture — gallery picker
  /// Announced while the system photo picker is opening.
  String get galleryOpening;

  /// Shown when the photo picker cannot be opened.
  String get galleryErrorTitle;
  String get galleryErrorMessage;

  /// Accessibility label for the rotate button.
  String get previewRotateLabel;

  String get cropContinue;
  String get cropVoiceHint;
  String get cropHelpLabel;

  /// Accessibility labels for the four crop handles. The edges are physical
  /// — the handle that moves the top of the crop box is "top" in either
  /// direction — so these are not mirrored, only translated.
  String get previewCropHandleTop;
  String get previewCropHandleBottom;
  String get previewCropHandleLeft;
  String get previewCropHandleRight;

  /// Announced while the confirmed image is being prepared.
  String get previewProcessing;

  /// Shown when preparing the confirmed image fails.
  String get previewErrorMessage;

  /// Category names, also used by the documents list filters (F08).
  String get documentCategoryAppointment;
  String get documentCategoryInvoice;
  String get documentCategoryGovernment;
  String get documentCategoryEducation;
  String get documentCategoryOther;

  /// Morning / afternoon marker on a clock time.
  String get timeAm;
  String get timePm;

  /// Gregorian month name, 1–12. A date off a paper is written out in full
  /// («25 أغسطس 2026») rather than in digits — a numeric month reads as a
  /// puzzle to exactly the user this app is meant to spare one.
  String monthName(int month);

  /// When a reminder is due. [time] is already formatted; [date] is a short
  /// numeric day for anything past tomorrow.
  String reminderDueToday(String time);
  String reminderDueTomorrow(String time);
  String reminderDueOn(String date, String time);

  // Documents list (F08-T05) — «مستنداتي». The screen heading reuses
  // [navDocuments] itself: the design gives the tab and the page it opens
  // the exact same Arabic word.
  /// Shown when nothing has been saved yet.
  String get documentsEmptyTitle;
  String get documentsEmptySubtitle;

  /// The way out of the empty state — mirrors the scan action elsewhere.
  String get documentsEmptyCta;

  /// The list could not be read. No detail: nothing here is actionable
  /// beyond trying again later, and the stream keeps listening on its own.
  String get documentsListErrorTitle;

  // Bottom navigation
  String get navHome;
  String get navDocuments;
  String get navReminders;
  String get navSettings;

  // Settings
  /// The settings screen's «عام» section (F11-T04).
  String get settingsGeneralSection;

  /// The language-switch row's label (F11-T04).
  String get settingsLanguageLabel;

  String get languageArabic;
  String get languageEnglish;

  /// The settings screen's «الخصوصية» section (F11-T02).
  String get settingsPrivacySection;

  /// The settings screen's «العرض» section (F11-T05).
  String get settingsDisplaySection;

  /// The text-size row's label (F11-T05).
  String get settingsTextSizeLabel;

  /// The three text sizes (F11-T05), shown in the picker sheet and as
  /// the current value on the row itself.
  String get settingsTextSizeNormal;
  String get settingsTextSizeLarge;
  String get settingsTextSizeVeryLarge;

  /// One-line descriptions under each text size in the picker sheet (F11-T05).
  String get settingsTextSizeNormalDescription;
  String get settingsTextSizeLargeDescription;
  String get settingsTextSizeVeryLargeDescription;

  /// The settings screen's «إمكانية الوصول» section (F11-T06).
  String get settingsAccessibilitySection;

  /// The high-contrast toggle's row label (F11-T06).
  String get settingsHighContrastLabel;

  /// The settings screen's «الصوت والقراءة» section (F11-T07).
  String get settingsAudioSection;

  String get settingsVoiceFemale;
  String get settingsVoiceMale;
  String get settingsVoiceListen;
  String get settingsVoiceStop;
  String get settingsAudioPreviewFailedFeedback;
  String get settingsAudioSpeedLabel;
  String get settingsSpeedSlower;
  String get settingsSpeedNormal;
  String get settingsSpeedFaster;
  String get settingsSpeedFastest;

  /// The settings screen's «الأذونات والتنبيهات» section (F11-T08 onward).
  String get settingsPermissionsSection;

  /// The camera permission row's label (F11-T08).
  String get settingsCameraPermissionLabel;

  /// Status pill labels shared by every permission row (F11-T08 onward) —
  /// generic, not camera-specific, so F11-T09's notification row reuses them.
  String get settingsPermissionGranted;
  String get settingsPermissionDenied;
  String get settingsPermissionBlocked;

  /// «فتح إعدادات الكاميرا» (F11-T08).
  String get settingsOpenCameraSettingsLabel;

  /// The notification permission row's label (F11-T09).
  String get settingsNotificationPermissionLabel;

  /// «فتح إعدادات الإشعارات» (F11-T09).
  String get settingsOpenNotificationSettingsLabel;

  /// The notification-privacy toggle's row label (F11-T10) — persists the
  /// same setting `FlutterLocalNotificationsReminderScheduler` already reads
  /// (`GetHideSensitiveNotificationDetails`, F09-T14); this is its first UI.
  String get settingsNotificationPrivacyLabel;

  /// The explanatory line under [settingsNotificationPrivacyLabel] (F11-T10).
  String get settingsNotificationPrivacyDescription;

  /// The delete-all rows' labels (F11-T11).
  String get settingsDeleteAllDocumentsLabel;
  String get settingsDeleteAllAppDataLabel;
  String get settingsDeleteAllRemindersLabel;

  /// The confirm button shared by every delete-all sheet (F11-T11); cancel
  /// reuses [actionCancel].
  String get settingsDeleteAllConfirmAction;

  /// «حذف كل المستندات؟» confirmation sheet (F11-T11).
  String get settingsDeleteAllDocumentsConfirmTitle;
  String get settingsDeleteAllDocumentsConfirmMessage;
  String get settingsDeleteAllDocumentsSuccess;
  String get settingsDeleteAllDocumentsError;

  /// «حذف كل بيانات التطبيق؟» confirmation sheet (F11-T11).
  String get settingsDeleteAllAppDataConfirmTitle;
  String get settingsDeleteAllAppDataConfirmMessage;
  String get settingsDeleteAllAppDataSuccess;
  String get settingsDeleteAllAppDataError;

  /// «حذف كل التذكيرات؟» confirmation sheet (F11-T11) — copy matches the
  /// design's `sheetDeleteAllRem` exactly.
  String get settingsDeleteAllRemindersConfirmTitle;
  String get settingsDeleteAllRemindersConfirmMessage;
  String get settingsDeleteAllRemindersSuccess;
  String get settingsDeleteAllRemindersError;

  /// The settings screen's «عن التطبيق» section (F11-T12).
  String get settingsAboutSection;

  /// Opens [PrivacyPolicyScreen] — the four promises [privacyTitle] and its
  /// points make, read back at any time.
  String get settingsPrivacyPolicyLabel;

  /// Opens the published «شروط الاستخدام» page in the browser (F27-T20).
  ///
  /// The page that carries the "not legal/medical/financial advice"
  /// disclaimer, which is the most consequential thing the app publishes
  /// about itself (F27-M5).
  String get settingsTermsOfUseLabel;

  /// Opens a mail to the published support address (F27-T20, Q17).
  String get settingsSupportLabel;

  /// The privacy-policy screen's footer link out to the full published policy
  /// (F27-T20) — the four promises above it are the summary, not the whole
  /// document.
  String get privacyFullPolicyLabel;

  /// Shown when nothing on the device could open a page the app offered —
  /// a phone with no browser. Never a silent no-op (CLAUDE.md §3).
  String get legalPageOpenFailed;

  /// Shown when no mail app could be opened: the address itself, so the user
  /// can still write it down or copy it from the screen.
  String legalSupportOpenFailed(String address);

  /// Opens the read-only sheet listing every [DocumentCategory] the app
  /// recognises — reuses the `documentCategory*` labels, nothing new.
  String get settingsSupportedDocumentTypesLabel;

  /// The «حدود الاستخدام» row — today's quota, read once like every other
  /// [SettingsReady] field rather than followed live.
  String get settingsUsageLimitLabel;

  /// The row's pill, e.g. «1 / 3». Numerals stay Western in both languages,
  /// matching every other count in this screen.
  String settingsUsageLimitValue(int used, int limit);

  /// Shown instead of a count when today's quota has never been cached
  /// locally (F11-T12) — a real answer, not a blank pill.
  String get settingsUsageLimitUnavailable;

  /// «الإصدار 1.0.0», read from the platform bundle at launch.
  String settingsVersionLabel(String version);

  // Analysis result
  /// Accessibility label for the back control on the result page.
  String get analysisResultBackLabel;

  /// The analysis service could not be reached or could not answer. Covers
  /// every network and service failure that is worth one message: a timeout, a
  /// bad response, an outage. The user does not care which.
  String get analysisFailedTitle;

  /// The service-problem page's tips (F23 #8).
  String get analysisFailedTipsTitle;
  String get analysisFailedTipWait;
  String get analysisFailedTipConnection;

  /// The phone is offline. The analysis needs the network; the text does not.
  /// Never says where the text was read: the online reading may have
  /// succeeded before the connection fell (F23 #6).
  String get analysisNoInternetTitle;

  /// The no-internet page's tips (F23 #6).
  String get analysisNoInternetTipsTitle;
  String get analysisNoInternetTipWifi;
  String get analysisNoInternetTipAirplane;
  String get analysisNoInternetTipSignal;

  /// The step tracker on the no-internet and service-problem pages (F23
  /// #10): the photo and the reading are done, the explanation waits or
  /// failed.
  String get analysisStepPhoto;
  String get analysisStepReading;
  String get analysisStepExplanation;
  String get analysisStepDone;
  String get analysisStepWaitingForInternet;
  String get analysisStepNotFinished;

  /// The tracker read as one sentence by a screen reader; [explanation] is
  /// the last step's state.
  String analysisStepsSemantics(String explanation);

  String get analysisLimitReachedTitle;

  /// The daily-limit countdown card (F23 #7, #15).
  String get analysisLimitResetsInLabel;

  /// How long until the analyses renew, e.g. «5 ساعات و 12 دقيقة». Either
  /// part may be 0, not both.
  String analysisLimitResetsIn(int hours, int minutes);
  String get analysisLimitResetTime;
  String get analysisLimitRenewed;

  /// «استخدمت 3 من 3 النهارده».
  String analysisLimitUsedOf(int limit);

  /// The daily-limit page's «what now» card (F23 #7).
  String get analysisLimitTipsTitle;
  String get analysisLimitTipTomorrow;

  /// Leaves a state page for the home screen.
  String get analysisBackToHome;

  String get paperOfflineMessage;
  String get paperServiceFailedMessage;
  String get paperLimitReachedMessage;
  String paperLimitReachedMessageWithLimit(int limit);

  String get paperWaitingSentence;

  String get paperDateToday;
  String get paperDateYesterday;
  String paperDaysLeft(int days);
  String papersCount(int count);
  String get paperListenAction;
  String get paperStopListeningAction;
  String get paperDetailsAction;
  String get paperRowPlayLabel;
  String get paperRowStopLabel;
  String get paperDeleteLabel;
  String get paperDeleteConfirmTitle;
  String get paperDeleteConfirmMessage;
  String get paperDeletedMessage;
  String get paperDeleteFailedMessage;
  String weekdayName(int weekday);
  String paperAppointmentTime(int hour, int minute);

  String get paperHelpLabel;

  String get paperScreenNotFoundTitle;
  String get paperScreenNotFoundMessage;
  String get paperScreenErrorTitle;
  String get paperScreenErrorMessage;

  String get paperExplainCardTitle;
  String get paperTodoCardTitle;
  String get paperCautionCardTitle;
  String get paperCardSpeakingLabel;
  String get paperDateCardTitle;
  String get paperDateCardBellLabel;
  String get paperContactCardTitle;
  String paperContactCardCallLabel(String name);
  String get paperContactCardCallFailedMessage;
  String get paperPlaceCardTitle;
  String get paperPlaceCardEnlargeLabel;
  String get paperPlayerPreparingLabel;
  String get paperPlayerReplayLabel;
  String get paperPlayerWaveformLabel;
  String get paperPlayerSpeedLabel;

  // Reminder form (F09-T02) — shared by "create from a document date"
  // (F09-T03) and "add manually" (F09-T04).
  String get reminderFormTitleLabel;

  /// Heads the read-only card showing what the paper said — only present
  /// when the reminder was created from a document's date.
  String get reminderFromDocumentInfoHeading;

  String get reminderEventDateLabel;
  String get reminderEventTimeLabel;

  /// Said in place of a time the paper never gave (F09-T06) — never a
  /// guessed hour.
  String get reminderEventTimeMissing;

  String get reminderAlertsSectionLabel;
  String get reminderAddAnotherAlert;

  /// Read by assistive technology on the small "×" next to an alert —
  /// [reminderAddAnotherAlert] says what adding one does, this says what
  /// removing one does.
  String get reminderRemoveAlertLabel;

  String get reminderNoteLabel;
  String get reminderNoteHint;

  String get reminderSaveAction;

  /// Quick offsets the alert picker offers when the event has a known time
  /// (F09-T05) — a reminder is never scheduled without the user choosing one
  /// of these or [reminderAlertOffsetCustom].
  String get reminderAlertOffsetThreeDays;
  String get reminderAlertOffsetOneDay;
  String get reminderAlertOffsetTwoHours;
  String get reminderAlertOffsetAtEventTime;

  /// Picks an exact date and time by hand — the only option offered at all
  /// when the paper gave no event time (F09-T06), since there is nothing to
  /// offset from.
  String get reminderAlertOffsetCustom;

  String get reminderAlertPickerTitle;

  /// Shown instead of an alert list when the paper gave no event time
  /// (F09-T06) — says why there is nothing to offer relative to, rather than
  /// leaving the empty state unexplained.
  String get reminderMissingEventTimeWarning;

  /// A one-tap shortcut to a sensible default alert — [time] is already
  /// formatted, read the same way anywhere else a clock time is shown.
  String reminderSuggestedAlertTime(String time);

  /// The manual reminder form's screen title — the design gives the header
  /// button and the screen it opens the exact same words.
  String get reminderAddAction;

  String get reminderSuccessTitle;
  String get reminderSuccessViewAction;

  // Manual reminder form (F09-T04) — its own required date/time pickers.
  String get reminderManualTitleHint;
  String get reminderDateLabel;
  String get reminderDatePickHint;
  String get reminderTimeLabel;
  String get reminderTimePickHint;

  // Notification permission sheet (F09-T09) — shown once, right before the
  // first reminder that would need an OS notification is saved.
  String get reminderNotifPermTitle;
  String get reminderNotifPermMessage;
  String get reminderNotifPermAllow;
  String get reminderNotifPermSaveWithout;

  // The OS notification's own copy (F25-T01) — the tone rises as the event
  // gets closer. A span («3 أيام», «ساعتين», «20 دقيقة») is built by one of
  // the three counters below and dropped into a title, so each language
  // keeps its own number agreement and word order.
  String reminderNotificationDays(int days);
  String reminderNotificationHours(int hours);
  String reminderNotificationMinutes(int minutes);

  /// The reminder's own title, behind how close it is — in both modes
  /// (F25-T08).
  String reminderNotificationTitleDaysLeft(String days, String title);
  String reminderNotificationTitleTomorrow(String title);
  String reminderNotificationTitleIn(String span, String title);
  String reminderNotificationTitleToday(String title);
  String reminderNotificationTitleNow(String title);

  /// The reminder's title as details-hidden mode shows it (F25-T09) —
  /// «عندك تذكير فاتورة الكهرباء» — then placed behind the stage like any
  /// other title.
  String reminderNotificationHiddenTitleOf(String title);

  // Reminders list (F09-T11) — «التذكيرات», the reminders tab.
  String get reminderListTitle;
  String get reminderTabUpcoming;
  String get reminderTabMissed;
  String get reminderTabCompleted;

  String get reminderEmptyTitle;

  /// Reworded in F29-T03: it used to name the two ways in («اعمل تذكير
  /// يدوي، أو أنشئ تذكير من تاريخ…»), which the quick rows underneath now
  /// *show*. It points at them instead, and promises the date stays editable
  /// — the one thing a ready-made date has to reassure the user about.
  String get reminderEmptySubtitle;

  // The quick-create rows filling the empty library's middle (F29). Each row
  // offers a ready event date; the second line under a label is the resolved
  // date itself, built from `formatDocumentDate`/`formatWallClockTime`, not
  // from a string here.
  String get reminderQuickCreateKicker;
  String get reminderQuickTomorrow;
  String get reminderQuickNextWeek;
  String get reminderQuickEndOfMonth;

  /// The way out of [reminderEmptyTitle] besides [reminderAddAction] —
  /// mirrors the scan action Home and the documents list offer for the
  /// same "nothing yet" moment.
  String get reminderEmptyScanCta;

  /// Points back at [reminderAddAction] in the header, for a reminder the
  /// quick rows do not cover (F29). The empty state deliberately does not
  /// repeat that button; this sentence is the pointer instead.
  String get reminderEmptyScanHint;

  // An empty «الفائتة» or «المكتملة» while the library itself is not empty
  // (F29-T10). Each is a title plus a sentence, and each ends in a way back
  // to «القادمة» — a bucket with nothing in it used to be one grey line with
  // nowhere to go.
  String get reminderEmptyMissedTitle;
  String get reminderEmptyMissedSubtitle;
  String get reminderEmptyCompletedTitle;
  String get reminderEmptyCompletedSubtitle;
  String get reminderEmptyBackToUpcoming;

  /// The list card's own status pill — also the details screen's (F09-T12).
  String get reminderStatusUpcoming;
  String get reminderStatusMissed;
  String get reminderStatusCompleted;

  /// The list card's own quick actions — wired in F09-T12; the card widget
  /// (F09-T11) already draws them whenever a callback is given.
  String get reminderCompleteAction;
  String get reminderSnoozeAction;

  /// Mirrors [documentsListErrorTitle] for the reminders list's own failed
  /// read.
  String get reminderListErrorTitle;

  // Reminder details screen (F09-T12) — «تفاصيل التذكير».
  String get reminderDetailsTitle;

  /// Row labels on the details screen.
  String get reminderDetailsDateLabel;
  String get reminderDetailsTimeLabel;
  String get reminderDetailsAlertLabel;
  String get reminderDetailsDescriptionLabel;

  /// The detail screen's own not-found / error states — mirrors the document
  /// details screen's pair.
  String get reminderDetailsNotFoundTitle;
  String get reminderDetailsNotFoundMessage;
  String get reminderDetailsErrorTitle;
  String get reminderDetailsErrorMessage;
  String get reminderDetailsBackToList;

  /// Detail screen actions.
  String get reminderDetailsCompleteAction;
  String get reminderDetailsSnoozeAction;
  String get reminderDetailsDeleteAction;

  // Snooze sheet (F09-T12) — «تأجيل التذكير».
  String get reminderSnoozeSheetTitle;
  String get reminderSnoozeSheetSubtitle;
  String get reminderSnoozeOptionOneHour;
  String get reminderSnoozeOptionTomorrow;
  String get reminderSnoozeOptionCustom;

  // Delete confirmation sheet (F09-T12) — «حذف التذكير؟».
  String get reminderDeleteSheetTitle;
  String get reminderDeleteSheetMessage;
  String get reminderDeleteSheetConfirm;
  String get reminderDeleteSheetCancel;

  /// Snackbar feedback after actions.
  String get reminderCompletedFeedback;
  String get reminderSnoozedFeedback;
  String get reminderDeletedFeedback;
  String get reminderActionFailedFeedback;

  String get audioReaderPauseLabel;
  String get audioReaderResumeLabel;

  /// F30-T07. Shown when the device has no Arabic reading voice installed, so
  /// there is nothing that can read an Arabic paper aloud at all.
  ///
  /// This is not a passing engine error and it is not something the app can
  /// work around — the user is the only one who can fix it, by installing a
  /// voice from the system's own text-to-speech settings. Hence a sheet with
  /// a way out rather than [audioReaderFailedFeedback]'s snackbar.
  ///
  /// Names no engine and no vendor (§7): which engine ships which voice is
  /// not the user's problem, and the wording has to hold on every phone.
  String get audioReaderNoArabicVoiceTitle;
  String get audioReaderNoArabicVoiceMessage;

  /// Opens the system's text-to-speech settings. Hidden when the platform has
  /// no such screen to open, rather than offered as a button that does
  /// nothing.
  String get audioReaderNoArabicVoiceAction;
  String get audioReaderNoArabicVoiceDismiss;
}
