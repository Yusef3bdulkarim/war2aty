import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';

class PapersListHeader extends StatelessWidget {
  const PapersListHeader({required this.count, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 6,
      children: [
        Semantics(
          header: true,
          child: Text(
            strings.navDocuments,
            style: AppTypography.headlineLarge.copyWith(color: colors.ink),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceTealAlt,
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            child: Text(
              strings.papersCount(count),
              style: AppTypography.labelMedium.copyWith(
                fontWeight: AppTypography.bold,
                color: colors.brandDeep,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
