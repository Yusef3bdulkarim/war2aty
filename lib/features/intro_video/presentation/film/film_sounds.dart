import '../../domain/entities/film_sound.dart';
import 'film_moments.dart';

const List<(double, FilmSound)> _cues = [
  (FilmMoments.cameraPressed, FilmSound.tap),
  (FilmMoments.shutterPressed, FilmSound.shutter),
  (FilmMoments.letterConfirmed, FilmSound.tap),
  (FilmMoments.notificationArrives, FilmSound.notification),
  (FilmMoments.notificationPressed, FilmSound.tap),
  (FilmMoments.photoPressed, FilmSound.tap),
  (FilmMoments.dotsPressed, FilmSound.tap),
  (FilmMoments.sharePressed, FilmSound.tap),
  (FilmMoments.appPressed, FilmSound.tap),
  (FilmMoments.billConfirmed, FilmSound.tap),
  (FilmMoments.backPressed, FilmSound.tap),
  (FilmMoments.howToPressed, FilmSound.tap),
];

Iterable<FilmSound> filmSoundsBetween(double after, double upTo) => [
  for (final (at, sound) in _cues)
    if (at > after && at <= upTo) sound,
];
