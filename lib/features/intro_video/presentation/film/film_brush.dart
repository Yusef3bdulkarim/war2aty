import 'dart:ui';

import 'film_picture.dart';
import 'film_reel.dart';

const Size filmSize = Size(360, 800);

class FilmBrush {
  FilmBrush(this.canvas, this._reel, this.screen);

  final Canvas canvas;
  final FilmReel _reel;
  final Rect screen;

  void picture(FilmPicture picture, Offset at) =>
      pictureIn(picture, at & picture.size);

  void pictureIn(FilmPicture picture, Rect target) =>
      partOf(picture, Offset.zero & picture.size, target);

  void partOf(FilmPicture picture, Rect part, Rect target) {
    final image = _reel[picture];
    if (image == null) return;
    final scaleX = image.width / picture.size.width;
    final scaleY = image.height / picture.size.height;
    canvas.drawImageRect(
      image,
      Rect.fromLTRB(
        part.left * scaleX,
        part.top * scaleY,
        part.right * scaleX,
        part.bottom * scaleY,
      ),
      target,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  void box(Rect rect, Color color, {double radius = 0}) => canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(radius)),
    Paint()..color = color,
  );

  void shadow(
    Rect rect, {
    required Color color,
    required double blur,
    double radius = 0,
  }) => canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(radius)),
    Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
  );

  void within(Rect rect, VoidCallback paint, {double radius = 0}) {
    canvas.save();
    if (radius == 0) {
      canvas.clipRect(rect);
    } else {
      canvas.clipRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    }
    paint();
    canvas.restore();
  }

  void moved(Offset by, VoidCallback paint) {
    canvas.save();
    canvas.translate(by.dx, by.dy);
    paint();
    canvas.restore();
  }

  void scaled(double scale, Offset around, VoidCallback paint) {
    canvas.save();
    canvas.translate(around.dx, around.dy);
    canvas.scale(scale);
    canvas.translate(-around.dx, -around.dy);
    paint();
    canvas.restore();
  }

  void faded(double opacity, VoidCallback paint) {
    if (opacity <= 0) return;
    if (opacity >= 1) return paint();
    canvas.saveLayer(
      screen,
      Paint()..color = const Color(0xFF000000).withValues(alpha: opacity),
    );
    paint();
    canvas.restore();
  }
}
