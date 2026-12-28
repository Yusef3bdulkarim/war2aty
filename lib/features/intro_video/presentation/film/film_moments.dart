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
  static const double notificationArrives = 36.155;
  static const double notificationPressed = 37.905;
  static const double chatOpens = 38.045;
  static const double photoPressed = 39.836;
  static const double photoOpens = 39.956;
  static const double dotsPressed = 40.636;
  static const double sharePressed = 42.036;
  static const double appPressed = 43.909;
  static const double billLands = 44.049;
  static const double billConfirmed = 44.859;
  static const double billWaits = 44.999;
  static const double billExplained = 45.959;
  static const double backPressed = 47.009;
  static const double homeReturns = 47.149;
  static const double howToPulses = 49.009;
  static const double howToPressed = 51.105;
}

double filmProgressAt(double time) =>
    ((time - _firstSecond) /
            (filmTimeOf(VideoScene.values.last, 1) - _firstSecond))
        .clamp(0.0, 1.0);

double filmTimeOf(VideoScene scene, double progress) {
  final played = VideoScene.values
      .take(scene.index)
      .fold(Duration.zero, (total, earlier) => total + earlier.motion);
  return _firstSecond +
      (played + scene.motion * progress).inMicroseconds /
          Duration.microsecondsPerSecond;
}
