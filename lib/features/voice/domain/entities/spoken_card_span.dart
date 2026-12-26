/// When one segment of the page is spoken, on the audio's own timeline (F37).
///
/// Produced so the result screen (F40) can highlight and auto-scroll to the
/// segment being read, and jump to one the user taps.
///
/// [exact] is false when the span is interpolated rather than measured.
final class SpokenCardSpan {
  const SpokenCardSpan({
    required this.segmentId,
    required this.start,
    required this.end,
    required this.exact,
  });

  final String segmentId;
  final Duration start;
  final Duration end;
  final bool exact;

  Duration get duration => end - start;

  bool contains(Duration position) => position >= start && position < end;

  @override
  bool operator ==(Object other) =>
      other is SpokenCardSpan &&
      other.segmentId == segmentId &&
      other.start == start &&
      other.end == end &&
      other.exact == exact;

  @override
  int get hashCode => Object.hash(segmentId, start, end, exact);

  @override
  String toString() => 'SpokenCardSpan($segmentId, $start-$end, exact: $exact)';
}
