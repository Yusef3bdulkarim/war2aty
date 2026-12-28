import 'dart:math' as math;
import 'dart:ui';

import '../../../../../core/theme/app_colors.dart';
import '../film_brush.dart';
import '../film_motion.dart';
import '../film_picture.dart';

const Offset _still = Offset(40, 200);
const Rect _paper = Rect.fromLTWH(85, 214.5, 190, 250);
const Rect _bars = Rect.fromLTWH(144, 515.5, 36, 22);
const Rect _dots = Rect.fromLTWH(157, 603.5, 46, 10);
const double _barStep = 8;
const double _dotStep = 18;

void paintWaitingPage(FilmBrush brush, double since, AppColors colors) {
  brush.picture(FilmPicture.waiting, _still);
  _paintScanLine(brush, since, colors.mint);
  for (var bar = 0; bar < 5; bar++) {
    final height =
        _bars.height * (0.35 + 0.65 * triangleWave(since + bar * 0.15));
    brush.box(
      Rect.fromCenter(
        center: Offset(_bars.right - 2 - bar * _barStep, _bars.center.dy),
        width: 4,
        height: height,
      ),
      colors.brandPrimary,
      radius: 2,
    );
  }
  for (var dot = 0; dot < 3; dot++) {
    final glow = triangleWave(since / 1.2 + dot / 6);
    brush.canvas.drawCircle(
      Offset(_dots.right - 5 - dot * _dotStep, _dots.center.dy),
      5,
      Paint()
        ..color = colors.brandPrimary.withValues(alpha: 0.25 + 0.75 * glow),
    );
  }
}

void _paintScanLine(FilmBrush brush, double since, Color color) {
  final depth = 0.06 + 0.84 * math.sin(math.pi * (since / 2.6 % 1));
  brush.box(
    Rect.fromLTWH(
      _paper.left - 10,
      _paper.top + _paper.height * depth,
      _paper.width + 20,
      4,
    ),
    color,
    radius: 2,
  );
}
