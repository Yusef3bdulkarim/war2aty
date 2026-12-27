import 'dart:async';

import 'package:go_router/go_router.dart';

import '../../features/capture/domain/entities/capture_readiness.dart';
import '../../features/capture/domain/entities/captured_photo.dart';
import '../../features/capture/domain/entities/shared_image_arrival.dart';
import '../../features/capture/domain/services/shared_image_service.dart';
import '../../features/capture/domain/usecases/check_capture_readiness.dart';
import '../../features/capture/domain/usecases/cleanup_capture_files.dart';
import '../../features/capture/domain/usecases/receive_shared_image.dart';
import '../../features/explain/domain/entities/paper_failure_kind.dart';
import '../router/app_router.dart';

final class SharedImageOpener {
  SharedImageOpener({
    required SharedImageService service,
    required ReceiveSharedImage receiveSharedImage,
    required CheckCaptureReadiness checkCaptureReadiness,
    required CleanupCaptureFiles cleanupFiles,
    required GoRouter router,
  }) : _service = service,
       _receiveSharedImage = receiveSharedImage,
       _checkCaptureReadiness = checkCaptureReadiness,
       _cleanupFiles = cleanupFiles,
       _router = router;

  final SharedImageService _service;
  final ReceiveSharedImage _receiveSharedImage;
  final CheckCaptureReadiness _checkCaptureReadiness;
  final CleanupCaptureFiles _cleanupFiles;
  final GoRouter _router;

  StreamSubscription<void>? _arrivals;
  CapturedPhoto? _heldPhoto;
  bool _isRetrying = false;
  int _openings = 0;
  int _newestShown = 0;
  bool _hasShownArrival = false;

  bool get hasShownArrival => _hasShownArrival;

  Future<void> start() async {
    _arrivals ??= _service.arrivals.listen((_) => unawaited(_openArrival()));
    if (await _service.isImageWaiting()) await _openArrival();
  }

  Future<void> retryHeldPhoto() async {
    final photo = _heldPhoto;
    if (photo == null) return _router.go(AppRoutes.home);
    if (_isRetrying) return;
    _isRetrying = true;
    final readiness = await _checkCaptureReadiness();
    _isRetrying = false;
    if (_heldPhoto != photo) return;
    _heldPhoto = null;
    _open(photo, readiness);
  }

  void leave() {
    _newestShown = ++_openings;
    _discardHeldPhoto();
    _router.go(AppRoutes.home);
  }

  void returnToSender() {
    leave();
    unawaited(_service.returnToSender());
  }

  Future<void> dispose() async => _arrivals?.cancel();

  Future<void> _openArrival() async {
    final opening = ++_openings;
    _newestShown = opening;
    _openFromHome(AppRoutes.sharedImage);
    final arrival = await _receiveSharedImage();
    _hasShownArrival = true;
    if (opening < _newestShown) return _discard(arrival);
    _discardHeldPhoto();
    switch (arrival) {
      case null:
        _router.go(AppRoutes.home);
      case SharedImageReceived(:final photo, :final readiness):
        _open(photo, readiness);
      case SharedImageUnreadable():
        _openFailure(PaperFailureKind.serviceProblem);
    }
  }

  void _discard(SharedImageArrival? arrival) {
    if (arrival is SharedImageReceived) _delete(arrival.photo);
  }

  void _open(CapturedPhoto photo, CaptureReadiness readiness) {
    switch (readiness) {
      case CaptureReadinessReady():
        _openFromHome(AppRoutes.previewWith(photo.path, shared: true));
      case CaptureReadinessOffline():
        _heldPhoto = photo;
        _openFailure(PaperFailureKind.offline);
      case CaptureReadinessServiceOff():
        _heldPhoto = photo;
        _openFailure(PaperFailureKind.serviceProblem);
    }
  }

  void _openFailure(PaperFailureKind kind) =>
      _openFromHome(AppRoutes.paperFailureWith(kind, shared: true));

  void _openFromHome(String location) {
    _router.go(AppRoutes.home);
    unawaited(_router.push(location));
  }

  void _discardHeldPhoto() {
    final photo = _heldPhoto;
    _heldPhoto = null;
    if (photo != null) _delete(photo);
  }

  void _delete(CapturedPhoto photo) => unawaited(_cleanupFiles([photo.path]));
}
