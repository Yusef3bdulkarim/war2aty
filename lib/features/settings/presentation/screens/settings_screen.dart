import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/accessibility/text_size.dart';
import '../../../../core/accessibility/text_size_cubit.dart';
import '../../../../core/audio/reading_speed.dart';
import '../../../../core/audio/reading_speed_cubit.dart';
import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/legal/legal_links.dart';
import '../../../../core/legal/presentation/legal_links_cubit.dart';
import '../../../../core/legal/presentation/legal_links_state.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/destructive_confirm_sheet.dart';
import '../../../../core/widgets/settings_section.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../voice/domain/entities/narrator_voice.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';
import '../widgets/notifications_off_row.dart';
import '../widgets/voice_and_speed_section.dart';

// From `Waraqti.dc.html` → `isSettings`. The 64px top already accounts for
// the status bar SafeArea applies for us, the same convention every other
// tab page in the shell uses (see `RemindersListScreen`).
const double _pageTop = 64 - 52;
const double _pageSide = 20;
const double _pageBottom = 108;
const double _headerGapBelow = 20;

/// The «الإعدادات» tab (F11-T01 onward).
///
/// What it holds, and what was taken off it, is F49's.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({this.onOpenPrivacyPolicy, super.key});

  /// Opens [PrivacyPolicyScreen] (F11-T12). The router supplies it; optional
  /// so the screen can be pumped on its own in a widget test.
  final VoidCallback? onOpenPrivacyPolicy;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ColoredBox(
      color: colors.surface,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            _pageSide,
            _pageTop,
            _pageSide,
            _pageBottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  // Same word the bottom nav already uses for this tab — the
                  // design's own H1 repeats it rather than coining a second
                  // string for the identical Arabic text.
                  context.strings.navSettings,
                  style: AppTypography.headlineLarge.copyWith(
                    color: colors.ink,
                  ),
                ),
              ),
              const SizedBox(height: _headerGapBelow),
              const _NotificationsOffSection(),
              const _AudioSection(),
              const _DisplaySection(),
              _AboutSection(onOpenPrivacyPolicy: onOpenPrivacyPolicy),
              const _DeleteSection(),
              const _VersionLine(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The loading silhouette for a [SettingsSection] backed by [SettingsCubit]
/// — «الصوت والقراءة» shows one of these while [SettingsState] is [SettingsLoading], instead of vanishing
/// outright and popping into place once the reads settle (the settings
/// screen's perceived-hang bug: this replaces what used to be a bare
/// `SizedBox.shrink()`).
///
/// Mirrors [SettingsSection]'s own card/row shape — same title-then-card
/// layout, same row padding/icon/gap — so nothing changes size once the real
/// content replaces it. Every row draws the same generic icon+label+value+
/// trailing shapes regardless of which row it stands in for: a skeleton
/// only needs to read as "a row is coming," not preview its exact content.
/// Same convention Home's `_ReminderSkeleton`/`_DocumentsSkeleton` already
/// use for their own cubit-backed sections.
class _SettingsSectionSkeleton extends StatelessWidget {
  const _SettingsSectionSkeleton({required this.rowCount});

  /// How many rows the real section this stands in for will draw.
  final int rowCount;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: _cardGapBelow),
      child: Shimmer(
        label: context.strings.stateLoading,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: SkeletonBox(width: 90, height: _titleFontSize),
            ),
            const SizedBox(height: _titleGapBelow),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                boxShadow: AppShadows.card,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.lg),
                child: Column(
                  children: [
                    for (var i = 0; i < rowCount; i++)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: i == rowCount - 1
                              ? null
                              : Border(
                                  bottom: BorderSide(color: colors.surfaceAlt),
                                ),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: _rowPaddingH,
                            vertical: _rowPaddingV,
                          ),
                          child: Row(
                            children: [
                              SkeletonBox(
                                width: _rowIconSize,
                                height: _rowIconSize,
                                radius: 6,
                              ),
                              SizedBox(width: _rowGap),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SkeletonBox(height: _rowLabelFontSize),
                                    SizedBox(height: 6),
                                    SkeletonBox(width: 100, height: 13),
                                  ],
                                ),
                              ),
                              SizedBox(width: 12),
                              SkeletonBox(width: 32, height: 18, radius: 9),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Mirrors `SettingsSection`'s own (private) layout constants — kept in sync
// by hand since those aren't exported; the skeleton only needs to match
// dimensions, not import the section's rendering itself.
const double _titleFontSize = 13;
const double _titleGapBelow = 10;
const double _cardGapBelow = 22;
const double _rowPaddingH = 16;
const double _rowPaddingV = 15;
const double _rowGap = 12;
const double _rowIconSize = 20;
const double _rowLabelFontSize = 15;

/// «الشكل» — the text-size setting (F11-T05).
///
/// Reads the app-scoped [TextSizeCubit] directly rather than routing through
/// [SettingsCubit]: the text size is an app-wide concern that feeds
/// [MediaQuery.textScaler] at the root, not a settings-screen-only flag.
class _DisplaySection extends StatelessWidget {
  const _DisplaySection();

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;

