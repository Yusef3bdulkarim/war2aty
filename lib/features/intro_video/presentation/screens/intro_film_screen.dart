import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/video_scene.dart';
import '../cubit/video_player_cubit.dart';
import '../cubit/video_player_state.dart';
import '../film/film_brush.dart';
import '../film/film_page.dart';
import '../film/film_reel.dart';
import '../widgets/film_scene.dart';
import 'video_player_screen.dart';

class IntroFilmScreen extends StatefulWidget {
  const IntroFilmScreen({required this.onEnded, super.key});

  final VoidCallback onEnded;

  @override
  State<IntroFilmScreen> createState() => _IntroFilmScreenState();
}

class _IntroFilmScreenState extends State<IntroFilmScreen> {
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
          MediaQuery.sizeOf(context).width /
          filmSize.width,
    );
    unawaited(_open(reel));
  }

  @override
  void dispose() {
    _reel?.dispose();
    super.dispose();
  }

  Future<void> _open(FilmReel reel) async {
    final cubit = context.read<VideoPlayerCubit>();
    final opening = cubit.state;
    try {
      if (opening is VideoPlayerShowing) {
        await reel.hold(FilmPage.picturesOf(opening.scene));
      }
    } on Object {
      if (mounted) widget.onEnded();
      return;
    }
    if (!mounted) return;
    setState(() => _isReady = true);
    unawaited(cubit.start());
    _prepareAfter(cubit.state);
  }

  void _prepareAfter(VideoPlayerState state) {
    if (state is! VideoPlayerShowing) return;
    final next = state.scene.index + 1;
    unawaited(
      _reel?.hold({
        ...FilmPage.picturesOf(state.scene),
        if (next < VideoScene.values.length)
          ...FilmPage.picturesOf(VideoScene.values[next]),
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reel = _reel;
    if (!_isReady || reel == null) {
      return ColoredBox(
        color: AppColors.of(context).surface,
        child: const SizedBox.expand(),
      );
    }

    return BlocListener<VideoPlayerCubit, VideoPlayerState>(
      listenWhen: (previous, current) =>
          current is VideoPlayerShowing &&
          (previous is! VideoPlayerShowing || previous.index != current.index),
      listener: (_, state) => _prepareAfter(state),
      child: VideoPlayerScreen(
        onEnded: widget.onEnded,
        sceneBuilder: (scene, progress) => FilmScene(
          scene: scene,
          progress: progress,
          reel: reel,
          onSound: context.read<VideoPlayerCubit>().soundReached,
        ),
      ),
    );
  }
}
