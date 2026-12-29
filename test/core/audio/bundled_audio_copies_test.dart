import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/audio/bundled_audio_copies.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('bundled-audio');
    messenger.setMockMethodCallHandler(pathProvider, (_) async => temp.path);
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(pathProvider, null);
    temp.deleteSync(recursive: true);
  });

  File copyOf(String asset) =>
      File('${temp.path}/just_audio_cache/assets/$asset');

  test('a recording copied by an older install is deleted', () async {
    final old = copyOf('assets/voice_lines/female/update_required.m4a')
      ..createSync(recursive: true);

    await dropBundledAudioCopiedByAnOlderInstall();

    expect(old.existsSync(), isFalse);
  });

  test('a first install, with nothing copied yet, is not an error', () {
    expect(dropBundledAudioCopiedByAnOlderInstall(), completes);
  });
}