    return BlocBuilder<TextSizeCubit, TextSize>(
      builder: (context, textSize) => SettingsSection(
        title: strings.settingsDisplaySection,
        rows: [
          SettingsValueRow(
            glyph: StrokeGlyph.textSize,
            label: strings.settingsTextSizeLabel,
            value: _textSizeName(textSize, strings),
            onTap: () => _showTextSizePicker(context, textSize),
          ),
        ],
      ),
    );
  }
}

/// The display name for the current [textSize].
String _textSizeName(TextSize textSize, AppStrings strings) =>
    switch (textSize) {
      TextSize.normal => strings.settingsTextSizeNormal,
      TextSize.large => strings.settingsTextSizeLarge,
      TextSize.veryLarge => strings.settingsTextSizeVeryLarge,
    };

// ---------------------------------------------------------------------------
// Text-size picker sheet (F11-T05)
// ---------------------------------------------------------------------------

void _showTextSizePicker(BuildContext context, TextSize current) {
  final textSizeCubit = context.read<TextSizeCubit>();

  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * _sheetMaxHeightShare,
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(_sheetRadius)),
    ),
    backgroundColor: AppColors.of(context).card,
    builder: (sheetContext) => _TextSizeSheet(
      current: current,
      onSelected: (size) {
        textSizeCubit.setTextSize(size);
        Navigator.of(sheetContext).pop();
      },
    ),
  );
}

class _TextSizeSheet extends StatelessWidget {
  const _TextSizeSheet({required this.current, required this.onSelected});

  final TextSize current;
  final ValueChanged<TextSize> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          _sheetPaddingH,
          _sheetPaddingTop,
          _sheetPaddingH,
          _sheetPaddingBottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                strings.settingsTextSizeLabel,
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: AppTypography.bold,
                  color: colors.ink,
                ),
              ),
            ),
            const SizedBox(height: _sheetTitleGap),
            _TextSizeOption(
              title: strings.settingsTextSizeNormal,
              description: strings.settingsTextSizeNormalDescription,
              selected: current == TextSize.normal,
              onTap: () => onSelected(TextSize.normal),
            ),
            const SizedBox(height: _optionGap),
            _TextSizeOption(
              title: strings.settingsTextSizeLarge,
              description: strings.settingsTextSizeLargeDescription,
              selected: current == TextSize.large,
              onTap: () => onSelected(TextSize.large),
            ),
            const SizedBox(height: _optionGap),
            _TextSizeOption(
              title: strings.settingsTextSizeVeryLarge,
              description: strings.settingsTextSizeVeryLargeDescription,
              selected: current == TextSize.veryLarge,
              onTap: () => onSelected(TextSize.veryLarge),
            ),
          ],
        ),
      ),
    );
  }
}

class _TextSizeOption extends StatelessWidget {
  const _TextSizeOption({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    // Selection is otherwise conveyed only by border color/weight (the
    // `_Radio` dot) — invisible to a screen reader without this (F12-T01).
    return Semantics(
      button: true,
      selected: selected,
      label: '$title. $description',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.md),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(
                color: selected ? colors.brandPrimary : colors.surfaceAlt,
                width: selected ? 2 : 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _optionPaddingH,
                vertical: _optionPaddingV,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: AppTypography.semiBold,
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          style: AppTypography.caption.copyWith(
                            fontSize: 13,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _Radio(selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeleteSection extends StatelessWidget {
  const _DeleteSection();

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;

    return SettingsSection(
      rows: [
        SettingsActionRow(
          glyph: StrokeGlyph.trash,
          label: strings.settingsDeleteAllAppDataLabel,
          destructive: true,
          onTap: () => _deleteAllAppData(context, strings),
        ),
      ],
    );
  }

  /// «حذف كل بيانات التطبيق» (F11-T11).
  Future<void> _deleteAllAppData(
    BuildContext context,
    AppStrings strings,
  ) async {
    final confirmed = await showDestructiveConfirmSheet(
      context,
      title: strings.settingsDeleteAllAppDataConfirmTitle,
      message: strings.settingsDeleteAllAppDataConfirmMessage,
      confirmLabel: strings.settingsDeleteAllConfirmAction,
      cancelLabel: strings.actionCancel,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await context.read<SettingsCubit>().deleteAllAppData();
    if (ok && context.mounted) {
      // Every setting SettingsCubit doesn't own also reverted — re-sync the
      // app-scoped cubits that drive them (F11-T11).
      await context.read<TextSizeCubit>().load();
      if (!context.mounted) return;
      await context.read<ReadingSpeedCubit>().load();
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? strings.settingsDeleteAllAppDataSuccess
                : strings.settingsDeleteAllAppDataError,
          ),
        ),
      );
  }
}

// ---------------------------------------------------------------------------
// Option-sheet layout
// ---------------------------------------------------------------------------

const double _sheetRadius = 20;
const double _sheetPaddingH = 20;
const double _sheetPaddingTop = 24;
const double _sheetPaddingBottom = 32;
const double _sheetTitleGap = 16;
const double _sheetMaxHeightShare = 0.88;
const double _optionGap = 12;
const double _optionPaddingH = 16;
const double _optionPaddingV = 14;
const double _radioSize = 20;

/// A teal filled circle or an empty ring — no Material [Radio] dependency,
/// matching the design's own radio mark.
class _Radio extends StatelessWidget {
  const _Radio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      width: _radioSize,
      height: _radioSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? colors.brandPrimary : colors.textMuted,
          width: 2,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: _radioSize - 8,
                height: _radioSize - 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.brandPrimary,
                ),
              ),
            )
          : null,
    );
  }
}

