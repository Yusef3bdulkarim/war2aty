import '../../../../core/utils/list_equality.dart';
import 'spoken_card_span.dart';
import 'voice_engine.dart';

/// What a finished reading left behind (F37).
///
/// This is the record a saved paper is built from (F38), so it answers the two
/// questions a later replay actually asks: is there a file to play, and can the
/// reading be trusted.
final class VoiceReadOutcome {
  VoiceReadOutcome({
    required this.engine,
    required this.duration,
    required this.verified,
    required this.audioSaved,
    required List<SpokenCardSpan> spans,
  }) : spans = List.unmodifiable(spans);

  final VoiceEngine engine;
  final Duration duration;

  final bool verified;

  final bool audioSaved;

  /// Where each segment fell on the audio's timeline, in page order.
  ///
  /// Empty is valid — a read can succeed with nothing aligned. Each span says
  /// whether it was measured or interpolated.
  final List<SpokenCardSpan> spans;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VoiceReadOutcome &&
          other.engine == engine &&
          other.duration == duration &&
          other.verified == verified &&
          other.audioSaved == audioSaved &&
          listEquals(other.spans, spans);

  @override
  int get hashCode => Object.hash(
    engine,
    duration,
    verified,
    audioSaved,
    Object.hashAll(spans),
  );

  @override
  String toString() =>
      'VoiceReadOutcome($engine, $duration, verified: $verified, '
      'audioSaved: $audioSaved, ${spans.length} spans)';
}
