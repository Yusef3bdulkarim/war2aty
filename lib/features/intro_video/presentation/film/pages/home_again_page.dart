import 'dart:math' as math;
import 'dart:ui';

import '../film_brush.dart';
import '../film_moments.dart';
import '../film_picture.dart';

const Rect howToButton = Rect.fromLTWH(20, 34, 130, 44);
const double howToButtonRadius = 16;
const double _pulseLength = 0.6;
const double _pulseEvery = 0.75;

void paintHomeAgainPage(FilmBrush brush, double time, Color surface) {
  brush.picture(FilmPicture.homeAfter, Offset.zero);
  for (var pulse = 0; pulse < 2; pulse++) {
    final passed =
        (time - FilmMoments.howToPulses - pulse * _pulseEvery) / _pulseLength;
    if (passed <= 0 || passed >= 1) continue;
    brush.box(howToButton.inflate(1), surface);
    brush.scaled(
      1 + 0.1 * math.sin(math.pi * passed),
      howToButton.center,
      () => brush.within(howToButton, radius: howToButtonRadius, () {
        brush.partOf(FilmPicture.homeAfter, howToButton, howToButton);
      }),
    );
  }
}
