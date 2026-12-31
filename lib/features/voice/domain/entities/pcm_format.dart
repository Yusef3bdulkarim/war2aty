final class PcmFormat {
  const PcmFormat({
    required this.sampleRate,
    required this.channels,
    required this.bitsPerSample,
  });

  final int sampleRate;
  final int channels;
  final int bitsPerSample;

  int get bytesPerSecond => sampleRate * channels * (bitsPerSample ~/ 8);

  /// How long [byteCount] bytes of this format take to speak.
  ///
  /// Microseconds rather than milliseconds so that a span boundary computed
  /// from a byte offset does not quantise onto a 1 ms grid; at 48 bytes a
  /// millisecond the rounding would otherwise be visible in a card span.
  Duration durationOfBytes(int byteCount) =>
      Duration(microseconds: byteCount * 1000000 ~/ bytesPerSecond);

  @override
  bool operator ==(Object other) =>
      other is PcmFormat &&
      other.sampleRate == sampleRate &&
      other.channels == channels &&
      other.bitsPerSample == bitsPerSample;

  @override
  int get hashCode => Object.hash(sampleRate, channels, bitsPerSample);

  @override
  String toString() =>
      'PcmFormat(${sampleRate}Hz, ${channels}ch, ${bitsPerSample}bit)';
}
