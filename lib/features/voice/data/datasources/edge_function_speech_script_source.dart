import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../../../../core/error/app_failure.dart';
import '../../../../core/network/network_failure_mapper.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/speech_script.dart';
import '../../domain/entities/voice_segment.dart';
import '../../domain/services/speech_script_source.dart';
import '../models/speech_tokens_dto.dart';

const String kSpeechTokensPath = '/speech-tokens';

final class EdgeFunctionSpeechScriptSource implements SpeechScriptSource {
  const EdgeFunctionSpeechScriptSource(
    this._dio, {
    Duration answerWithin = const Duration(seconds: 10),
  }) : _answerWithin = answerWithin;

  final Dio _dio;
  final Duration _answerWithin;

  @override
  Future<Result<SpeechScript, AppFailure>> fetch(
    List<VoiceSegment> segments,
  ) async {
    final spoken = [
      for (final segment in segments)
        if (segment.text.trim().isNotEmpty) segment,
    ];
    if (spoken.isEmpty) {
      return const Ok(
        SpeechScript(schemaVersion: kSpeechSchemaVersion, cards: []),
      );
    }

    final Response<dynamic> response;
    final request = CancelToken();
    try {
      response = await _dio
          .post<dynamic>(
            kSpeechTokensPath,
            data: SpeechTokensRequestDto(spoken).toJson(),
            options: Options(validateStatus: (_) => true),
            cancelToken: request,
          )
          .timeout(_answerWithin);
    } on TimeoutException {
      request.cancel();
      return const Err(RequestTimeoutFailure());
    } on DioException catch (exception) {
      return Err(_connectivityOrVoiceFailure(exception));
    }

    if (response.statusCode != 200) return const Err(VoiceServiceFailure());

    try {
      final script = SpeechTokensResponseDto.fromJson(response.data).toEntity();
      final answersWhatWasAsked = listEquals(
        [for (final card in script.cards) card.id],
        [for (final segment in spoken) segment.id],
      );
      return answersWhatWasAsked
          ? Ok(script)
          : const Err(VoiceServiceFailure());
    } on FormatException {
      return const Err(VoiceServiceFailure());
    }
  }

  static AppFailure _connectivityOrVoiceFailure(DioException exception) =>
      switch (failureFromDioException(exception)) {
        final NoInternetFailure offline => offline,
        final RequestTimeoutFailure timeout => timeout,
        _ => const VoiceServiceFailure(),
      };
}
