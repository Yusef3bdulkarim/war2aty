import '../../domain/entities/video_scene.dart';

const double _firstSecond = 1.355;

abstract final class FilmMoments {
  static const double cameraPressed = 9.887;
  static const double cameraOpens = 10.027;
  static const double shutterPressed = 12.944;
  static const double photoLands = 13.204;
  static const double letterConfirmed = 16.483;
  static const double letterWaits = 16.623;
  static const double letterExplained = 20.116;
}

double filmTimeOf(VideoScene scene, double progress) {
  final played = VideoScene.values
      .take(scene.index)
      .fold(Duration.zero, (total, earlier) => total + earlier.motion);
  return _firstSecond +
      (played + scene.motion * progress).inMicroseconds /
          Duration.microsecondsPerSecond;
}
