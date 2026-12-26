import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/features/voice/domain/entities/spoken_card_span.dart';
import 'package:war2aty/features/voice/domain/usecases/build_exact_card_spans.dart';

void main() {
  const buildSpans = BuildExactCardSpans();
  const sentences = <SpokenSentence>[
    (cardId: 'explain', duration: Duration(seconds: 2)),
    (cardId: 'explain', duration: Duration(milliseconds: 1500)),
    (cardId: 'date', duration: Duration(milliseconds: 800)),
  ];

  test('every card runs from its first sentence to its last', () {
    expect(buildSpans(sentences), const [
      SpokenCardSpan(
        segmentId: 'explain',
        start: Duration.zero,
        end: Duration(milliseconds: 3500),
        exact: true,
      ),
      SpokenCardSpan(
        segmentId: 'date',
        start: Duration(milliseconds: 3500),
        end: Duration(milliseconds: 4300),
        exact: true,
      ),
    ]);
  });

  test('a later sentence never moves the cards already placed', () {
    expect(buildSpans(sentences.take(2)), buildSpans(sentences).take(1));
  });

  test('nothing spoken gives no spans', () {
    expect(buildSpans(const []), isEmpty);
  });
}
