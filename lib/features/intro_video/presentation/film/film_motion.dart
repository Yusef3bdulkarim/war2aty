import 'dart:math' as math;
import 'dart:ui';

double unit(double value) => value.clamp(0.0, 1.0);

double easeOut(double value) => 1 - math.pow(1 - unit(value), 3).toDouble();

double easeInOut(double value) {
  final x = unit(value);
  return x < 0.5 ? 4 * x * x * x : 1 - math.pow(2 - 2 * x, 3) / 2;
}

double easeOutBounce(double value) {
  const overshoot = 1.55;
  final x = unit(value) - 1;
  return 1 + (overshoot + 1) * x * x * x + overshoot * x * x;
}

double triangleWave(double turns) {
  final phase = turns % 1;
  return phase < 0.5 ? phase * 2 : (1 - phase) * 2;
}

Rect rectBetween(Rect from, Rect to, double progress) =>
    Rect.lerp(from, to, progress)!;
