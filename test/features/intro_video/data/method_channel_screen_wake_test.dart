import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/features/intro_video/data/services/method_channel_screen_wake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.war2aty.app/screen_wake');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('the phone is told whether to keep the screen on', () async {
    final asked = <Object?>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      asked.add((call.method, call.arguments));
      return true;
    });

    await const MethodChannelScreenWake().keepOn(isOn: true);
    await const MethodChannelScreenWake().keepOn(isOn: false);

    expect(asked, [('keepOn', true), ('keepOn', false)]);
  });

  test('a phone that cannot do it is not an error', () async {
    expect(await const MethodChannelScreenWake().keepOn(isOn: true), isFalse);
  });
}
