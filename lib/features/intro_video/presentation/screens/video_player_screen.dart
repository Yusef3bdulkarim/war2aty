import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/user_activity_scope.dart';
import '../cubit/video_player_cubit.dart';
import '../cubit/video_player_state.dart';
import '../widgets/pause_surface.dart';
import '../widgets/scene_stage.dart';
import '../widgets/skip_video_button.dart';

class VideoPlayerScreen extends StatelessWidget {
  const VideoPlayerScreen({
    required this.sceneBuilder,
    required this.onEnded,
    super.key,
  });

  final VideoSceneBuilder sceneBuilder;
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
            backgroundColor: AppColors.of(context).surface,
            body: BlocConsumer<VideoPlayerCubit, VideoPlayerState>(
              listenWhen: (_, current) => current is VideoPlayerEnded,
              listener: (_, _) => onEnded(),
              buildWhen: (_, current) => current is VideoPlayerShowing,
              builder: (context, state) => switch (state) {
                VideoPlayerShowing() => _Playing(
                  state: state,
                  sceneBuilder: sceneBuilder,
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
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: SkipVideoButton(onTap: cubit.skip),
          ),
        ),
      ],
    );
  }
}
