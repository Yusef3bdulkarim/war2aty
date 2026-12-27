import 'app_strings.dart';

/// Gregorian month names as Egypt writes them — the calendar on a bill, a
/// clinic slip or a government notice.
const List<String> _monthNames = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const List<String> _weekdayNames = [
  'الإتنين',
  'التلات',
  'الأربع',
  'الخميس',
  'الجمعة',
  'السبت',
  'الحد',
];

/// Arabic (Egyptian) strings. Simple, everyday dialect (CLAUDE.md).
final class ArStrings implements AppStrings {
  const ArStrings();

  @override
  String get appName => 'ورقتي بتقول إيه؟';

  @override
  String get bootstrapErrorTitle => 'مقدرناش نبدأ';

  @override
  String get bootstrapErrorMessage =>
      'حصلت مشكلة وإحنا بنجهّز التطبيق. جرّب تاني.';

  @override
  String get bootstrapStageSession => 'بنجهّز التطبيق';

  @override
  String get bootstrapStageConfig => 'بنحمّل الإعدادات';

  @override
  String get bootstrapStageCleanup => 'بننضّف الملفات المؤقتة';

  @override
  String get bootstrapStageReminders => 'بنراجع التذكيرات';

  @override
  String get bootstrapStageUsage => 'بنحدّث رصيد اليوم';

  @override
  String get actionRetry => 'حاول تاني';

  @override
  String get actionCancel => 'إلغاء';

  @override
  String get actionBack => 'رجوع';

  @override
  String get stateLoading => 'لحظة...';

  @override
  String get onboardingTitle => 'افهم ورقتك في خطوات بسيطة';

  @override
  String get onboardingSubtitle =>
      'صوّر أوراقك اليومية المطبوعة زي موعد أو فاتورة أو ورقة حكومية أو '
      'تعليمية، وإحنا هنساعدك تفهم أهم ما فيها.';

  @override
  String get onboardingKindAppointment => 'موعد أو حجز';

  @override
  String get onboardingKindInvoice => 'فاتورة';

  @override
  String get onboardingKindGovernment => 'ورقة حكومية';

  @override
  String get onboardingKindEducation => 'ورقة تعليمية';

  @override
  String get onboardingStart => 'ابدأ الآن';

  @override
  String get privacyTitle => 'خصوصيتك مهمة';

  @override
  String get privacyPointExtractText =>
      'لما تكون متصل بالإنترنت، بنبعت صورة الورقة لخدمة خارجية تقرا النص منها. '
      'إحنا مابنحفظش الصورة، لكن الخدمة دي ممكن تحتفظ بيها فترة، وممكن '
      'يراجعها موظفين عندها لتحسين خدمتها. من غير إنترنت، الصورة بتتقري على '
      'موبايلك بس.';

  @override
  String get privacyPointTextOnly =>
      'بنبعت نص ورقتك مشفَّر لخدمات خارجية علشان نفهمه، '
      'ومانحفظش النص عندنا. بس ممكن يراجعه موظفين في الخدمات دي '
      'لتحسين خدماتها.';

  @override
  String get privacyPointImageOptIn =>
      'الصورة مش هتتحفظ على موبايلك إلا بعد موافقتك.';

  @override
  String get privacyPointDeleteAnytime => 'تقدر تحذف بياناتك في أي وقت.';

  @override
  String get homeTitle => 'ورقتي';

  @override
  String get homeScanTitle => 'صوّر ورقتك';

  @override
  String get homeScanSubtitle => 'وأنا أقراهالك وأشرحها بصوتي';

  @override
  String get homePickImage => 'اختار صورة من الموبايل';
  @override
  String get homeHowToTitle => 'شوف إزاي';
  @override
  String get homeHowToSubtitle => 'فيديو صغير بيوريك تعمل إيه';
  @override
  String homeLastPapersLeft(int papers) =>
      papers == 1 ? 'فاضلك ورقة واحدة النهارده' : 'فاضلك ورقتين النهارده';
  @override
  String homePaperDue(int days) =>
      days < 2 ? paperDaysLeft(days) : 'بعد ${paperDaysLeft(days)}';

