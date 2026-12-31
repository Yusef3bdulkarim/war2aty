import 'dart:typed_data';

const _pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
const _pngMetadataChunks = {'eXIf', 'tEXt', 'zTXt', 'iTXt'};

const _jpegMarkerStart = 0xFF;
const _jpegStartOfImage = 0xD8;
const _jpegStartOfScan = 0xDA;
const _jpegComment = 0xFE;
const _jpegFirstAppSegment = 0xE0;
const _jpegLastAppSegment = 0xEF;
const _jpegHarmlessAppSegments = {0xE0, 0xE2, 0xEE};

bool isFreeOfMetadata(Uint8List bytes) {
  if (_isJpeg(bytes)) return _isJpegFreeOfMetadata(bytes);
  if (_isPng(bytes)) return _isPngFreeOfMetadata(bytes);
  return false;
}

bool _isJpeg(Uint8List bytes) =>
    bytes.length > 3 &&
    bytes[0] == _jpegMarkerStart &&
    bytes[1] == _jpegStartOfImage;

bool _isPng(Uint8List bytes) {
  if (bytes.length < _pngSignature.length) return false;
  for (var i = 0; i < _pngSignature.length; i++) {
    if (bytes[i] != _pngSignature[i]) return false;
  }
  return true;
}

bool _isJpegFreeOfMetadata(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  var offset = 2;
  while (offset + 4 <= bytes.length) {
    if (bytes[offset] != _jpegMarkerStart) return false;
    final marker = bytes[offset + 1];
    if (marker == _jpegMarkerStart) {
      offset++;
      continue;
    }
    if (marker == _jpegStartOfScan) return true;
    if (_isJpegMetadata(marker)) return false;
    offset += 2 + data.getUint16(offset + 2);
  }
  return false;
}

bool _isJpegMetadata(int marker) =>
    marker == _jpegComment ||
    (marker >= _jpegFirstAppSegment &&
        marker <= _jpegLastAppSegment &&
        !_jpegHarmlessAppSegments.contains(marker));

bool _isPngFreeOfMetadata(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  var offset = _pngSignature.length;
  while (offset + 8 <= bytes.length) {
    final type = String.fromCharCodes(bytes, offset + 4, offset + 8);
    if (type == 'IEND') return true;
    if (_pngMetadataChunks.contains(type)) return false;
    offset += 12 + data.getUint32(offset);
  }
  return false;
}
