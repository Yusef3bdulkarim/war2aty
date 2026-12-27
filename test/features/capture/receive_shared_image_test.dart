import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/features/capture/domain/entities/capture_readiness.dart';
import 'package:war2aty/features/capture/domain/entities/captured_photo.dart';
import 'package:war2aty/features/capture/domain/entities/shared_image_arrival.dart';
import 'package:war2aty/features/capture/domain/usecases/check_capture_readiness.dart';
import 'package:war2aty/features/capture/domain/usecases/receive_shared_image.dart';

import '../../support/fakes.dart';

const _photo = CapturedPhoto('/tmp/shared_images/first.jpg');

void main() {
  late FakeSharedImageService service;
  late FakeUsageRepository usage;
  late FakeConnectivityService connectivity;

  setUp(() {
    service = FakeSharedImageService();
    usage = FakeUsageRepository();
    connectivity = FakeConnectivityService();
  });

  ReceiveSharedImage receive() =>
      ReceiveSharedImage(service, CheckCaptureReadiness(connectivity, usage));

  test('nothing is received when nothing was shared', () async {
    expect(await receive()(), isNull);
  });

  test('an image is received without waiting for the server', () async {
    service.hold(_photo);

    expect(
      await receive()(),
      const SharedImageReceived(_photo, CaptureReadinessReady()),
    );
    expect(usage.syncCallCount, 0);
  });

  test('an image received without internet says so', () async {
    connectivity.connected = false;
    service.hold(_photo);

    expect(
      await receive()(),
      const SharedImageReceived(_photo, CaptureReadinessOffline()),
    );
  });

  test(
    'an image received while the service is known to be off says so',
    () async {
      usage.lastKnownExplainEnabled = false;
      service.hold(_photo);

      expect(
        await receive()(),
        const SharedImageReceived(_photo, CaptureReadinessServiceOff()),
      );
    },
  );

  test('an image that cannot be opened is reported', () async {
    service.shareUnreadable();

    expect(await receive()(), isA<SharedImageUnreadable>());
  });
}
