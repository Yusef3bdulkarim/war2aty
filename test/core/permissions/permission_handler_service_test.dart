import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/permissions/permission_handler_service.dart';
import 'package:war2aty/core/permissions/permission_service.dart';

const _channel = MethodChannel('flutter.baseflow.com/permissions/methods');
const _pluginDenied = 0;
const _pluginGranted = 1;
const _pluginPermanentlyDenied = 4;

void _answerPluginWith(int status) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_channel, (call) async {
        return switch (call.method) {
          'checkPermissionStatus' => status,
          'requestPermissions' => {
            for (final permission in call.arguments as List) permission: status,
          },
          _ => null,
        };
      });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const service = PermissionHandlerService();

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  test(
    'on Android a camera check never claims the prompt is blocked',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      _answerPluginWith(_pluginPermanentlyDenied);

      expect(
        await service.check(AppPermission.camera),
        PermissionOutcome.denied,
      );
    },
  );

  test('on Android a refused camera request reports the block', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    _answerPluginWith(_pluginPermanentlyDenied);

    expect(
      await service.request(AppPermission.camera),
      PermissionOutcome.permanentlyDenied,
    );
  });

  test('on iOS a camera check still reports the block', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    _answerPluginWith(_pluginPermanentlyDenied);

    expect(
      await service.check(AppPermission.camera),
      PermissionOutcome.permanentlyDenied,
    );
  });

  test('on Android a notification check still reports the block', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    _answerPluginWith(_pluginPermanentlyDenied);

    expect(
      await service.check(AppPermission.notifications),
      PermissionOutcome.permanentlyDenied,
    );
  });

  test('a granted camera is reported as granted', () async {
    _answerPluginWith(_pluginGranted);

    expect(
      await service.check(AppPermission.camera),
      PermissionOutcome.granted,
    );
  });

  test('a camera that was never asked for is reported as denied', () async {
    _answerPluginWith(_pluginDenied);

    expect(await service.check(AppPermission.camera), PermissionOutcome.denied);
  });
}
