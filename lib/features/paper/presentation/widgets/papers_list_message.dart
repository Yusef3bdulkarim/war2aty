import 'package:flutter/material.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

const double _iconCircle = 88;
const double _iconSize = 40;

class PapersListMessage extends StatelessWidget {
  const PapersListMessage({
    required this.glyph,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    this.message,
    super.key,
  });

  final StrokeGlyph glyph;
  final String title;
  final String? message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final message = this.message;

    return Column(
      children: [
        Container(
          width: _iconCircle,
          height: _iconCircle,
          decoration: BoxDecoration(
            color: colors.surfaceTealAlt,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: StrokeIcon(
              glyph,
              color: colors.brandPrimary,
              size: _iconSize,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTypography.titleLarge.copyWith(color: colors.ink),
        ),
        if (message != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          onPressed: onAction,
          style: FilledButton.styleFrom(
            backgroundColor: colors.brandPrimary,
            foregroundColor: colors.onBrand,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxl,
              vertical: 14,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            textStyle: AppTypography.labelLarge,
          ),
          child: Text(actionLabel),
        ),
      ],
    );
  }
}