  @override
  String get cameraPermissionTitle => 'اسمح باستخدام الكاميرا';

  @override
  String get cameraPermissionMessage =>
      'محتاجين الكاميرا علشان تقدر تصوّر الورقة وتفهم محتواها.';

  @override
  String get cameraPermissionBlockedMessage =>
      'الكاميرا مقفولة من إعدادات الموبايل. افتح الإعدادات واسمح بالكاميرا '
      'علشان تصوّر ورقتك.';

  @override
  String get cameraPermissionAllow => 'السماح بالكاميرا';

  @override
  String get cameraPermissionOpenSettings => 'افتح الإعدادات';

  @override
  String get cameraOpening => 'بنفتح الكاميرا…';

  @override
  String get cameraFlashOff => 'الفلاش: مطفي';

  @override
  String get cameraFlashAuto => 'الفلاش: تلقائي';

  @override
  String get cameraFlashOn => 'الفلاش: شغال';

  @override
  String get cameraFocusHint => 'المس الورقة علشان تبقى واضحة';

  @override
  String get cameraPickFromPhone => 'اختار صورة من الموبايل';

  @override
  String get cameraShutterLabel => 'التقاط الصورة';

  @override
  String get cameraCaptureErrorTitle => 'مقدرناش نفتح الكاميرا';

  @override
  String get cameraCaptureErrorMessage =>
      'حصلت مشكلة في الكاميرا. جرّب تاني، أو ارجع واختار صورة من الموبايل.';

  @override
  String get galleryOpening => 'بنفتح الصور…';

  @override
  String get galleryErrorTitle => 'مقدرناش نفتح الصور';

  @override
  String get galleryErrorMessage =>
      'حصلت مشكلة وإحنا بنفتح صور الموبايل. جرّب تاني.';

  @override
  String get previewRotateLabel => 'تدوير الصورة';

  @override
  String get cropContinue => 'كمّل';

  @override
  String get cropVoiceHint => 'اضغط كمّل';

  @override
  String get cropHelpLabel => 'مساعدة';

  @override
  String get previewCropHandleTop => 'مقبض القص أعلى';

  @override
  String get previewCropHandleBottom => 'مقبض القص أسفل';

  @override
  String get previewCropHandleLeft => 'مقبض القص يسار';

  @override
  String get previewCropHandleRight => 'مقبض القص يمين';

  @override
  String get previewProcessing => 'بنجهّز الصورة…';

  @override
  String get previewErrorMessage => 'مقدرناش نجهّز الصورة. جرّب تاني.';

  @override
  String get timeAm => 'صباحًا';

  @override
  String get timePm => 'مساءً';

  @override
  String monthName(int month) => _monthNames[month - 1];

  @override
  String reminderDueToday(String time) => 'النهارده، الساعة $time';

  @override
  String reminderDueTomorrow(String time) => 'بكرة، الساعة $time';

  @override
  String reminderDueOn(String date, String time) => 'يوم $date، الساعة $time';

  @override
  String get documentCategoryAppointment => 'موعد';

  @override
  String get documentCategoryInvoice => 'فاتورة';

  @override
  String get documentCategoryGovernment => 'حكومي';

  @override
  String get documentCategoryEducation => 'تعليمي';

  @override
  String get documentCategoryOther => 'أخرى';

  @override
  @override
  String get documentsEmptyTitle => 'لسه مفيش ورق محفوظ';

  @override
  String get documentsEmptySubtitle => 'صوّر ورقة وهتلاقيها هنا بعد كده.';

  @override
  String get documentsEmptyCta => 'صوّر ورقة';

  @override
  String get documentsListErrorTitle => 'مقدرناش نجيب مستنداتك دلوقتي.';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navDocuments => 'مستنداتي';

  @override
  String get navReminders => 'التذكيرات';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get settingsGeneralSection => 'عام';

