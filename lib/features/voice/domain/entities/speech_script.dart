final class SpeechScript {
  const SpeechScript({required this.schemaVersion, required this.cards});

  final String schemaVersion;
  final List<SpeechCard> cards;

  bool get hasNothingToRead => cards.every((card) => card.sentences.isEmpty);

  @override
  String toString() => 'SpeechScript($schemaVersion, ${cards.length} cards)';
}

final class SpeechCard {
  const SpeechCard({required this.id, required this.sentences});

  final String id;
  final List<SpeechSentence> sentences;

  @override
  String toString() => 'SpeechCard(${sentences.length} sentences)';
}

final class SpeechSentence {
  const SpeechSentence({required this.tokens, required this.stress});

  final List<int> tokens;
  final List<int> stress;

  @override
  String toString() => 'SpeechSentence(${tokens.length} tokens)';
}
