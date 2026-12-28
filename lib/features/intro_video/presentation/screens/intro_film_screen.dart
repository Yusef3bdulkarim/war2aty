import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/video_scene.dart';
import '../cubit/video_player_cubit.dart';
import '../cubit/video_player_state.dart';
import '../film/film_brush.dart';
import '../film/film_moments.dart';
import '../film/film_page.dart';
import '../film/film_picture.dart';
import '../film/film_reel.dart';
import '../widgets/film_card.dart';
import '../widgets/film_scene.dart';
import 'video_player_screen.dart';

class IntroFilmScreen extends StatefulWidget {
  const IntroFilmScreen({required this.onEnded, super.key});

  final VoidCallback onEnded;

  @override
  State<IntroFilmScreen> createState() => _IntroFilmScreenState();
}

class _IntroFilmScreenState extends State<IntroFilmScreen> {
  final _progress = ValueNotifier<double>(0);
  FilmReel? _reel;
  bool _isReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reel != null) return;
    final reel = _reel = FilmReel(
      bundle: DefaultAssetBundle.of(context),
      pixelsPerUnit:
          MediaQuery.devicePixelRatioOf(context) *
          FilmCard.filmSizeIn(context).width /
          filmFrame.width,
    );
    unawaited(_open(reel));
  }

  @override
  void dispose() {
    _reel?.dispose();
    _progress.dispose();
    super.dispose();
  }

  Future<void> _open(FilmReel reel) async {
    final cubit = context.read<VideoPlayerCubit>();
    final opening = cubit.state;
    if (opening is VideoPlayerShowing) {
      await _hold(reel, FilmPage.picturesOf(opening.scene));
    }
    if (!mounted || cubit.state is VideoPlayerEnded) return;
    setState(() => _isReady = true);
    unawaited(cubit.start());
    _prepareAfter(cubit.state);
  }

  Future<void> _hold(FilmReel reel, Set<FilmPicture> pictures) async {
    try {
      await reel.hold(pictures);
    } on Object {
      if (mounted) context.read<VideoPlayerCubit>().skip();
    }
  }

  void _prepareAfter(VideoPlayerState state) {
    if (state is! VideoPlayerShowing) return;
    _follow(filmTimeOf(state.scene, 0));
    final next = state.scene.index + 1;
    unawaited(
      _hold(_reel!, {
        ...FilmPage.picturesOf(state.scene),
        if (next < VideoScene.values.length)
          ...FilmPage.picturesOf(VideoScene.values[next]),
      }),
    );
  }

  void _follow(double time) => _progress.value = filmProgressAt(time);

  @override
  Widget build(BuildContext context) {
    final reel = _reel!;

    return BlocListener<VideoPlayerCubit, VideoPlayerState>(
      listenWhen: (previous, current) =>
          current is VideoPlayerShowing &&
          (previous is! VideoPlayerShowing || previous.index != current.index),
      listener: (_, state) => _prepareAfter(state),
      child: VideoPlayerScreen(
        isReady: _isReady,
        progress: _progress,
        onEnded: widget.onEnded,
        sceneBuilder: (scene, progress) => FilmScene(
          scene: scene,
          progress: progress,
          reel: reel,
          onSound: context.read<VideoPlayerCubit>().soundReached,
          onTime: _follow,
        ),
      ),
    );
  }
}
