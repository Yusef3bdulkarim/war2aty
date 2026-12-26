import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/features/voice/data/services/tiny_voca_audio.dart';
import 'package:war2aty/features/voice/data/services/wav_file.dart';

void main() {
  test('puts a 24 kHz mono 16-bit header before the samples', () {
    final pcm = Uint8List.fromList([1, 2, 3, 4]);

    final wav = wavFileOf(pcm, kTinyVocaFormat);

    final header = ByteData.sublistView(wav, 0, 44);
    expect(String.fromCharCodes(wav, 0, 4), 'RIFF');
    expect(header.getUint32(4, Endian.little), 40);
    expect(String.fromCharCodes(wav, 8, 16), 'WAVEfmt ');
    expect(header.getUint32(16, Endian.little), 16);
    expect(header.getUint16(20, Endian.little), 1);
    expect(header.getUint16(22, Endian.little), 1);
    expect(header.getUint32(24, Endian.little), 24000);
    expect(header.getUint32(28, Endian.little), 48000);
    expect(header.getUint16(32, Endian.little), 2);
    expect(header.getUint16(34, Endian.little), 16);
    expect(String.fromCharCodes(wav, 36, 40), 'data');
    expect(header.getUint32(40, Endian.little), 4);
    expect(wav.sublist(44), pcm);
  });
}
