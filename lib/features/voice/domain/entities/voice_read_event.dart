import '../../../../core/error/app_failure.dart';
import 'speech_script.dart';
import 'spoken_card_span.dart';
import 'voice_engine.dart';
import 'voice_read_outcome.dart';

/// What the app learns while a paper is being read aloud (F37).
///
/// **Both tiers emit this same union.** The tier that served a given read is a
/// detail no screen should have to branch on.
sealed class VoiceReadEvent {
  const VoiceReadEvent();
}

/// A reading began, on [engine].
final class VoiceReadStarted extends VoiceReadEvent {
  const VoiceReadStarted(this.engine);

  final VoiceEngine engine;

  @override
  bool operator ==(Object other) =>
      other is VoiceReadStarted && other.engine == engine;

  @override
  int get hashCode => engine.hashCode;
}

final class VoiceReadScriptReady extends VoiceReadEvent {
  const VoiceReadScriptReady(this.script);

  final SpeechScript script;

  @override
  String toString() => 'VoiceReadScriptReady($script)';
}

/// The segment boundaries known so far. Spans may be interpolated — each says
/// so.
final class VoiceReadSpansResolved extends VoiceReadEvent {
  VoiceReadSpansResolved(List<SpokenCardSpan> spans)
    : spans = List.unmodifiable(spans);

  final List<SpokenCardSpan> spans;

  @override
  String toString() => 'VoiceReadSpansResolved(${spans.length} spans)';
}

/// The reading reached [position], which falls inside [segmentId].
///
/// [segmentId] is `null` before any span covers the position — a gap between
/// segments, or spans not yet resolved — and the screen should hold its current
/// highlight rather than clear it.
final class VoiceReadPositionChanged extends VoiceReadEvent {
  const VoiceReadPositionChanged({required this.position, this.segmentId});

  final Duration position;
  final String? segmentId;

  @override
  bool operator ==(Object other) =>
      other is VoiceReadPositionChanged &&
      other.position == position &&
      other.segmentId == segmentId;

  @override
  int get hashCode => Object.hash(position, segmentId);
}

/// The paper was read to the end.
final class VoiceReadCompleted extends VoiceReadEvent {
  const VoiceReadCompleted(this.outcome);

  final VoiceReadOutcome outcome;

  @override
  String toString() => 'VoiceReadCompleted($outcome)';
}

/// No tier could read the paper.
///
/// Emitted only once every fallback is spent, because a narrator failure that
/// device TTS then covers is not something the user should be told about. By
/// the time this arrives the screen has to say something out loud itself, which
/// is why the fixed voice lines are bundled assets rather than spoken by either
/// engine.
final class VoiceReadFailed extends VoiceReadEvent {
  const VoiceReadFailed(this.failure);

  final AppFailure failure;

  @override
  bool operator ==(Object other) =>
      other is VoiceReadFailed && other.failure == failure;

  @override
  int get hashCode => failure.hashCode;
}
