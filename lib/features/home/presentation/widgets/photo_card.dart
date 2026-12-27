import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/clock_chip.dart';
import 'home_card.dart';
import 'letter_sheet.dart';

const double _deskHeight = 244;
const double _letterSide = 38;
const double _letterTop = 26;
const double _letterOverhang = 40;
const double _letterTilt = -2 * math.pi / 180;
const double _frameSide = 24;
const double _frameTop = 12;
const double _frameHeight = 220;
const double _frameArm = 26;
const double _frameRadius = 12;
const double _frameStroke = 4;
const double _cameraSize = 112;
const double _cameraRadius = 34;
const double _cameraRim = 6;
const double _cameraOverDesk = 62;
const double _cameraIcon = 58;

class PhotoCard extends StatelessWidget {
  const PhotoCard({
    required this.onPressed,
    required this.lastPapersLeft,
    super.key,
  });

  final VoidCallback onPressed;
  final int? lastPapersLeft;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;
    final left = lastPapersLeft;
    final line = left == null
        ? strings.homeScanSubtitle
        : strings.homeLastPapersLeft(left);

    return Semantics(
      button: true,
      label: '${strings.homeScanTitle}، $line',
      onTap: onPressed,
      excludeSemantics: true,
      child: HomeCard(
        onTap: onPressed,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            const SizedBox(
              width: double.infinity,
              height: _deskHeight,
              child: _Desk(),
            ),
            Padding(
              padding: const EdgeInsets.only(
                top: _deskHeight - _cameraOverDesk - _cameraRim,
                left: 16,
                right: 16,
                bottom: 16,
              ),
              child: Column(
                children: [
                  const _CameraTile(),
                  const SizedBox(height: 2),
                  Text(
                    strings.homeScanTitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.titleLarge.copyWith(
                      fontSize: 22,
                      height: 1.5,
                      fontWeight: AppTypography.extraBold,
                      color: colors.ink,
                    ),
                  ),
                  if (left == null)
                    Text(
                      line,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(
                        height: 1.6,
                        fontWeight: AppTypography.medium,
                        color: colors.textSecondary,
                      ),
                    )
                  else
                    ClockChip(line),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Desk extends StatelessWidget {
  const _Desk();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ColoredBox(
      color: colors.photoDesk,
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(
              top: _letterTop,
              left: _letterSide,
              right: _letterSide,
              bottom: -_letterOverhang,
              child: Transform.rotate(
                angle: _letterTilt,
                child: const LetterSheet(),
              ),
            ),
            Positioned(
              top: _frameTop,
              left: _frameSide,
              right: _frameSide,
              height: _frameHeight,
              child: CustomPaint(painter: _FramePainter(colors.brandPrimary)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraTile extends StatelessWidget {
  const _CameraTile();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(_cameraRadius + _cameraRim),
      ),
      child: Padding(
        padding: const EdgeInsets.all(_cameraRim),
        child: Container(
          width: _cameraSize,
          height: _cameraSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.brandPrimary,
            borderRadius: BorderRadius.circular(_cameraRadius),
          ),
          child: StrokeIcon(
            StrokeGlyph.camera,
            color: colors.onBrand,
            size: _cameraIcon,
            strokeWidth: 1.7,
          ),
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _frameStroke
      ..strokeCap = StrokeCap.round;
    final corner = Path()
      ..moveTo(0, _frameArm)
      ..lineTo(0, _frameRadius)
      ..arcToPoint(
        const Offset(_frameRadius, 0),
        radius: const Radius.circular(_frameRadius),
      )
      ..lineTo(_frameArm, 0);

    for (final (x, y) in const [(1, 1), (-1, 1), (1, -1), (-1, -1)]) {
      canvas
        ..save()
        ..translate(x > 0 ? 0 : size.width, y > 0 ? 0 : size.height)
        ..scale(x.toDouble(), y.toDouble())
        ..drawPath(corner, pen)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) => oldDelegate.color != color;
}
