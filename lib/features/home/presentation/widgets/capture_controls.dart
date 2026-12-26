import 'package:flutter/material.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import 'shutter_button.dart';

const double _gallerySize = 64;
const double _galleryBorder = 5;
const double _galleryOverhang = 6;

class CaptureControls extends StatelessWidget {
  const CaptureControls({
    required this.isPulsing,
    required this.onScan,
    required this.onPickImage,
    super.key,
  });

  final bool isPulsing;
  final VoidCallback onScan;
  final VoidCallback onPickImage;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: shutterSize + _galleryOverhang * 2,
      height: shutterSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Center(
            child: ShutterButton(isPulsing: isPulsing, onPressed: onScan),
          ),
          PositionedDirectional(
            end: 0,
            bottom: _galleryOverhang,
            child: _GalleryButton(onPressed: onPickImage),
          ),
        ],
      ),
    );
  }
}

class _GalleryButton extends StatelessWidget {
  const _GalleryButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Semantics(
      button: true,
      label: context.strings.homePickImage,
      onTap: onPressed,
      excludeSemantics: true,
      child: Container(
        width: _gallerySize,
        height: _gallerySize,
        padding: const EdgeInsets.all(_galleryBorder),
        decoration: BoxDecoration(
          color: colors.surface,
          shape: BoxShape.circle,
        ),
        child: Material(
          color: colors.accentBlue,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Center(
              child: StrokeIcon(
                StrokeGlyph.gallery,
                color: colors.onBrand,
                size: 26,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
