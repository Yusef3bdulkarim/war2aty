import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../entities/captured_photo.dart';
import '../services/image_picker_service.dart';

final class RecoverLostPhoto {
  const RecoverLostPhoto(this._service);

  final ImagePickerService _service;

  Future<Result<CapturedPhoto?, AppFailure>> call() =>
      _service.takePhotoLostWithTheApp();
}
