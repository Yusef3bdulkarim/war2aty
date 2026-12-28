import 'dart:ui';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/video_scene.dart';
import 'film_brush.dart';
import 'film_moments.dart';
import 'film_picture.dart';
import 'film_press.dart';
import 'film_turn.dart';
import 'pages/camera_page.dart';
import 'pages/result_page.dart';
import 'pages/waiting_page.dart';

const Color _surface = Color(0xFFF5F4EF);
const Color _cropBackdrop = Color(0xFF1B1F22);
const double _turnMargin = 0.6;
const FilmPress _confirmLetter = FilmPress.light(
  FilmMoments.letterConfirmed,
  Rect.fromLTWH(20, 700, 320, 68),
  radius: 16,
  strength: 0.28,
);

enum FilmPage {
  homeBefore(
    opensAt: 0,
    turn: FilmTurn.none,
    top: _surface,
    pictures: {FilmPicture.homeBefore},
    presses: [
      FilmPress.light(
        FilmMoments.cameraPressed,
        Rect.fromLTWH(124, 274, 112, 112),
        radius: 34,
        strength: 0.32,
      ),
    ],
  ),
  camera(
    opensAt: FilmMoments.cameraOpens,
    turn: FilmTurn.forward,
    top: Color(0xFF0E7C86),
    back: cameraBackdrop,
    pictures: {
      FilmPicture.cameraFeed,
      FilmPicture.cameraBar,
      FilmPicture.cameraDock,
    },
    presses: [
      FilmPress.dark(
        FilmMoments.shutterPressed,
        Rect.fromLTWH(145, 701, 70, 70),
        radius: 35,
        strength: 0.24,
      ),
    ],
  ),
  cropLetter(
    opensAt: FilmMoments.photoLands,
    turn: FilmTurn.photoLanding,
    top: _cropBackdrop,
    pictures: {FilmPicture.cropLetter, FilmPicture.letterPhoto},
    presses: [_confirmLetter],
  ),
  letterWaiting(
    opensAt: FilmMoments.letterWaits,
    turn: FilmTurn.forward,
    top: _surface,
    pictures: {FilmPicture.waiting},
  ),
  letterResult(
    opensAt: FilmMoments.letterExplained,
    turn: FilmTurn.forward,
    top: _surface,
    pictures: {
      FilmPicture.letterHeader,
      FilmPicture.letterCards,
      FilmPicture.letterCardsLit,
      FilmPicture.playerReading,
      FilmPicture.playerDone,
    },
  );

  const FilmPage({
    required this.opensAt,
    required this.turn,
    required this.top,
    required this.pictures,
    this.back,
    this.presses = const [],
  });

  final double opensAt;
  final FilmTurn turn;
  final Color top;
  final Color? back;
  final Set<FilmPicture> pictures;
  final List<FilmPress> presses;

  static FilmPage at(double time) =>
      values.lastWhere((page) => page.opensAt <= time);

  static Set<FilmPicture> picturesOf(VideoScene scene) {
    final from = filmTimeOf(scene, 0);
    final to = filmTimeOf(scene, 1);
    return {
      for (final page in values)
        if (page.opensAt <= to && page.closesAt + _turnMargin >= from)
          ...page.pictures,
    };
  }

  FilmPage? get previous => index == 0 ? null : values[index - 1];

  double get closesAt =>
      index + 1 < values.length ? values[index + 1].opensAt : double.infinity;

  bool get isDark => top.computeLuminance() < 0.4;

  void paint(FilmBrush brush, double time) {
    final screen = brush.screen;
    brush.within(screen, () {
      brush.box(screen, back ?? top);
      brush.box(Rect.fromLTRB(screen.left, screen.top, screen.right, 0), top);
      _paintContent(brush, time < closesAt ? time : closesAt);
      for (final press in presses) {
        press.paint(brush, time);
      }
    });
  }

  void _paintContent(FilmBrush brush, double time) {
    final since = time - opensAt;
    switch (this) {
      case homeBefore:
        brush.picture(FilmPicture.homeBefore, Offset.zero);
      case camera:
        paintCameraPage(brush, since);
      case cropLetter:
        brush.picture(FilmPicture.cropLetter, Offset.zero);
      case letterWaiting:
        paintWaitingPage(brush, since, AppColors.light);
      case letterResult:
        letterResultPage.paint(brush, since, AppColors.light);
    }
  }
}
