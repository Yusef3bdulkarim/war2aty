import 'package:flutter/material.dart';

import '../../domain/entities/video_scene.dart';

typedef VideoSceneBuilder =
    Widget Function(VideoScene scene, Animation<double> progress);

const double _stillFrame = 0.45;

class SceneStage extends StatefulWidget {
  const SceneStage({
    required this.scene,
    required this.isPaused,
    required this.onMotionEnded,
    required this.sceneBuilder,
    super.key,
  });

  final VideoScene scene;
  final bool isPaused;
  final VoidCallback onMotionEnded;
  final VideoSceneBuilder sceneBuilder;

  @override
  State<SceneStage> createState() => _SceneStageState();
}

class _SceneStageState extends State<SceneStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress;

  @override
  void initState() {
    super.initState();
    _progress =
        AnimationController(
          vsync: this,
          duration: widget.scene.motion,
          animationBehavior: AnimationBehavior.preserve,
        )..addStatusListener((status) {
          if (status.isCompleted) widget.onMotionEnded();
        });
    if (!widget.isPaused) _progress.forward();
  }

  @override
  void didUpdateWidget(SceneStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPaused == oldWidget.isPaused) return;
    if (widget.isPaused) {
      _progress.stop();
    } else if (!_progress.isCompleted) {
      _progress.forward();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.sceneBuilder(
    widget.scene,
    MediaQuery.disableAnimationsOf(context)
        ? const AlwaysStoppedAnimation(_stillFrame)
        : _progress,
  );
}
