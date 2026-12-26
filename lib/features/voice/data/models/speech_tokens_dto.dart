import '../../domain/entities/speech_script.dart';
import '../../domain/entities/voice_segment.dart';

const String kSpeechSchemaVersion = '1.0';

final class SpeechTokensRequestDto {
  const SpeechTokensRequestDto(this.segments);

  final List<VoiceSegment> segments;

  Map<String, dynamic> toJson() => {
    'speech_schema_version': kSpeechSchemaVersion,
    'cards': [
      for (final segment in segments) {'id': segment.id, 'text': segment.text},
    ],
  };
}

final class SpeechTokensResponseDto {
  const SpeechTokensResponseDto({
    required this.schemaVersion,
    required this.cards,
  });

  factory SpeechTokensResponseDto.fromJson(Object? json) => switch (json) {
    {
      'speech_schema_version': kSpeechSchemaVersion,
      'cards': final List<dynamic> cards,
    } =>
      SpeechTokensResponseDto(
        schemaVersion: kSpeechSchemaVersion,
        cards: List.unmodifiable(cards.map(SpeechCardDto.fromJson)),
      ),
    _ => throw const FormatException('speech tokens body'),
  };

  final String schemaVersion;
  final List<SpeechCardDto> cards;

  SpeechScript toEntity() => SpeechScript(
    schemaVersion: schemaVersion,
    cards: List.unmodifiable(cards.map((card) => card.toEntity())),
  );
}

final class SpeechCardDto {
  const SpeechCardDto({required this.id, required this.sentences});

  factory SpeechCardDto.fromJson(Object? json) => switch (json) {
    {'id': final String id, 'sentences': final List<dynamic> sentences} =>
      SpeechCardDto(
        id: id,
        sentences: List.unmodifiable(sentences.map(SpeechSentenceDto.fromJson)),
      ),
    _ => throw const FormatException('speech card'),
  };

  final String id;
  final List<SpeechSentenceDto> sentences;

  SpeechCard toEntity() => SpeechCard(
    id: id,
    sentences: List.unmodifiable(sentences.map((s) => s.toEntity())),
  );
}

final class SpeechSentenceDto {
  const SpeechSentenceDto({required this.tokens, required this.stress});

  factory SpeechSentenceDto.fromJson(Object? json) {
    if (json case {
      'tokens': final List<dynamic> rawTokens,
      'stress': final List<dynamic> rawStress,
    }) {
      final tokens = _wholeNumbersUpTo(_lastSymbolId, rawTokens);
      final stress = _wholeNumbersUpTo(_highestStress, rawStress);
      final isReadable =
          tokens.length >= _fewestTokens &&
          tokens.length <= _mostTokens &&
          tokens.first == _startToken &&
          tokens.last == _endToken &&
          stress.length == tokens.length;
      if (isReadable) return SpeechSentenceDto(tokens: tokens, stress: stress);
    }
    throw const FormatException('speech sentence');
  }

  static const int _startToken = 1;
  static const int _endToken = 2;
  static const int _lastSymbolId = 83;
  static const int _highestStress = 2;
  static const int _fewestTokens = 3;
  static const int _mostTokens = 500;

  final List<int> tokens;
  final List<int> stress;

  SpeechSentence toEntity() => SpeechSentence(tokens: tokens, stress: stress);

  static List<int> _wholeNumbersUpTo(int highest, List<dynamic> values) =>
      List.unmodifiable(
        values.map(
          (value) => value is int && value >= 0 && value <= highest
              ? value
              : throw const FormatException('speech number'),
        ),
      );
}
