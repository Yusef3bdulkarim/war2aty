import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';

import '../../domain/entities/video_scene.dart';
import 'film_brush.dart';
import 'film_moments.dart';
import 'film_page.dart';
import 'film_reel.dart';
import 'pages/whatsapp_page.dart';

const Color _white = Color(0xFFFFFFFF);
const double _mostStretch = 1.06;
const double _flashDelay = 0.08;
const double _flashLength = 0.24;

class FilmPainter extends CustomPainter {
  FilmPainter({
    required this.scene,
    required this.progress,
    required this.reel,
    required this.topInset,
  }) : super(repaint: progress);

  final VideoScene scene;
  final Animation<double> progress;
  final FilmReel reel;
  final double topInset;

  @override
  void paint(Canvas canvas, Size size) {
    final wide = size.width / filmSize.width;
    final tall = (size.height - topInset) / filmSize.height;
    final most = math.min(wide, tall) * _mostStretch;
    final scaleX = math.min(wide, most);
    final scaleY = math.min(tall, most);
    final side = (size.width / scaleX - filmSize.width) / 2;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(scaleX, scaleY)
      ..translate(side, topInset / scaleY);
    paintFilm(
      FilmBrush(
        canvas,
        reel,
        Rect.fromLTRB(
          -side,
          -topInset / scaleY,
          filmSize.width + side,
          (size.height - topInset) / scaleY,
        ),
      ),
      filmTimeOf(scene, progress.value),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(FilmPainter oldDelegate) =>
      oldDelegate.scene != scene ||
      oldDelegate.progress != progress ||
      oldDelegate.reel != reel ||
      oldDelegate.topInset != topInset;
}

void paintFilm(FilmBrush brush, double time) {
  final page = FilmPage.at(time);
  final before = page.previous;
  final since = time - page.opensAt;
  if (before == null || since >= page.turn.length) {
    page.paint(brush, time);
  } else {
    page.turn.paint(
      brush,
      since,
      () => before.paint(brush, time),
      () => page.paint(brush, time),
    );
  }
  _paintFlash(brush, time);
  paintWhatsappNotification(brush, time);
}

void _paintFlash(FilmBrush brush, double time) {
  final passed =
      (time - FilmMoments.shutterPressed - _flashDelay) / _flashLength;
  if (passed <= 0 || passed >= 1) return;
  brush.box(
    brush.screen,
    _white.withValues(alpha: 0.8 * math.sin(math.pi * passed)),
  );
}
