import 'package:flutter/services.dart';

import '../../domain/services/screen_wake.dart';

final class MethodChannelScreenWake implements ScreenWake {
  const MethodChannelScreenWake();

  static const MethodChannel _channel = MethodChannel(
    'com.war2aty.app/screen_wake',
  );

  @override
  Future<bool> keepOn({required bool isOn}) async {
    try {
      return await _channel.invokeMethod<bool>('keepOn', isOn) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
