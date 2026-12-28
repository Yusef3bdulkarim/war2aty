import 'dart:ui';

import 'film_brush.dart';
import 'film_motion.dart';
import 'film_picture.dart';

const Color _black = Color(0xFF000000);
const Color _cropBackdrop = Color(0xFF1D2124);
const double _edgeShadow = 20;
const Rect _photoTaken = Rect.fromLTWH(-21.6, 177.2, 403.2, 537.6);
const Rect _photoLanded = Rect.fromLTWH(24, 168, 312, 416);

typedef FilmTurnPainter =
    void Function(
      FilmBrush brush,
      double since,
      VoidCallback before,
      VoidCallback after,
    );

enum FilmTurn {
  none(0, _cut),
  forward(0.46, _pushForward),
  photoLanding(0.55, _landPhoto);

  const FilmTurn(this.length, this.paint);

  final double length;
  final FilmTurnPainter paint;
}

void _cut(
  FilmBrush brush,
  double since,
  VoidCallback before,
  VoidCallback after,
) => after();

void _pushForward(
  FilmBrush brush,
  double since,
  VoidCallback before,
  VoidCallback after,
) {
  final screen = brush.screen;
  final travelled = easeInOut(since / FilmTurn.forward.length) * screen.width;
  brush.moved(Offset(travelled, 0), before);
  brush.moved(Offset(travelled - screen.width, 0), after);
  final edge = screen.left + travelled;
  _paintEdgeShadow(brush, Offset(edge, 0), Offset(edge + _edgeShadow, 0));
}

void _paintEdgeShadow(FilmBrush brush, Offset edge, Offset end) {
  brush.canvas.drawRect(
    Rect.fromLTRB(
      edge.dx < end.dx ? edge.dx : end.dx,
      brush.screen.top,
      edge.dx < end.dx ? end.dx : edge.dx,
      brush.screen.bottom,
    ),
    Paint()
      ..shader = Gradient.linear(
        edge,
        end,
        [
          _black.withValues(alpha: 0.235),
          _black.withValues(alpha: 0.059),
          _black.withValues(alpha: 0),
        ],
        const [0, 0.5, 1],
      ),
  );
}

void _landPhoto(
  FilmBrush brush,
  double since,
  VoidCallback before,
  VoidCallback after,
) {
  before();
  brush.faded(easeOut(since / 0.25), after);
  if (since > 0.08) {
    brush.box(
      Rect.fromLTRB(brush.screen.left, 160, brush.screen.right, 590),
      _cropBackdrop,
    );
  }
  final photo = rectBetween(
    _photoTaken,
    _photoLanded,
    easeInOut(since / FilmTurn.photoLanding.length),
  );
  brush.shadow(
    photo.translate(0, 5),
    color: _black.withValues(alpha: 0.55),
    blur: 10,
  );
  brush.pictureIn(FilmPicture.letterPhoto, photo);
}