  @override
  String get settingsLanguageLabel => 'لغة التطبيق';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'الإنجليزية';

  @override
  String get settingsPrivacySection => 'الخصوصية';

  // Display / Accessibility (F11-T05)
  @override
  String get settingsDisplaySection => 'العرض';

  @override
  String get settingsTextSizeLabel => 'حجم الخط';

  @override
  String get settingsTextSizeNormal => 'عادي';

  @override
  String get settingsTextSizeLarge => 'كبير';

  @override
  String get settingsTextSizeVeryLarge => 'كبير جدًا';

  @override
  String get settingsTextSizeNormalDescription => 'الحجم الأصلي للتطبيق';

  @override
  String get settingsTextSizeLargeDescription => 'أكبر شوية — أسهل في القراءة';

  @override
  String get settingsTextSizeVeryLargeDescription =>
      'أكبر حجم — مناسب لو محتاج خط واضح جدًا';

  // Accessibility (F11-T06)
  @override
  String get settingsAccessibilitySection => 'إمكانية الوصول';

  @override
  String get settingsHighContrastLabel => 'تباين عالي';

  // Audio & reading defaults (F11-T07)
  @override
  String get settingsAudioSection => 'الصوت والقراءة';

  @override
  String get settingsVoiceFemale => 'صوت ست';

  @override
  String get settingsVoiceMale => 'صوت راجل';

  @override
  String get settingsVoiceListen => 'اسمع';

  @override
  String get settingsVoiceStop => 'وقّف';

  @override
  String get settingsAudioPreviewFailedFeedback =>
      'تعذّر تشغيل عينة الصوت الآن.';

  @override
  String get settingsAudioSpeedLabel => 'سرعة القراءة';

  @override
  String get settingsSpeedSlower => 'على مهلك';

  @override
  String get settingsSpeedNormal => 'عادي';

  @override
  String get settingsSpeedFaster => 'أسرع';

  @override
  String get settingsSpeedFastest => 'سريع';

  // Permissions (F11-T08)
  @override
  String get settingsPermissionsSection => 'الأذونات والتنبيهات';
  @override
  String get settingsCameraPermissionLabel => 'إذن الكاميرا';
  @override
  String get settingsPermissionGranted => 'مسموح';
  @override
  String get settingsPermissionDenied => 'غير مسموح';
  @override
  String get settingsPermissionBlocked => 'ممنوع';
  @override
  String get settingsOpenCameraSettingsLabel => 'فتح إعدادات الكاميرا';

  // Permissions (F11-T09)
  @override
  String get settingsNotificationPermissionLabel => 'إذن الإشعارات';
  @override
  String get settingsOpenNotificationSettingsLabel => 'فتح إعدادات الإشعارات';

  // Notification privacy (F11-T10)
  @override
  String get settingsNotificationPrivacyLabel =>
      'إخفاء التفاصيل الحساسة من شاشة القفل';
  @override
  String get settingsNotificationPrivacyDescription =>
      'هيظهر اسم التذكير بس، من غير ملاحظتك.';

  @override
  String get settingsDeleteAllDocumentsLabel => 'حذف كل المستندات';
  @override
  String get settingsDeleteAllAppDataLabel => 'حذف كل بيانات التطبيق';
  @override
  String get settingsDeleteAllRemindersLabel => 'حذف كل التذكيرات';

  @override
  String get settingsDeleteAllConfirmAction => 'حذف الكل';

  @override
  String get settingsDeleteAllDocumentsConfirmTitle => 'حذف كل المستندات؟';
  @override
  String get settingsDeleteAllDocumentsConfirmMessage =>
      'هيتم حذف كل المستندات المحفوظة وصورها نهائيًا، ومش هتقدر ترجعها تاني.';
  @override
  String get settingsDeleteAllDocumentsSuccess => 'تم حذف كل المستندات.';
  @override
  String get settingsDeleteAllDocumentsError =>
      'مقدرناش نحذف المستندات. جرّب تاني.';

