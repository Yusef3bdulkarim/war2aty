import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../entities/captured_photo.dart';

abstract interface class SharedImageService {
  Stream<void> get arrivals;

  Future<bool> isImageWaiting();

  Future<Result<CapturedPhoto?, AppFailure>> takeImage();

  Future<void> returnToSender();
}
