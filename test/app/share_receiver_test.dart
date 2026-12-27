import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync().replaceAll('\r\n', '\n');
  final receiver = RegExp(
    r'<activity\s[^>]*\.share\.ShareReceiverActivity"[\s\S]*?</activity>',
  ).stringMatch(manifest);

  test('the app is offered when an image is shared', () {
    expect(receiver, isNotNull);
    expect(receiver, contains('android:exported="true"'));
    expect(receiver, contains('android.intent.action.SEND"'));
    expect(receiver, contains('android.intent.category.DEFAULT"'));
  });

  test('the app is offered for images only, not for a PDF', () {
    final types = RegExp(
      r'android:mimeType="([^"]+)"',
    ).allMatches(receiver!).map((match) => match.group(1));

    expect(types, ['image/*']);
  });

  test('the app is not offered when several images are shared', () {
    expect(manifest, isNot(contains('SEND_MULTIPLE')));
  });

  test('a share is received by an activity of its own', () {
    final others = manifest.replaceAll(receiver!, '');

    expect(others, isNot(contains('android.intent.action.SEND"')));
  });

  test('a share never opens a second main activity', () {
    final source = File(
      'android/app/src/main/kotlin/com/war2aty/app/share/'
      'ShareReceiverActivity.kt',
    ).readAsStringSync();

    for (final flag in ['NEW_TASK', 'CLEAR_TOP', 'SINGLE_TOP']) {
      expect(source, contains('FLAG_ACTIVITY_$flag'));
    }
  });
}