class _AudioSection extends StatelessWidget {
  const _AudioSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) => switch (state) {
        SettingsLoading() => const _SettingsSectionSkeleton(rowCount: 3),
        SettingsReady(:final narratorVoice, :final previewingVoice) =>
          BlocBuilder<ReadingSpeedCubit, ReadingSpeed>(
            builder: (context, speed) => VoiceAndSpeedSection(
              chosenVoice: narratorVoice,
              previewingVoice: previewingVoice,
              speed: speed,
              onChooseVoice: context.read<SettingsCubit>().chooseNarratorVoice,
              onPreview: (voice) => _previewVoice(context, voice),
              onStopPreview: context.read<SettingsCubit>().stopVoicePreview,
              onChooseSpeed: context.read<ReadingSpeedCubit>().choose,
            ),
          ),
      },
    );
  }
}

class _NotificationsOffSection extends StatefulWidget {
  const _NotificationsOffSection();

  @override
  State<_NotificationsOffSection> createState() =>
      _NotificationsOffSectionState();
}

class _NotificationsOffSectionState extends State<_NotificationsOffSection> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _checkNotifications();
    _lifecycleListener = AppLifecycleListener(onResume: _checkNotifications);
  }

  void _checkNotifications() =>
      unawaited(context.read<SettingsCubit>().refreshNotifications());

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SettingsCubit, SettingsState, bool>(
      selector: (state) => state is SettingsReady && state.notificationsAreOff,
      builder: (context, notificationsAreOff) => notificationsAreOff
          ? NotificationsOffRow(
              onTap: context.read<SettingsCubit>().openNotificationSettings,
            )
          : const SizedBox.shrink(),
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({this.onOpenPrivacyPolicy});

  final VoidCallback? onOpenPrivacyPolicy;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;

    // F27-T20: two of the rows below leave the app, and on a device with
    // nothing to open them nothing happens at all. The listener is what
    // turns that into a sentence instead of a tap that looks ignored
    // (CLAUDE.md §A3: no silent failures).
    return BlocListener<LegalLinksCubit, LegalLinksState>(
      listener: (context, linkState) {
        if (linkState is! LegalLinkUnavailable) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(switch (linkState.link) {
                LegalLink.support => strings.legalSupportOpenFailed(
                  supportWhatsAppNumber,
                ),
                LegalLink.storePage => strings.updateStoreOpenFailed,
                LegalLink.privacyPolicy ||
                LegalLink.termsOfUse => strings.legalPageOpenFailed,
              }),
            ),
          );
      },
      child: SettingsSection(
        title: strings.settingsAboutSection,
        rows: [
          const _SupportRow(),
          SettingsNavRow(
            label: strings.settingsPrivacyPolicyLabel,
            onTap: onOpenPrivacyPolicy,
          ),
          SettingsNavRow(
            label: strings.settingsTermsOfUseLabel,
            onTap: () =>
                context.read<LegalLinksCubit>().open(LegalLink.termsOfUse),
          ),
        ],
      ),
    );
  }
}

class _SupportRow extends StatelessWidget {
  const _SupportRow();

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;

    return BlocSelector<SettingsCubit, SettingsState, String?>(
      selector: _appVersionOf,
      builder: (context, appVersion) => SettingsNavRow(
        label: strings.settingsSupportLabel,
        onTap: appVersion == null
            ? null
            : () => context.read<LegalLinksCubit>().open(
                LegalLink.support,
                message: strings.supportWhatsAppMessage(appVersion),
              ),
      ),
    );
  }
}

String? _appVersionOf(SettingsState state) =>
    state is SettingsReady ? state.appVersion : null;

class _VersionLine extends StatelessWidget {
  const _VersionLine();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SettingsCubit, SettingsState, String?>(
      selector: _appVersionOf,
      builder: (context, appVersion) => appVersion == null
          ? const SizedBox.shrink()
          : Text(
              context.strings.settingsVersionLabel(appVersion),
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                fontSize: 12.5,
                fontWeight: AppTypography.semiBold,
                color: AppColors.of(context).textMuted,
              ),
            ),
    );
  }
}

Future<void> _previewVoice(BuildContext context, NarratorVoice voice) async {
  final played = await context.read<SettingsCubit>().previewVoice(voice);
  if (played || !context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(context.strings.settingsAudioPreviewFailedFeedback),
      ),
    );
}
