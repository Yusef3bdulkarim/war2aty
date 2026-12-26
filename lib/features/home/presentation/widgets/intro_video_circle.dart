import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';

const double _size = 76;
const double _ringWidth = 3;
const double _ringGap = 3;
const double _playSize = 36;

class IntroVideoCircle extends StatelessWidget {
  const IntroVideoCircle({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Semantics(
      button: true,
      enabled: false,
      label: context.strings.homeIntroVideoLabel,
      child: Container(
        width: _size,
        height: _size,
        padding: const EdgeInsets.all(_ringGap),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: colors.mint, width: _ringWidth),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.surfaceTealAlt,
          ),
          child: Center(
            child: Container(
              width: _playSize,
              height: _playSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.brandPrimary,
              ),
              child: Icon(
                Icons.play_arrow_rounded,
                color: colors.onBrand,
                size: 24,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
