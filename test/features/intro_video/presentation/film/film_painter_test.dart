import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/theme/app_colors.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_brush.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_moments.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_painter.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_picture.dart';
import 'package:war2aty/features/intro_video/presentation/film/film_reel.dart';

class _Frame {
  _Frame(this._bytes);

  final ByteData _bytes;

  Color at(double x, double y) {
    final start = (y.round() * filmSize.width.round() + x.round()) * 4;
    return Color.fromARGB(
      _bytes.getUint8(start + 3),
      _bytes.getUint8(start),
      _bytes.getUint8(start + 1),
      _bytes.getUint8(start + 2),
    );
  }

  double lightAt(double x, double y) => at(x, y).computeLuminance();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FilmReel reel;

  setUpAll(() async {
    reel = FilmReel(bundle: rootBundle, pixelsPerUnit: 1);
    await reel.hold(FilmPicture.values.toSet());
  });

  tearDownAll(() => reel.dispose());

  Future<_Frame> frameAt(double second) async {
    final recorder = ui.PictureRecorder();
    paintFilm(
      FilmBrush(Canvas(recorder), reel, Offset.zero & filmSize),
      second,
    );
    final image = await recorder.endRecording().toImage(360, 800);
    final bytes = await image.toByteData();
    image.dispose();
    return _Frame(bytes!);
  }

  test('the film covers the screen at every moment', () async {
    for (var second = 1.355; second < 51.7; second += 0.43) {
      final frame = await frameAt(second);
      for (final corner in const [
        Offset(1, 1),
        Offset(358, 1),
        Offset(1, 798),
        Offset(358, 798),
      ]) {
        expect(
          frame.at(corner.dx, corner.dy).a,
          1,
          reason: '$corner at second $second',
        );
      }
    }
  });

  test('the camera tile looks pressed when it is touched', () async {
    final before = await frameAt(FilmMoments.cameraPressed - 1);
    final touched = await frameAt(FilmMoments.cameraPressed + 0.1);

    expect(before.at(135, 330), isSameColorAs(AppColors.light.brandPrimary));
    expect(touched.lightAt(135, 330), greaterThan(before.lightAt(135, 330)));
  });

  test('the shutter whitens the whole screen for a moment', () async {
    final flash = await frameAt(FilmMoments.shutterPressed + 0.2);
    final before = await frameAt(FilmMoments.shutterPressed - 0.2);

    expect(before.lightAt(20, 40), lessThan(0.3));
    expect(flash.lightAt(20, 40), greaterThan(0.6));
  });

  group('the explained paper', () {
    double spoken(double since) => FilmMoments.letterExplained + since;

    test('lights the card that is being spoken and dims the rest', () async {
      final resting = await frameAt(spoken(15.95));
      final spokenContact = await frameAt(spoken(12));

      const callButton = Offset(36, 455);
      const cautionText = Offset(319, 230);
      expect(
        spokenContact.at(callButton.dx, callButton.dy),
        isSameColorAs(
          resting.at(callButton.dx, callButton.dy),
          threshold: 0.02,
        ),
      );
      expect(
        spokenContact.lightAt(cautionText.dx, cautionText.dy),
        greaterThan(resting.lightAt(cautionText.dx, cautionText.dy)),
      );
    });

    test('fills the waveform from the right as the reading goes on', () async {
      final teal = AppColors.light.brandPrimary;
      final early = await frameAt(spoken(1));
      final late = await frameAt(spoken(14));

      expect(early.at(95, 749.5), isNot(isSameColorAs(teal, threshold: 0.1)));
      expect(late.at(107, 749.5), isSameColorAs(teal, threshold: 0.1));
    });
  });

  test('the notification comes down over the page and goes away', () async {
    final before = await frameAt(FilmMoments.notificationArrives - 0.1);
    final resting = await frameAt(FilmMoments.notificationArrives + 1);
    final after = await frameAt(FilmMoments.notificationPressed + 0.8);

    const whatsappGreen = Color(0xFF25D366);
    expect(before.at(314, 64), isNot(isSameColorAs(whatsappGreen)));
    expect(resting.at(300, 78), isSameColorAs(whatsappGreen, threshold: 0.03));
    expect(after.at(300, 78), isNot(isSameColorAs(whatsappGreen)));
  });

  test('the share sheet covers the lower half of the photo', () async {
    final photo = await frameAt(FilmMoments.dotsPressed - 0.05);
    final sheet = await frameAt(FilmMoments.sharePressed + 1);

    expect(photo.lightAt(20, 790), lessThan(0.1));
    expect(sheet.lightAt(20, 790), greaterThan(0.8));
  });

  test('the button that replays the film swells twice', () async {
    const besideButton = Offset(153, 56);
    final resting = await frameAt(FilmMoments.howToPulses - 0.1);
    final first = await frameAt(FilmMoments.howToPulses + 0.3);
    final between = await frameAt(FilmMoments.howToPulses + 0.7);
    final second = await frameAt(FilmMoments.howToPulses + 1.05);

    final empty = resting.at(besideButton.dx, besideButton.dy);
    expect(first.at(besideButton.dx, besideButton.dy), isNot(empty));
    expect(between.at(besideButton.dx, besideButton.dy), empty);
    expect(second.at(besideButton.dx, besideButton.dy), isNot(empty));
  });
}
