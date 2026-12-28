import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/user_activity_scope.dart';
import '../cubit/video_player_cubit.dart';
import '../cubit/video_player_state.dart';
import '../widgets/film_card.dart';
import '../widgets/pause_surface.dart';
import '../widgets/scene_stage.dart';

class VideoPlayerScreen extends StatelessWidget {
  const VideoPlayerScreen({
    required this.isReady,
    required this.sceneBuilder,
    required this.progress,
    required this.onEnded,
    super.key,
  });

  final bool isReady;
  final VideoSceneBuilder sceneBuilder;
  final ValueNotifier<double> progress;
  final VoidCallback onEnded;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<VideoPlayerCubit>();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) cubit.skip();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: UserActivityScope(
          onActivity: () {},
          onHidden: cubit.appHidden,
          onShown: cubit.appShown,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: BlocConsumer<VideoPlayerCubit, VideoPlayerState>(
              listenWhen: (_, current) => current is VideoPlayerEnded,
              listener: (_, _) => onEnded(),
              buildWhen: (_, current) => current is VideoPlayerShowing,
              builder: (context, state) => switch (state) {
                VideoPlayerShowing() => FilmCard(
                  isPaused: state.isPaused,
                  progress: progress,
                  onTogglePause: cubit.togglePause,
                  onClose: cubit.skip,
                  film: isReady
                      ? _Playing(state: state, sceneBuilder: sceneBuilder)
                      : ColoredBox(color: AppColors.of(context).surface),
                ),
                VideoPlayerEnded() => const SizedBox.shrink(),
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Playing extends StatelessWidget {
  const _Playing({required this.state, required this.sceneBuilder});

  final VideoPlayerShowing state;
  final VideoSceneBuilder sceneBuilder;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<VideoPlayerCubit>();
    final index = state.index;

    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          child: SceneStage(
            key: ValueKey(index),
            scene: state.scene,
            isPaused: state.isPaused,
            onMotionEnded: () => cubit.motionEnded(index),
            sceneBuilder: sceneBuilder,
          ),
        ),
        PauseSurface(isPaused: state.isPaused, onTap: cubit.togglePause),
      ],
    );
  }
}
