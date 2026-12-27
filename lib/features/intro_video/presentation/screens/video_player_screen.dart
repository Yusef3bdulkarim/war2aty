import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/user_activity_scope.dart';
import '../../domain/entities/video_scene.dart';
import '../cubit/video_player_cubit.dart';
import '../cubit/video_player_state.dart';
import '../widgets/scene_segments.dart';
import '../widgets/scene_stage.dart';
import '../widgets/video_controls.dart';

const double _sideInset = 36;
const double _segmentsTop = 12;
const double _gap = 16;
const double _controlsBottom = 20;
const double _phoneRadius = 20;
const double _phoneAspectRatio = 9 / 20;
const Duration _sceneFade = Duration(milliseconds: 240);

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
            backgroundColor: AppColors.of(context).brandDeep,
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
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : _sceneFade,
            layoutBuilder: (current, previous) =>
                Stack(fit: StackFit.expand, children: [...previous, ?current]),
            child: _SceneFrame(
              key: ValueKey(index),
              fillsScreen: state.scene == VideoScene.paper,
              child: SceneStage(
                scene: state.scene,
                isPaused: state.isPaused,
                onMotionEnded: () => cubit.motionEnded(index),
                sceneBuilder: sceneBuilder,
              ),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              _sideInset,
              _segmentsTop,
              _sideInset,
              _controlsBottom,
            ),
            child: Column(
              children: [
                SceneSegments(index: index, count: state.count),
                const Spacer(),
                VideoControls(
                  isPaused: state.isPaused,
                  onTogglePause: cubit.togglePause,
                  onSkip: cubit.skip,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SceneFrame extends StatelessWidget {
  const _SceneFrame({
    required this.fillsScreen,
    required this.child,
    super.key,
  });

  final bool fillsScreen;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (fillsScreen) return child;

    return ColoredBox(
      color: AppColors.of(context).brandDeep,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _sideInset,
            _segmentsTop + sceneSegmentsHeight + _gap,
            _sideInset,
            _controlsBottom + videoControlsHeight + _gap,
          ),
          child: Center(
            child: AspectRatio(
              aspectRatio: _phoneAspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_phoneRadius),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
