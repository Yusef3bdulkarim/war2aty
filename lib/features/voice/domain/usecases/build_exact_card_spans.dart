import '../entities/spoken_card_span.dart';

typedef SpokenSentence = ({String cardId, Duration duration});

final class BuildExactCardSpans {
  const BuildExactCardSpans();

  List<SpokenCardSpan> call(Iterable<SpokenSentence> sentencesInOrder) {
    final spans = <SpokenCardSpan>[];
    var elapsed = Duration.zero;

    for (final sentence in sentencesInOrder) {
      final continuesLastCard =
          spans.isNotEmpty && spans.last.segmentId == sentence.cardId;
      final start = continuesLastCard ? spans.removeLast().start : elapsed;
      elapsed += sentence.duration;
      spans.add(
        SpokenCardSpan(
          segmentId: sentence.cardId,
          start: start,
          end: elapsed,
          exact: true,
        ),
      );
    }

    return List.unmodifiable(spans);
  }
}
