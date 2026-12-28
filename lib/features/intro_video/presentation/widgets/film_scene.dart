import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/film_sound.dart';
import '../../domain/entities/video_scene.dart';
import '../film/film_moments.dart';
import '../film/film_page.dart';
import '../film/film_painter.dart';
import '../film/film_reel.dart';
import '../film/film_sounds.dart';

class FilmScene extends StatefulWidget {
  const FilmScene({
    required this.scene,
    required this.progress,
    required this.reel,
    required this.onSound,
    super.key,
  });

  final VideoScene scene;
  final Animation<double> progress;
  final FilmReel reel;
  final ValueChanged<FilmSound> onSound;

  @override
  State<FilmScene> createState() => _FilmSceneState();
}

class _FilmSceneState extends State<FilmScene> {
  late double _time = _timeNow();
  late bool _isDark = _pageIsDark();

  @override
  void initState() {
    super.initState();
    widget.progress.addListener(_followFilm);
  }

  @override
  void didUpdateWidget(FilmScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      oldWidget.progress.removeListener(_followFilm);
      widget.progress.addListener(_followFilm);
    }
    _time = _timeNow();
    _isDark = _pageIsDark();
  }

  @override
  void dispose() {
    widget.progress.removeListener(_followFilm);
    super.dispose();
  }

  double _timeNow() => filmTimeOf(widget.scene, widget.progress.value);

  bool _pageIsDark() => FilmPage.at(_time).isDark;

  void _followFilm() {
    final before = _time;
    _time = _timeNow();
    filmSoundsBetween(before, _time).forEach(widget.onSound);
    final isDark = _pageIsDark();
    if (isDark != _isDark) setState(() => _isDark = isDark);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: _isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: FilmPainter(
          scene: widget.scene,
          progress: widget.progress,
          reel: widget.reel,
          topInset: MediaQuery.viewPaddingOf(context).top,
        ),
      ),
    ),
  );
}
