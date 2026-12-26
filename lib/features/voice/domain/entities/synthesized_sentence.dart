import 'dart:typed_data';

import 'pcm_format.dart';

final class SynthesizedSentence {
  const SynthesizedSentence({
    required this.pcm,
    required this.format,
    required this.tokenDurations,
  });

  final Uint8List pcm;
  final PcmFormat format;
  final List<Duration> tokenDurations;

  Duration get duration => format.durationOfBytes(pcm.lengthInBytes);

  @override
  String toString() =>
      'SynthesizedSentence(${pcm.lengthInBytes} bytes, $duration)';
}
