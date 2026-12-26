import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/features/voice/data/services/tiny_voca_audio.dart';

void main() {
  List<int> pcmValues(List<double> samples) {
    final bytes = ByteData.sublistView(
      pcm16FromSamples(Float32List.fromList(samples)),
    );
    return [
      for (var i = 0; i < bytes.lengthInBytes; i += 2)
        bytes.getInt16(i, Endian.little),
    ];
  }

  test('ordinary speech keeps its level, as 16-bit little-endian', () {
    expect(pcmValues([0, 0.5, -0.5]), [0, 16384, -16384]);
  });

  test('a sentence that would clip is scaled down as a whole', () {
    expect(pcmValues([1.9, -0.95]), [31129, -15564]);
  });

  test('frames become time at 256 samples each', () {
    expect(durationsFromFrames([0, 3, 75]), const [
      Duration.zero,
      Duration(milliseconds: 32),
      Duration(milliseconds: 800),
    ]);
  });
}
