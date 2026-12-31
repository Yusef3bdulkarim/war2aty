import 'dart:math' as math;
import 'dart:ui';

import 'film_brush.dart';
import 'film_motion.dart';

const Color _light = Color(0xFFFFFFFF);
const Color _dark = Color(0xFF0A282E);
const double _lead = 0.06;
const double _length = 0.5;

class FilmPress {
  const FilmPress.light(
    this.at,
    this.rect, {
    required this.radius,
    required this.strength,
  }) : color = _light;

  const FilmPress.dark(
    this.at,
    this.rect, {
    required this.radius,
    required this.strength,
  }) : color = _dark;

  final double at;
  final Rect rect;
  final double radius;
  final double strength;
  final Color color;

  void paint(FilmBrush brush, double time) {
    final since = time - at;
    if (since < -_lead || since > _length) return;
    final depth =
        unit((since + _lead) / 0.1) * (1 - easeOut((since - 0.2) / 0.3));
    final ripple = rect.longestSide * 0.72 * easeOut((since + _lead) / 0.3);
    brush.within(rect, radius: math.min(radius, rect.shortestSide / 2), () {
      brush.box(rect, color.withValues(alpha: strength * 0.55 * depth));
      brush.canvas.drawCircle(
        rect.center,
        ripple,
        Paint()..color = color.withValues(alpha: strength * depth),
      );
    });
  }
}
