import 'package:flutter/material.dart';

import '../icons/stroke_icon.dart';
import '../theme/app_colors.dart';
import '../theme/app_radii.dart';
import '../theme/app_shadows.dart';
import '../theme/app_typography.dart';
import 'forward_chevron.dart';

// From `Waraqti.dc.html` → the settings screen's card sections (`الخصوصية`
// and every section after it). One shared shape for all of them.
const double _titleFontSize = 13;
const double _titleGapBelow = 10;
const double _cardGapBelow = 22;
const double _rowPaddingH = 16;
const double _rowPaddingV = 15;
const double _rowGap = 12;
const double _rowIconSize = 20;
const double _rowLabelFontSize = 15;

/// A titled card of settings rows (F11-T02 onward) — «الخصوصية» and every
/// section that follows it on the settings screen.
///
/// Rows are separated by the design's hairline; the last one gets none, which
/// this draws automatically rather than asking every caller to remember it.
class SettingsSection extends StatelessWidget {
  const SettingsSection({required this.rows, this.title, super.key});

  final String? title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final title?) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: AppTypography.caption.copyWith(
                  fontSize: _titleFontSize,
                  fontWeight: AppTypography.extraBold,
                  color: colors.textMuted,
                ),
              ),
            ),
          ),
          const SizedBox(height: _titleGapBelow),
        ],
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
                for (var i = 0; i < rows.length; i++)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: i == rows.length - 1
                          ? null
                          : Border(
                              bottom: BorderSide(color: colors.surfaceAlt),
                            ),
                    ),
                    child: rows[i],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: _cardGapBelow),
      ],
    );
  }
}

/// One row: a leading icon, a label, the current value as a subtitle, and a
/// trailing chevron. Tapping it opens a picker or navigates.
class SettingsValueRow extends StatelessWidget {
  const SettingsValueRow({
    required this.glyph,
    required this.label,
    required this.value,
    required this.onTap,
    this.description,
    super.key,
  });

  final StrokeGlyph glyph;
  final String label;

  /// The human-readable label of the current selection (e.g. «تحليل ذكي»).
  final String value;

  final VoidCallback? onTap;

  /// An optional explanatory line under [label], above [value] — e.g. «صوت
  /// القراءة»'s «الأصوات المتاحة حسب إعدادات الموبايل.» (F11-T07). Every
  /// other row has none.
  final String? description;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    // Material(transparency) provides the required Material ancestor
    // that InkWell checks at build time.
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: _rowPaddingH,
            vertical: _rowPaddingV,
          ),
          child: Row(
            children: [
              StrokeIcon(glyph, color: colors.brandPrimary, size: _rowIconSize),
              const SizedBox(width: _rowGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: _rowLabelFontSize,
                        fontWeight: AppTypography.semiBold,
                        color: colors.ink,
                      ),
                    ),
                    if (description case final description?) ...[
                      const SizedBox(height: 2),
                      Text(
                        description,
                        style: AppTypography.caption.copyWith(
                          fontSize: 13,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: AppTypography.caption.copyWith(
                        fontSize: 13,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              ForwardChevron(color: colors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// One row: a leading icon and a label styled as a link, with no trailing
/// value or chevron — a plain action, e.g. «تجربة الصوت» (F11-T07).
///
/// [destructive] swaps the icon/label to [AppColors.error] — the settings'
/// delete-all rows (F11-T11), e.g. «حذف كل المستندات». Off by default so
/// every existing action row is unaffected.
class SettingsActionRow extends StatelessWidget {
  const SettingsActionRow({
    required this.glyph,
    required this.label,
    required this.onTap,
    this.destructive = false,
    super.key,
  });

  final StrokeGlyph glyph;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = destructive ? colors.error : colors.brandPrimary;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: _rowPaddingH,
            vertical: _rowPaddingV,
          ),
          child: Row(
            children: [
              StrokeIcon(glyph, color: color, size: _rowIconSize),
              const SizedBox(width: _rowGap),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.bodyMedium.copyWith(
                    fontSize: _rowLabelFontSize,
                    fontWeight: AppTypography.semiBold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One row: an ink-colored label with a trailing chevron, no leading icon and
/// no value — the rows of «عن التطبيق».
class SettingsNavRow extends StatelessWidget {
  const SettingsNavRow({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: _rowPaddingH,
            vertical: _rowPaddingV,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.bodyMedium.copyWith(
                    fontSize: _rowLabelFontSize,
                    fontWeight: AppTypography.semiBold,
                    color: colors.ink,
                  ),
                ),
              ),
              ForwardChevron(color: colors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
