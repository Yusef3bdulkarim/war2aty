import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';

const double _badgeSize = 88;

class PauseSurface extends StatelessWidget {
  const PauseSurface({required this.isPaused, required this.onTap, super.key});

  final bool isPaused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;

    return Semantics(
      button: true,
      label: isPaused ? strings.videoResume : strings.videoPause,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: isPaused
            ? ColoredBox(
                color: colors.ink.withValues(alpha: 0.45),
                child: Center(
                  child: Container(
                    width: _badgeSize,
                    height: _badgeSize,
                    decoration: BoxDecoration(
                      color: colors.brandPrimary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 52,
                      color: colors.onBrand,
                    ),
                  ),
                ),
              )
            : const SizedBox.expand(),
      ),
    );
  }
}
