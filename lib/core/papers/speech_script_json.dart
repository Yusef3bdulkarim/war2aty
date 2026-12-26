import 'dart:convert';

import '../../features/voice/data/models/speech_tokens_dto.dart';
import '../../features/voice/domain/entities/speech_script.dart';

String speechScriptToJson(SpeechScript script) => jsonEncode({
  'speech_schema_version': script.schemaVersion,
  'cards': [
    for (final card in script.cards)
      {
        'id': card.id,
        'sentences': [
          for (final sentence in card.sentences)
            {'tokens': sentence.tokens, 'stress': sentence.stress},
        ],
      },
  ],
});

SpeechScript? readableSpeechScriptOf(String? json) {
  if (json == null) return null;
  try {
    return SpeechTokensResponseDto.fromJson(jsonDecode(json)).toEntity();
  } on FormatException {
    return null;
  }
}
