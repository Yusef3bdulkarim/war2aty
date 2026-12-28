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
const double _flashDelay = 0.08;
const double _flashLength = 0.24;

class FilmPainter extends CustomPainter {
  FilmPainter({required this.scene, required this.progress, required this.reel})
    : super(repaint: progress);

  final VideoScene scene;
  final Animation<double> progress;
  final FilmReel reel;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(size.width / filmFrame.width, size.height / filmFrame.height)
      ..translate(-filmFrame.left, -filmFrame.top);
    paintFilm(FilmBrush(canvas, reel), filmTimeOf(scene, progress.value));
    canvas.restore();
  }

  @override
  bool shouldRepaint(FilmPainter oldDelegate) =>
      oldDelegate.scene != scene ||
      oldDelegate.progress != progress ||
      oldDelegate.reel != reel;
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
