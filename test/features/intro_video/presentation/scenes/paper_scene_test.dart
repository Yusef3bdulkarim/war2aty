import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/features/intro_video/presentation/scenes/paper_scene.dart';
import 'package:war2aty/features/intro_video/presentation/widgets/paper_on_table.dart';

import '../../../../support/pump_app.dart';

void main() {
  Finder letter() => find.image(const AssetImage(letterAsset));

  Future<Rect> letterAt(WidgetTester tester, double progress) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      PaperScene(progress: AlwaysStoppedAnimation(progress)),
    );
    return tester.getRect(letter());
  }

  testWidgets('the whole letter is on the screen when the scene starts', (
    tester,
  ) async {
    final rect = await letterAt(tester, 0);
    final screen =
        Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;

    expect(screen.contains(rect.topLeft), isTrue);
    expect(screen.contains(rect.bottomRight), isTrue);
  });

  testWidgets('the camera is closer to the letter when the scene ends', (
    tester,
  ) async {
    final start = await letterAt(tester, 0);
    final end = await letterAt(tester, 1);

    expect(end.width, greaterThan(start.width * 1.5));
  });
}
