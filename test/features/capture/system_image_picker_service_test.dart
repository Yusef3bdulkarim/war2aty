import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/features/capture/data/services/system_image_picker_service.dart';
import 'package:war2aty/features/capture/domain/entities/captured_photo.dart';

final class _FakeImagePicker extends ImagePicker {
  _FakeImagePicker({LostDataResponse? lost, this.throws = false})
    : _lost = lost ?? LostDataResponse.empty();

  final LostDataResponse _lost;
  final bool throws;
  int retrieveCount = 0;

  @override
  Future<LostDataResponse> retrieveLostData() async {
    retrieveCount++;
    if (throws) throw PlatformException(code: 'channel-error');
    return _lost;
  }
}

void main() {
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test(
    'a photo chosen while Android had closed the app is handed back',
    () async {
      final service = SystemImagePickerService(
        _FakeImagePicker(
          lost: LostDataResponse(
            file: XFile('/cache/bill.jpg'),
            type: RetrieveType.image,
          ),
        ),
      );

      final result = await service.takePhotoLostWithTheApp();

      expect(result.valueOrNull, const CapturedPhoto('/cache/bill.jpg'));
    },
  );

  test('nothing was lost on an ordinary launch', () async {
    final service = SystemImagePickerService(_FakeImagePicker());

    final result = await service.takePhotoLostWithTheApp();

    expect(result.isOk, isTrue);
    expect(result.valueOrNull, isNull);
  });

  test('a choice Android could not deliver is a gallery failure', () async {
    final service = SystemImagePickerService(
      _FakeImagePicker(
        lost: LostDataResponse(
          exception: PlatformException(code: 'no_valid_image_uri'),
          type: RetrieveType.image,
        ),
      ),
    );

    final result = await service.takePhotoLostWithTheApp();

    expect(result.failureOrNull, const GalleryAccessFailure());
  });

  test('a plugin error is a gallery failure, never an exception', () async {
    final service = SystemImagePickerService(_FakeImagePicker(throws: true));

    final result = await service.takePhotoLostWithTheApp();

    expect(result.failureOrNull, const GalleryAccessFailure());
  });

  test(
    'iOS never closes the app behind the picker, so it is not asked',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final picker = _FakeImagePicker();

      final result = await SystemImagePickerService(
        picker,
      ).takePhotoLostWithTheApp();

      expect(result.isOk, isTrue);
      expect(picker.retrieveCount, 0);
    },
  );
}
