import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import 'home_card.dart';
import 'letter_sheet.dart';

const Size _pictureSize = Size(118, 88);
const double _playTile = 46;
const double _playRadius = 15;

class HowToCard extends StatelessWidget {
  const HowToCard({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;

    return Semantics(
      button: true,
      label: '${strings.homeHowToTitle}، ${strings.homeHowToSubtitle}',
      excludeSemantics: true,
      onTap: onPressed,
      child: HomeCard(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const _Picture(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.homeHowToTitle,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 18,
                        height: 1.4,
                        fontWeight: AppTypography.extraBold,
                        color: colors.ink,
                      ),
                    ),
                    Text(
                      strings.homeHowToSubtitle,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 14,
                        height: 1.5,
                        fontWeight: AppTypography.medium,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Picture extends StatelessWidget {
  const _Picture();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: Container(
        width: _pictureSize.width,
        height: _pictureSize.height,
        color: colors.photoDesk,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Positioned(
              top: 12,
              left: 14,
              right: 14,
              bottom: -20,
              child: LetterSheet(),
            ),
            Container(
              width: _playTile,
              height: _playTile,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.brandPrimary,
                borderRadius: BorderRadius.circular(_playRadius),
              ),
              child: Icon(
                Icons.play_arrow_rounded,
                size: 26,
                color: colors.onBrand,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