  @override
  String get settingsDeleteAllAppDataConfirmTitle => 'حذف كل بيانات التطبيق؟';
  @override
  String get settingsDeleteAllAppDataConfirmMessage =>
      'هيتم حذف كل المستندات والتذكيرات نهائيًا، وإعادة كل إعدادات '
      'التطبيق لوضعها الافتراضي.';
  @override
  String get settingsDeleteAllAppDataSuccess => 'تم حذف كل بيانات التطبيق.';
  @override
  String get settingsDeleteAllAppDataError =>
      'مقدرناش نحذف بيانات التطبيق. جرّب تاني.';

  @override
  String get settingsDeleteAllRemindersConfirmTitle => 'حذف كل التذكيرات؟';
  @override
  String get settingsDeleteAllRemindersConfirmMessage =>
      'هيتم حذف التذكيرات القادمة والفائتة والمكتملة نهائيًا.';
  @override
  String get settingsDeleteAllRemindersSuccess => 'تم حذف كل التذكيرات.';
  @override
  String get settingsDeleteAllRemindersError =>
      'مقدرناش نحذف التذكيرات. جرّب تاني.';

  @override
  String get settingsAboutSection => 'عن التطبيق';

  @override
  String get settingsPrivacyPolicyLabel => 'سياسة الخصوصية';

  @override
  String get settingsTermsOfUseLabel => 'شروط الاستخدام';

  @override
  String get settingsSupportLabel => 'الدعم والتواصل';

  @override
  String get privacyFullPolicyLabel => 'اقرا سياسة الخصوصية الكاملة';

  @override
  String get legalPageOpenFailed =>
      'مقدرناش نفتح الصفحة. اتأكد إن عندك متصفح وجرّب تاني.';

  @override
  String legalSupportOpenFailed(String address) =>
      'مقدرناش نفتح بريدك. ابعتلنا على $address';

  @override
  String get settingsSupportedDocumentTypesLabel => 'أنواع الأوراق المدعومة';

  @override
  String get settingsUsageLimitLabel => 'حدود الاستخدام';

  @override
  String settingsUsageLimitValue(int used, int limit) => '$used / $limit';

  @override
  String get settingsUsageLimitUnavailable => 'غير متاح دلوقتي';

  @override
  String settingsVersionLabel(String version) => 'الإصدار $version';

  // Analysis result
  @override
  String get analysisResultBackLabel => 'رجوع';
  @override
  String get analysisFailedTitle => 'حصلت مشكلة أثناء الشرح';
  @override
  String get analysisFailedTipsTitle => 'لو المشكلة اتكررت';
  @override
  String get analysisFailedTipWait => 'استنى دقيقة وحاول تاني';
  @override
  String get analysisFailedTipConnection => 'اتأكد إن النت شغال كويس';
  @override
  String get analysisNoInternetTitle => 'النت فاصل دلوقتي';
  @override
  String get analysisNoInternetTipsTitle => 'جرّب الحاجات دي';
  @override
  String get analysisNoInternetTipWifi => 'شغّل الواي فاي أو بيانات الموبايل';
  @override
  String get analysisNoInternetTipAirplane => 'اتأكد إن وضع الطيران مقفول';
  @override
  String get analysisNoInternetTipSignal =>
      'لو الشبكة ضعيفة، قرّب من الراوتر أو جرّب مكان تاني';
  @override
  String get analysisStepPhoto => 'الصورة';
  @override
  String get analysisStepReading => 'قراية الكلام';
  @override
  String get analysisStepExplanation => 'الشرح';
  @override
  String get analysisStepDone => 'تمام';
  @override
  String get analysisStepWaitingForInternet => 'مستني النت';
  @override
  String get analysisStepNotFinished => 'ماكملش';
  @override
  String analysisStepsSemantics(String explanation) =>
      'الصورة تمام، وقراية الكلام تمام، والشرح $explanation';
  @override
  String get analysisLimitReachedTitle => 'خلّصت تحليلات النهارده';
  @override
  String get analysisLimitResetsInLabel => 'تحليلاتك بتتجدد بعد';
  @override
  String analysisLimitResetsIn(int hours, int minutes) {
    final parts = [
      if (hours > 0)
        switch (hours) {
          1 => 'ساعة',
          2 => 'ساعتين',
          <= 10 => '$hours ساعات',
          _ => '$hours ساعة',
        },
      if (minutes > 0)
        switch (minutes) {
          1 => 'دقيقة',
          2 => 'دقيقتين',
          <= 10 => '$minutes دقايق',
          _ => '$minutes دقيقة',
        },
    ];
    return parts.join(' و ');
  }

