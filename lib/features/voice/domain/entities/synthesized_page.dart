import 'dart:typed_data';

import 'pcm_format.dart';
import 'spoken_card_span.dart';

final class SynthesizedPage {
  const SynthesizedPage({
    required this.pcm,
    required this.format,
    required this.speed,
    required this.sentenceEnds,
    required this.spans,
  });

  final Uint8List pcm;
  final PcmFormat format;
  final double speed;
  final List<Duration> sentenceEnds;
  final List<SpokenCardSpan> spans;

  Duration get duration => sentenceEnds.last;

  @override
  String toString() =>
      'SynthesizedPage(${sentenceEnds.length} sentences, $duration)';
}
