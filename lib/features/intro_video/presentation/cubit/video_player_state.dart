import '../../domain/entities/video_scene.dart';

sealed class VideoPlayerState {
  const VideoPlayerState();
}

final class VideoPlayerShowing extends VideoPlayerState {
  const VideoPlayerShowing({
    required this.scene,
    required this.index,
    required this.count,
    this.isPaused = false,
  });

  final VideoScene scene;
  final int index;
  final int count;
  final bool isPaused;

  VideoPlayerShowing withPaused({required bool isPaused}) => VideoPlayerShowing(
    scene: scene,
    index: index,
    count: count,
    isPaused: isPaused,
  );

  @override
  bool operator ==(Object other) =>
      other is VideoPlayerShowing &&
      other.scene == scene &&
      other.index == index &&
      other.count == count &&
      other.isPaused == isPaused;

  @override
  int get hashCode => Object.hash(scene, index, count, isPaused);
}

final class VideoPlayerEnded extends VideoPlayerState {
  const VideoPlayerEnded();

  @override
  bool operator ==(Object other) => other is VideoPlayerEnded;

  @override
  int get hashCode => (VideoPlayerEnded).hashCode;
}