  @override
  String get analysisLimitResetTime => 'الساعة 12 بالليل بتوقيت مصر';
  @override
  String get analysisLimitRenewed => 'تحليلاتك اتجددت خلاص';
  @override
  String analysisLimitUsedOf(int limit) => 'استخدمت $limit من $limit النهارده';
  @override
  String get analysisLimitTipsTitle => 'تقدر تعمل إيه دلوقتي؟';
  @override
  String get analysisLimitTipTomorrow =>
      'خلّي الورقة معاك، وصوّرها تاني بكرة أول ما التحليلات تتجدد';
  @override
  String get analysisBackToHome => 'العودة للرئيسية';
  @override
  String get paperOfflineMessage => 'علشان نشرح الورقة محتاجين إنترنت.';
  @override
  String get paperServiceFailedMessage => 'مقدرناش نكمّل شرح الورقة دلوقتي.';
  @override
  String get paperLimitReachedMessage => 'استخدمت كل تحليلات النهارده.';
  @override
  String paperLimitReachedMessageWithLimit(int limit) => switch (limit) {
    <= 1 => 'عندك تحليل ذكي واحد كل يوم، واستخدمته.',
    2 => 'عندك تحليلين ذكيين كل يوم، واستخدمتهم الاتنين.',
    <= 10 => 'عندك $limit تحليلات ذكية كل يوم، واستخدمتهم كلهم.',
    _ => 'عندك $limit تحليل ذكي كل يوم، واستخدمتهم كلهم.',
  };
  @override
  String get paperWaitingSentence => 'استنى شوية، أنا بقرا الورقة.';
  @override
  String get paperDateToday => 'النهارده';
  @override
  String get paperDateYesterday => 'امبارح';
  @override
  String paperDaysLeft(int days) => switch (days) {
    0 => 'النهارده',
    1 => 'بكرة',
    2 => 'يومين',
    _ when days % 100 >= 3 && days % 100 <= 10 => '$days أيام',
    _ => '$days يوم',
  };
  @override
  String papersCount(int count) => switch (count) {
    1 => 'مستند واحد',
    2 => 'مستندين',
    _ when count % 100 >= 3 && count % 100 <= 10 => '$count مستندات',
    _ => '$count مستند',
  };
  @override
  String get paperListenAction => 'اسمع';
  @override
  String get paperStopListeningAction => 'وقّف';
  @override
  String get paperDetailsAction => 'التفاصيل';
  @override
  String get paperRowPlayLabel => 'اسمع الشرح';
  @override
  String get paperRowStopLabel => 'وقّف الشرح';
  @override
  String get paperDeleteLabel => 'امسح الورقة';
  @override
  String get paperDeleteConfirmTitle => 'عايز تمسح الورقة دي؟';
  @override
  String get paperDeleteConfirmMessage =>
      'هتتمسح هي وصورتها من على موبايلك، ومش هترجع تاني.';
  @override
  String get paperDeletedMessage => 'شيلنا الورقة من مستنداتك.';
  @override
  String get paperDeleteFailedMessage => 'مقدرناش نمسح الورقة. جرّب تاني.';
  @override
  String weekdayName(int weekday) => 'يوم ${_weekdayNames[weekday - 1]}';
  @override
  String paperAppointmentTime(int hour, int minute) {
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final partOfDay = switch (hour) {
      >= 5 && < 12 => 'الصبح',
      >= 12 && < 15 => 'الضهر',
      >= 15 && < 18 => 'العصر',
      _ => 'بالليل',
    };
    return minute == 0
        ? 'الساعة $displayHour $partOfDay'
        : 'الساعة $displayHour:${minute.toString().padLeft(2, '0')} $partOfDay';
  }

