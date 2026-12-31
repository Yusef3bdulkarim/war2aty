import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/features/intro_video/domain/entities/film_sound.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_moments.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_page.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_sounds.dart';

void main() {
  test('a sound is heard once as the film passes it', () {
    const shutter = FilmMoments.shutterPressed;

    expect(filmSoundsBetween(shutter - 0.02, shutter), [FilmSound.shutter]);
    expect(filmSoundsBetween(shutter, shutter + 0.02), isEmpty);
  });

  test('every press on the screen has its sound', () {
    for (final page in FilmPage.values) {
      for (final press in page.presses) {
        expect(
          filmSoundsBetween(press.at - 0.01, press.at),
          hasLength(1),
          reason: '${page.name} at ${press.at}',
        );
      }
    }
  });
}
