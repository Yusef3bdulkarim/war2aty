import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/features/intro_video/domain/entities/video_scene.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_moments.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_page.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_picture.dart';

void main() {
  test('every picture of the film is in the bundle, and nothing else is', () {
    final onDisk = {
      for (final file in Directory('assets/images/intro_video').listSync())
        file.path.replaceAll(r'\', '/'),
    };

    expect(onDisk, {
      for (final picture in FilmPicture.values) picture.assetPath,
    });
  });

  test('the pages follow each other in time', () {
    final openings = [for (final page in FilmPage.values) page.opensAt];

    expect(openings, [...openings]..sort());
  });

  test('a page has finished turning before the next one opens', () {
    for (final page in FilmPage.values) {
      expect(page.opensAt + page.turn.length, lessThan(page.closesAt));
    }
  });

  test('each step opens where the approved film speaks its line', () {
    const spokenAt = {
      VideoScene.openCamera: 6.285,
      VideoScene.takePhoto: 10.437,
      VideoScene.confirmPhoto: 14.044,
      VideoScene.waiting: 16.883,
      VideoScene.explain: 20.516,
      VideoScene.todo: 23.849,
      VideoScene.date: 25.528,
      VideoScene.caution: 27.154,
      VideoScene.contact: 30.924,
      VideoScene.place: 34.118,
      VideoScene.whatsapp: 36.505,
      VideoScene.share: 41.086,
      VideoScene.watchAgain: 47.509,
    };

    for (final MapEntry(key: scene, value: second) in spokenAt.entries) {
      expect(filmTimeOf(scene, 0), closeTo(second, 0.01), reason: scene.name);
    }
  });

  test('a step holds the pictures of the page it opens on', () {
    for (final scene in VideoScene.values) {
      expect(
        FilmPage.picturesOf(scene),
        containsAll(FilmPage.at(filmTimeOf(scene, 0)).pictures),
        reason: scene.name,
      );
    }
  });

  test('a step does not hold the pictures of pages far from it', () {
    expect(
      FilmPage.picturesOf(VideoScene.app),
      isNot(contains(FilmPicture.waiting)),
    );
  });
}