  @override
  String get paperHelpLabel => 'اتفرج إزاي تستخدم الشاشة دي';
  @override
  String get paperScreenNotFoundTitle => 'الورقة دي مش موجودة';
  @override
  String get paperScreenNotFoundMessage => 'يمكن تكون اتمسحت أو مبقتش موجودة.';
  @override
  String get paperScreenErrorTitle => 'مقدرناش نفتح الورقة';
  @override
  String get paperScreenErrorMessage =>
      'حصلت مشكلة وإحنا بنجيب بيانات الورقة. جرّب تاني.';

  @override
  String get paperExplainCardTitle => 'شرح الورقة';
  @override
  String get paperTodoCardTitle => 'أعمل إيه؟';
  @override
  String get paperCautionCardTitle => 'خلي بالك';
  @override
  String get paperCardSpeakingLabel => 'بيتقال دلوقتي';
  @override
  String get paperDateCardTitle => 'ميعاد';
  @override
  String get paperDateCardBellLabel => 'فكّرني بالميعاد';
  @override
  String get paperContactCardTitle => 'تكلم مين';
  @override
  String paperContactCardCallLabel(String name) => 'اتصل بـ$name';
  @override
  String get paperContactCardCallFailedMessage => 'معرفنا نفتح برنامج الاتصال.';
  @override
  String get paperPlaceCardTitle => 'تروح فين';
  @override
  String get paperPlaceCardEnlargeLabel => 'كبّر العنوان للسواق';
  @override
  String get paperPlayerPreparingLabel => 'بجهّز القراءة';
  @override
  String get paperPlayerReplayLabel => 'اسمعها تاني';
  @override
  String get paperPlayerWaveformLabel => 'مكان الصوت';
  @override
  String get paperPlayerSpeedLabel => 'سرعة الصوت';

