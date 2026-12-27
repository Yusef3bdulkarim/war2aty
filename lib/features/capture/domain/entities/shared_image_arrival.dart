import 'capture_readiness.dart';
import 'captured_photo.dart';

sealed class SharedImageArrival {
  const SharedImageArrival();
}

final class SharedImageReceived extends SharedImageArrival {
  const SharedImageReceived(this.photo, this.readiness);

  final CapturedPhoto photo;
  final CaptureReadiness readiness;

  @override
  bool operator ==(Object other) =>
      other is SharedImageReceived &&
      other.photo == photo &&
      other.readiness.runtimeType == readiness.runtimeType;

  @override
  int get hashCode => Object.hash(photo, readiness.runtimeType);
}

final class SharedImageUnreadable extends SharedImageArrival {
  const SharedImageUnreadable();
}
