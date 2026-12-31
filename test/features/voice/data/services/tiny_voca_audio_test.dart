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

  test('ordinary speech is raised threefold, as 16-bit little-endian', () {
    expect(pcmValues([0, 0.2, -0.2]), [0, 19660, -19660]);
  });

  test('a loud peak is rounded off below full scale, never wrapped', () {
    final [loud, louder, negative] = pcmValues([0.3, 1.9, -1.9]);

    expect(loud, inInclusiveRange(22937, 29490));
    expect(louder, inInclusiveRange(loud, 32767));
    expect(negative, -louder);
  });

  test('frames become time at 256 samples each', () {
    expect(durationsFromFrames([0, 3, 75]), const [
      Duration.zero,
      Duration(milliseconds: 32),
      Duration(milliseconds: 800),
    ]);
  });
}
