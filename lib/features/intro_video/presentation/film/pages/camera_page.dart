import 'dart:math' as math;
import 'dart:ui';

import '../film_brush.dart';
import '../film_picture.dart';

const Color cameraBackdrop = Color(0xFF181C20);
const Rect _feed = Rect.fromLTWH(0, 92, 360, 708);
const Offset _dock = Offset(40, 640);
const double _settlesAfter = 2.614;

void paintCameraPage(FilmBrush brush, double since) {
  brush.within(
    Rect.fromLTRB(brush.screen.left, _feed.top, brush.screen.right, 800),
    () => _paintHeldFeed(brush, since / _settlesAfter),
  );
  brush.picture(FilmPicture.cameraBar, Offset.zero);
  brush.picture(FilmPicture.cameraDock, _dock);
}

void _paintHeldFeed(FilmBrush brush, double t) {
  final unsettled = math.pow((1 - t).clamp(0.0, 1.0), 1.6).toDouble();
  final canvas = brush.canvas..save();
  canvas
    ..translate(
      _feed.center.dx +
          34 * math.sin(t * 5 + 1) * unsettled +
          2 * math.sin(t * 9),
      _feed.center.dy + 90 * unsettled + 2.5 * math.sin(t * 7 + 1),
    )
    ..rotate(0.05 * unsettled * math.cos(t * 4) + 0.003 * math.sin(t * 6))
    ..scale(1.12 + 0.1 * unsettled)
    ..translate(-_feed.center.dx, -_feed.center.dy);
  brush.pictureIn(FilmPicture.cameraFeed, _feed);
  canvas.restore();
}
