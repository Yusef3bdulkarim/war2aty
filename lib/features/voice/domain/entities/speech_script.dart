import '../../../../core/utils/list_equality.dart';

final class SpeechScript {
  const SpeechScript({required this.schemaVersion, required this.cards});

  final String schemaVersion;
  final List<SpeechCard> cards;

  bool get hasNothingToRead => cards.every((card) => card.sentences.isEmpty);

  List<({String cardId, SpeechSentence sentence})> get sentencesInOrder => [
    for (final card in cards)
      for (final sentence in card.sentences)
        (cardId: card.id, sentence: sentence),
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SpeechScript &&
          other.schemaVersion == schemaVersion &&
          listEquals(other.cards, cards);

  @override
  int get hashCode => Object.hash(schemaVersion, Object.hashAll(cards));

  @override
  String toString() => 'SpeechScript($schemaVersion, ${cards.length} cards)';
}

final class SpeechCard {
  const SpeechCard({required this.id, required this.sentences});

  final String id;
  final List<SpeechSentence> sentences;

  @override
  bool operator ==(Object other) =>
      other is SpeechCard &&
      other.id == id &&
      listEquals(other.sentences, sentences);

  @override
  int get hashCode => Object.hash(id, Object.hashAll(sentences));

  @override
  String toString() => 'SpeechCard(${sentences.length} sentences)';
}

final class SpeechSentence {
  const SpeechSentence({required this.tokens, required this.stress});

  final List<int> tokens;
  final List<int> stress;

  @override
  bool operator ==(Object other) =>
      other is SpeechSentence &&
      listEquals(other.tokens, tokens) &&
      listEquals(other.stress, stress);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(tokens), Object.hashAll(stress));

  @override
  String toString() => 'SpeechSentence(${tokens.length} tokens)';
}
