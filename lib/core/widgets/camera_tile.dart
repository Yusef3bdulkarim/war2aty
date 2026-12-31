import 'package:flutter/material.dart';

import '../icons/stroke_icon.dart';
import '../theme/app_colors.dart';

const double kCameraTileSize = 112;
const double kCameraTileRadius = 34;
const double kCameraTileIcon = 58;
const double kCameraTileIconStroke = 1.7;

class CameraTile extends StatelessWidget {
  const CameraTile({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      width: kCameraTileSize,
      height: kCameraTileSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.brandPrimary,
        borderRadius: BorderRadius.circular(kCameraTileRadius),
      ),
      child: StrokeIcon(
        StrokeGlyph.camera,
        color: colors.onBrand,
        size: kCameraTileIcon,
        strokeWidth: kCameraTileIconStroke,
      ),
    );
  }
}
