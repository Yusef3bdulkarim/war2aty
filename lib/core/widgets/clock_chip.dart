import 'package:flutter/material.dart';

import '../icons/stroke_icon.dart';
import '../theme/app_colors.dart';
import '../theme/app_radii.dart';
import '../theme/app_typography.dart';

class ClockChip extends StatelessWidget {
  const ClockChip(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.warningTint,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StrokeIcon(StrokeGlyph.clock, color: colors.warningInk, size: 15),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: AppTypography.labelMedium.copyWith(
                  fontSize: 13,
                  fontWeight: AppTypography.extraBold,
                  color: colors.warningInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