  // Reminder form (F09-T02)
  @override
  String get reminderFormTitleLabel => 'عنوان التذكير';
  @override
  String get reminderFromDocumentInfoHeading => 'معلومات من الورقة';
  @override
  String get reminderEventDateLabel => 'تاريخ الحدث';
  @override
  String get reminderEventTimeLabel => 'وقت الحدث';
  @override
  String get reminderEventTimeMissing => 'غير موجود في الورقة';
  @override
  String get reminderAlertsSectionLabel => 'مواعيد التنبيه';
  @override
  String get reminderAddAnotherAlert => 'إضافة تنبيه تاني';
  @override
  String get reminderRemoveAlertLabel => 'احذف هذا التنبيه';
  @override
  String get reminderNoteLabel => 'ملاحظة';
  @override
  String get reminderNoteHint => 'ضيف أي تفاصيل محتاج تفتكرها.';
  @override
  String get reminderSaveAction => 'حفظ التذكير';
  @override
  String get reminderAlertOffsetThreeDays => 'قبل الموعد بـ3 أيام';
  @override
  String get reminderAlertOffsetOneDay => 'قبل الموعد بيوم';
  @override
  String get reminderAlertOffsetTwoHours => 'قبل الموعد بساعتين';
  @override
  String get reminderAlertOffsetAtEventTime => 'في نفس الموعد';
  @override
  String get reminderAlertOffsetCustom => 'وقت مخصص';
  @override
  String get reminderAlertPickerTitle => 'اختار موعد التنبيه';
  @override
  String get reminderMissingEventTimeWarning =>
      'الورقة مافيهاش وقت محدد. اختار الوقت المناسب للتنبيه.';
  @override
  String reminderSuggestedAlertTime(String time) =>
      'اقتراح: نبّهني الساعة $time';
  @override
  String get reminderAddAction => 'إضافة تذكير';
  @override
  String get reminderSuccessTitle => 'تم إنشاء التذكير بنجاح.';
  @override
  String get reminderSuccessViewAction => 'عرض التذكير';
  @override
  String get reminderManualTitleHint => 'مثال: دفع فاتورة الكهرباء';
  @override
  String get reminderDateLabel => 'التاريخ';
  @override
  String get reminderDatePickHint => 'اختار التاريخ';
  @override
  String get reminderTimeLabel => 'الوقت';
  @override
  String get reminderTimePickHint => 'اختار الوقت';
  @override
  String get reminderNotifPermTitle => 'اسمح بالتنبيهات';
  @override
  String get reminderNotifPermMessage =>
      'علشان نفتكرك بالموعد في الوقت اللي اخترته.';
  @override
  String get reminderNotifPermAllow => 'السماح بالتنبيهات';
  @override
  String get reminderNotifPermSaveWithout => 'حفظ بدون تنبيه';
  @override
  String reminderNotificationDays(int days) => switch (days) {
    1 => 'يوم',
    2 => 'يومين',
    <= 10 => '$days أيام',
    _ => '$days يوم',
  };
  @override
  String reminderNotificationHours(int hours) => switch (hours) {
    1 => 'ساعة',
    2 => 'ساعتين',
    <= 10 => '$hours ساعات',
    _ => '$hours ساعة',
  };
  @override
  String reminderNotificationMinutes(int minutes) => switch (minutes) {
    1 => 'دقيقة',
    2 => 'دقيقتين',
    <= 10 => '$minutes دقايق',
    _ => '$minutes دقيقة',
  };
  @override
  String reminderNotificationTitleDaysLeft(String days, String title) =>
      'فاضل $days: $title';
  @override
  String reminderNotificationTitleTomorrow(String title) =>
      'بكرة آخر ميعاد: $title';
  @override
  String reminderNotificationTitleIn(String span, String title) =>
      'بعد $span: $title';
  @override
  String reminderNotificationTitleToday(String title) => 'النهارده: $title';
  @override
  String reminderNotificationTitleNow(String title) => 'دلوقتي: $title';
  @override
  String reminderNotificationHiddenTitleOf(String title) => 'عندك تذكير $title';
  @override
  String get reminderListTitle => 'التذكيرات';
  @override
  String get reminderTabUpcoming => 'القادمة';
  @override
  String get reminderTabMissed => 'الفائتة';
  @override
  String get reminderTabCompleted => 'المكتملة';
  @override
  String get reminderEmptyTitle => 'مافيش تذكيرات لسه';
  @override
  String get reminderEmptySubtitle =>
      'اختار ميعاد جاهز وابدأ على طول — تعدّله زي ما تحب بعد كده.';
  @override
  String get reminderQuickCreateKicker => 'تذكير سريع';
  @override
  String get reminderQuickTomorrow => 'بكرة';
  @override
  String get reminderQuickNextWeek => 'بعد أسبوع';
  @override
  String get reminderQuickEndOfMonth => 'آخر الشهر';
  @override
  String get reminderEmptyScanCta => 'صوّر ورقة';
  @override
  String get reminderEmptyScanHint =>
      'أو اضغط «إضافة تذكير» فوق وحدّد كل حاجة بنفسك.';
  @override
  String get reminderEmptyMissedTitle => 'مفيش حاجة فاتتك';
  @override
  String get reminderEmptyMissedSubtitle =>
      'كل تذكيراتك لسه في وقتها. لو فات ميعاد، هتلاقيه هنا.';
  @override
  String get reminderEmptyCompletedTitle => 'لسه مخلّصت ولا تذكير';
  @override
  String get reminderEmptyCompletedSubtitle =>
      'أول ما تضغط «تم التنفيذ» على أي تذكير، هيتحرّك هنا.';
  @override
  String get reminderEmptyBackToUpcoming => 'شوف التذكيرات القادمة';
  @override
  String get reminderStatusUpcoming => 'قادم';
  @override
  String get reminderStatusMissed => 'فائت';
  @override
  String get reminderStatusCompleted => 'تم';
  @override
  String get reminderCompleteAction => 'تم التنفيذ';
  @override
  String get reminderSnoozeAction => 'تأجيل';
  @override
  String get reminderListErrorTitle => 'مقدرناش نجيب تذكيراتك دلوقتي.';

