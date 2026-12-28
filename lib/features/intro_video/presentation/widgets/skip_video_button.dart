import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

const double _touchHeight = 48;
const double _pillHeight = 28;

class SkipVideoButton extends StatelessWidget {
  const SkipVideoButton({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Semantics(
      button: true,
      label: strings.videoSkip,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _touchHeight),
          child: Align(
            alignment: Alignment.topCenter,
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(minHeight: _pillHeight),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              decoration: BoxDecoration(
                color: colors.brandDeep,
                borderRadius: BorderRadius.circular(_pillHeight),
                border: Border.all(
                  color: colors.onBrand.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    strings.videoSkipShort,
                    style: AppTypography.labelLarge.copyWith(
                      fontSize: 14,
                      fontWeight: AppTypography.bold,
                      color: colors.onBrand,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Transform.flip(
                    flipX: isRtl,
                    child: Icon(
                      Icons.keyboard_double_arrow_right_rounded,
                      size: 18,
                      color: colors.onBrand,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
