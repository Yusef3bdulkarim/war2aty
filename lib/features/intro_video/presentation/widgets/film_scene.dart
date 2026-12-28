import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/video_scene.dart';
import '../film/film_moments.dart';
import '../film/film_page.dart';
import '../film/film_painter.dart';
import '../film/film_reel.dart';

class FilmScene extends StatefulWidget {
  const FilmScene({
    required this.scene,
    required this.progress,
    required this.reel,
    super.key,
  });

  final VideoScene scene;
  final Animation<double> progress;
  final FilmReel reel;

  @override
  State<FilmScene> createState() => _FilmSceneState();
}

class _FilmSceneState extends State<FilmScene> {
  late bool _isDark = _pageIsDark();

  @override
  void initState() {
    super.initState();
    widget.progress.addListener(_followPage);
  }

  @override
  void didUpdateWidget(FilmScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      oldWidget.progress.removeListener(_followPage);
      widget.progress.addListener(_followPage);
    }
    _isDark = _pageIsDark();
  }

  @override
  void dispose() {
    widget.progress.removeListener(_followPage);
    super.dispose();
  }

  bool _pageIsDark() =>
      FilmPage.at(filmTimeOf(widget.scene, widget.progress.value)).isDark;

  void _followPage() {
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
