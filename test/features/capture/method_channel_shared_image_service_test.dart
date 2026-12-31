import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/result/result.dart';
import 'package:war2aty/features/capture/data/services/method_channel_shared_image_service.dart';
import 'package:war2aty/features/capture/domain/entities/captured_photo.dart';

const _channel = MethodChannel('com.war2aty.app/shared_image');

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  final calls = <String>[];

  void answer(Object? Function(String method) reply) =>
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call.method);
        return reply(call.method);
      });

  setUp(calls.clear);
  tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

  test('an image that was copied is taken by its path', () async {
    answer((_) => '/cache/shared_images/a.jpg');

    expect(
      await MethodChannelSharedImageService().takeImage(),
      const Ok<CapturedPhoto?, AppFailure>(
        CapturedPhoto('/cache/shared_images/a.jpg'),
      ),
    );
  });

  test('nothing is taken when nothing was shared', () async {
    answer((_) => null);

    expect(
      await MethodChannelSharedImageService().takeImage(),
      const Ok<CapturedPhoto?, AppFailure>(null),
    );
  });

  test('an image that cannot be opened is a typed failure', () async {
    answer((_) => throw PlatformException(code: 'UNREADABLE_IMAGE'));

    expect(
      await MethodChannelSharedImageService().takeImage(),
      const Err<CapturedPhoto?, AppFailure>(ImageProcessingFailure()),
    );
  });

  test('a platform without the channel has no shared image', () async {
    final service = MethodChannelSharedImageService();

    expect(await service.isImageWaiting(), isFalse);
    expect(
      await service.takeImage(),
      const Ok<CapturedPhoto?, AppFailure>(null),
    );
    await service.returnToSender();
  });

  test('a waiting image is reported before it is taken', () async {
    answer((method) => method == 'isWaiting');

    expect(await MethodChannelSharedImageService().isImageWaiting(), isTrue);
    expect(calls, ['isWaiting']);
  });

  test('a share that reaches the running app is announced', () async {
    final service = MethodChannelSharedImageService();
    var arrivals = 0;
    service.arrivals.listen((_) => arrivals++);

    await messenger.handlePlatformMessage(
      _channel.name,
      const StandardMethodCodec().encodeMethodCall(const MethodCall('arrived')),
      (_) {},
    );

    expect(arrivals, 1);
  });
}
