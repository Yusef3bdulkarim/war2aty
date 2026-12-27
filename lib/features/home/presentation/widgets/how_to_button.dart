import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';

const double _minHeight = 44;

class HowToButton extends StatelessWidget {
  const HowToButton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final label = context.strings.homeHowToTitle;

    return Semantics(
      button: true,
      enabled: false,
      label: label,
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
        decoration: BoxDecoration(
          color: colors.surfaceTealAlt,
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.play_arrow_rounded, size: 26, color: colors.brandDeep),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: AppTypography.labelLarge.copyWith(
                  fontSize: 15,
                  fontWeight: AppTypography.bold,
                  color: colors.brandDeep,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
