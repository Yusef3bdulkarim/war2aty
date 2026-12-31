import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_picture.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_reel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  FilmReel reelAt(double pixelsPerUnit) {
    final reel = FilmReel(bundle: rootBundle, pixelsPerUnit: pixelsPerUnit);
    addTearDown(reel.dispose);
    return reel;
  }

  test('it lets go of the pictures that are no longer wanted', () async {
    final reel = reelAt(3);
    await reel.hold({FilmPicture.waiting, FilmPicture.playerDone});

    await reel.hold({FilmPicture.playerDone, FilmPicture.billCardsLit});

    expect(reel[FilmPicture.waiting], isNull);
    expect(reel[FilmPicture.playerDone], isNotNull);
    expect(reel[FilmPicture.billCardsLit], isNotNull);
  });

  test('a picture is decoded no sharper than the phone can show', () async {
    final reel = reelAt(2);

    await reel.hold({FilmPicture.waiting});

    expect(reel[FilmPicture.waiting]!.width, 560);
  });

  test('a picture is never enlarged by the decoder', () async {
    final reel = reelAt(4);

    await reel.hold({FilmPicture.waiting});

    expect(reel[FilmPicture.waiting]!.width, 840);
  });

  test('a picture that arrives after the end is dropped', () async {
    final reel = reelAt(3);
    final holding = reel.hold({FilmPicture.waiting});

    reel.dispose();
    await holding;

    expect(reel[FilmPicture.waiting], isNull);
  });
}
