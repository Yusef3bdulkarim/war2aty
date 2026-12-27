import 'package:flutter/material.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/forward_chevron.dart';
import 'home_card.dart';

const double _tileSize = 46;
const double _tileRadius = 15;

class GalleryRow extends StatelessWidget {
  const GalleryRow({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final label = context.strings.homePickImage;

    return Semantics(
      button: true,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: HomeCard(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: _tileSize,
                height: _tileSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.accentBlueTint,
                  borderRadius: BorderRadius.circular(_tileRadius),
                ),
                child: StrokeIcon(
                  StrokeGlyph.gallery,
                  color: colors.accentBlue,
                  strokeWidth: 1.9,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.labelLarge.copyWith(
                    fontSize: 16,
                    fontWeight: AppTypography.bold,
                    color: colors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ForwardChevron(
                color: colors.brandPrimary,
                size: 20,
                strokeWidth: 2.2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
