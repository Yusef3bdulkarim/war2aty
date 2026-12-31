import '../../../../core/result/result.dart';
import '../entities/shared_image_arrival.dart';
import '../services/shared_image_service.dart';
import 'check_capture_readiness.dart';

final class ReceiveSharedImage {
  const ReceiveSharedImage(this._service, this._checkCaptureReadiness);

  final SharedImageService _service;
  final CheckCaptureReadiness _checkCaptureReadiness;

  Future<SharedImageArrival?> call() async {
    final taken = await _service.takeImage();
    return switch (taken) {
      Ok(value: null) => null,
      Ok(value: final photo?) => SharedImageReceived(
        photo,
        await _checkCaptureReadiness(asksServer: false),
      ),
      Err() => const SharedImageUnreadable(),
    };
  }
}
