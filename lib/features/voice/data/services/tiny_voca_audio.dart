import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/entities/pcm_format.dart';

const PcmFormat kTinyVocaFormat = PcmFormat(
  sampleRate: 24000,
  channels: 1,
  bitsPerSample: 16,
);

const int _samplesPerFrame = 256;
const double _loudestPeak = 0.95;
const int _fullScale = 32767;

Uint8List pcm16FromSamples(Float32List samples) {
  var peak = 0.0;
  for (final sample in samples) {
    peak = math.max(peak, sample.abs());
  }
  final scale = _fullScale * (peak > _loudestPeak ? _loudestPeak / peak : 1);

  final pcm = Int16List(samples.length);
  for (var i = 0; i < samples.length; i++) {
    pcm[i] = (samples[i] * scale).round();
  }
  return pcm.buffer.asUint8List();
}

List<Duration> durationsFromFrames(List<int> framesPerToken) =>
    List.unmodifiable(
      framesPerToken.map(
        (frames) => Duration(
          microseconds:
              frames *
              _samplesPerFrame *
              Duration.microsecondsPerSecond ~/
              kTinyVocaFormat.sampleRate,
        ),
      ),
    );
