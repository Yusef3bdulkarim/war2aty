import 'dart:convert';
import 'dart:typed_data';

import '../../domain/entities/pcm_format.dart';

const int _headerBytes = 44;
const int _pcmFormatTag = 1;

Uint8List wavFileOf(Uint8List pcm, PcmFormat format) {
  final header = ByteData(_headerBytes);
  void text(int offset, String value) =>
      header.buffer.asUint8List().setAll(offset, ascii.encode(value));
  void word(int offset, int value) =>
      header.setUint32(offset, value, Endian.little);
  void half(int offset, int value) =>
      header.setUint16(offset, value, Endian.little);

  text(0, 'RIFF');
  word(4, _headerBytes - 8 + pcm.length);
  text(8, 'WAVEfmt ');
  word(16, 16);
  half(20, _pcmFormatTag);
  half(22, format.channels);
  word(24, format.sampleRate);
  word(28, format.bytesPerSecond);
  half(32, format.channels * format.bitsPerSample ~/ 8);
  half(34, format.bitsPerSample);
  text(36, 'data');
  word(40, pcm.length);

  return Uint8List(_headerBytes + pcm.length)
    ..setAll(0, header.buffer.asUint8List())
    ..setAll(_headerBytes, pcm);
}
