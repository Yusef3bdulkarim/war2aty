import 'dart:typed_data';

sealed class PaperPhotoState {
  const PaperPhotoState();
}

final class PaperPhotoMissing extends PaperPhotoState {
  const PaperPhotoMissing();
}

final class PaperPhotoReady extends PaperPhotoState {
  const PaperPhotoReady(this.bytes);

  final Uint8List bytes;
}
