import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';

const double _size = 44;

class PaperHelpButton extends StatelessWidget {
  const PaperHelpButton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Semantics(
      button: true,
      enabled: false,
      label: context.strings.paperHelpLabel,
      child: Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(
          color: colors.surfaceTeal,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.help_outline_rounded,
          color: colors.brandPrimary,
          size: 22,
        ),
      ),
    );
  }
}