  // Reminder details (F09-T12)
  @override
  String get reminderDetailsTitle => 'تفاصيل التذكير';
  @override
  String get reminderDetailsDateLabel => 'التاريخ';
  @override
  String get reminderDetailsTimeLabel => 'الوقت';
  @override
  String get reminderDetailsAlertLabel => 'موعد التنبيه';
  @override
  String get reminderDetailsDescriptionLabel => 'ملاحظة';
  @override
  String get reminderDetailsNotFoundTitle => 'التذكير مش موجود';
  @override
  String get reminderDetailsNotFoundMessage =>
      'ممكن يكون التذكير ده اتحذف، أو الرابط غلط.';
  @override
  String get reminderDetailsErrorTitle => 'حصلت مشكلة';
  @override
  String get reminderDetailsErrorMessage =>
      'مقدرناش نعرض تفاصيل التذكير دلوقتي. جرّب تاني.';
  @override
  String get reminderDetailsBackToList => 'الرجوع للتذكيرات';
  @override
  String get reminderDetailsCompleteAction => 'تم التنفيذ';
  @override
  String get reminderDetailsSnoozeAction => 'تأجيل';
  @override
  String get reminderDetailsDeleteAction => 'حذف';

  // Snooze sheet (F09-T12)
  @override
  String get reminderSnoozeSheetTitle => 'تأجيل التذكير';
  @override
  String get reminderSnoozeSheetSubtitle =>
      'التأجيل بيغيّر موعد التنبيه بس، مش التاريخ الأصلي للحدث.';
  @override
  String get reminderSnoozeOptionOneHour => 'بعد ساعة';
  @override
  String get reminderSnoozeOptionTomorrow => 'بكرة في نفس الوقت';
  @override
  String get reminderSnoozeOptionCustom => 'اختيار وقت جديد';

  // Delete confirmation sheet (F09-T12)
  @override
  String get reminderDeleteSheetTitle => 'حذف التذكير؟';
  @override
  String get reminderDeleteSheetMessage =>
      'الحذف نهائي ومش هتقدر ترجع التذكير بعد كده.';
  @override
  String get reminderDeleteSheetConfirm => 'حذف';
  @override
  String get reminderDeleteSheetCancel => 'إلغاء';

  // Action feedback (F09-T12)
  @override
  String get reminderCompletedFeedback => 'تم التنفيذ.';
  @override
  String get reminderSnoozedFeedback => 'تم تأجيل التذكير.';
  @override
  String get reminderDeletedFeedback => 'تم حذف التذكير.';
  @override
  String get reminderActionFailedFeedback => 'حصلت مشكلة. جرّب تاني.';

  @override
  String get audioReaderPauseLabel => 'إيقاف مؤقت';
  @override
  String get audioReaderResumeLabel => 'استكمال القراءة';

  // No Arabic reading voice on the device (F30-T07) — approved by the owner
  // on 2026-10-17.
  @override
  String get audioReaderNoArabicVoiceTitle => 'الموبايل مفيهوش صوت عربي';
  @override
  String get audioReaderNoArabicVoiceMessage =>
      'علشان نقدر نقرأ لك الورقة بصوت، لازم يكون في صوت عربي مثبّت على '
      'الموبايل. تقدر تضيفه من إعدادات الموبايل، وبعدين ترجع تجرّب تاني.';
  @override
  String get audioReaderNoArabicVoiceAction => 'افتح إعدادات الموبايل';
  @override
  String get audioReaderNoArabicVoiceDismiss => 'مش دلوقتي';
}
