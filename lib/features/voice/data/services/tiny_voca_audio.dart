import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/entities/pcm_format.dart';

const PcmFormat kTinyVocaFormat = PcmFormat(
  sampleRate: 24000,
  channels: 1,
  bitsPerSample: 16,
);

const int _samplesPerFrame = 256;
const double _gainToSpokenLoudness = 3;
const double _limiterKnee = 0.7;
const int _fullScale = 32767;

Uint8List pcm16FromSamples(Float32List samples) {
  final pcm = Int16List(samples.length);
  for (var i = 0; i < samples.length; i++) {
    pcm[i] = (_softlyLimited(samples[i] * _gainToSpokenLoudness) * _fullScale)
        .round();
  }
  return pcm.buffer.asUint8List();
}

double _softlyLimited(double sample) {
  final level = sample.abs();
  if (level <= _limiterKnee) return sample;
  const headroom = 1 - _limiterKnee;
  final decay = math.exp(-2 * (level - _limiterKnee) / headroom);
  final limited = _limiterKnee + headroom * (1 - decay) / (1 + decay);
  return sample.isNegative ? -limited : limited;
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
