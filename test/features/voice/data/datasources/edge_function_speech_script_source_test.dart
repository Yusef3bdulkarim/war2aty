import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/features/voice/data/datasources/edge_function_speech_script_source.dart';
import 'package:war2aty/features/voice/domain/entities/voice_segment.dart';

final class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this.respond);

  final ResponseBody Function() respond;
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return respond();
  }

  @override
  void close({bool force = false}) {}
}

final class _SilentAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => Completer<ResponseBody>().future;

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Map<String, Object> _sentence(List<num> tokens, [List<num>? stress]) => {
  'tokens': tokens,
  'stress': stress ?? List.filled(tokens.length, 0),
};

Map<String, Object> _body(List<Object> cards, {String version = '1.0'}) => {
  'speech_schema_version': version,
  'cards': cards,
};

Map<String, Object> _card(String id, [List<Object> sentences = const []]) => {
  'id': id,
  'sentences': sentences,
};

void main() {
  const page = [
    VoiceSegment(id: 'explain', text: 'المبلغ ٢٥٠ جنيه'),
    VoiceSegment(id: 'todo', text: '  '),
    VoiceSegment(id: 'date', text: '☎'),
  ];

  (EdgeFunctionSpeechScriptSource, _ScriptedAdapter) sourceAnswering(
    ResponseBody Function() respond,
  ) {
    final adapter = _ScriptedAdapter(respond);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/functions/v1'))
      ..httpClientAdapter = adapter;
    return (EdgeFunctionSpeechScriptSource(dio), adapter);
  }

  test(
    'asks for the cards that say something and reads their tokens',
    () async {
      final (source, adapter) = sourceAnswering(
        () => _json(
          200,
          _body([
            _card('explain', [
              _sentence([1, 83, 2], [0, 2, 0]),
            ]),
            _card('date'),
          ]),
        ),
      );

      final script = (await source.fetch(page)).valueOrNull!;

      expect(adapter.request!.path, kSpeechTokensPath);
      expect(adapter.request!.data, {
        'speech_schema_version': '1.0',
        'cards': [
          {'id': 'explain', 'text': 'المبلغ ٢٥٠ جنيه'},
          {'id': 'date', 'text': '☎'},
        ],
      });
      expect(script.schemaVersion, '1.0');
      expect(script.cards.map((card) => card.id), ['explain', 'date']);
      expect(script.cards.first.sentences.single.tokens, [1, 83, 2]);
      expect(script.cards.first.sentences.single.stress, [0, 2, 0]);
      expect(script.cards.last.sentences, isEmpty);
      expect(script.hasNothingToRead, isFalse);
    },
  );

  test('a page with nothing to say is not sent', () async {
    final (source, adapter) = sourceAnswering(() => _json(200, _body([])));

    final script = (await source.fetch([page[1]])).valueOrNull!;

    expect(script.hasNothingToRead, isTrue);
    expect(adapter.request, isNull);
  });

  group('a malformed answer is refused whole', () {
    Map<String, Object> withSentence(Map<String, Object> sentence) => _body([
      _card('explain', [sentence]),
      _card('date'),
    ]);

    final malformed = <String, Object>{
      'not an object': ['cards'],
      'another version': _body([
        _card('explain'),
        _card('date'),
      ], version: '1.1'),
      'a missing card': _body([_card('explain')]),
      'cards out of order': _body([_card('date'), _card('explain')]),
      'no sentences list': _body([
        {'id': 'explain'},
        _card('date'),
      ]),
      'an id outside the table': withSentence(_sentence([1, 84, 2])),
      'a fractional token': withSentence(_sentence([1, 5.5, 2])),
      'no start token': withSentence(_sentence([5, 5, 2])),
      'no end token': withSentence(_sentence([1, 5, 5])),
      'too few tokens': withSentence(_sentence([1, 2])),
      'too many tokens': withSentence(
        _sentence([1, ...List.filled(499, 5), 2]),
      ),
      'stress of another length': withSentence(_sentence([1, 5, 2], [0, 1])),
      'an unknown stress': withSentence(_sentence([1, 5, 2], [0, 3, 0])),
    };

    for (final MapEntry(key: name, value: body) in malformed.entries) {
      test(name, () async {
        final (source, _) = sourceAnswering(() => _json(200, body));

        final result = await source.fetch(page);

        expect(result.failureOrNull, const VoiceServiceFailure());
      });
    }
  });

  test('a refusal is a voice failure, never a paper failure', () async {
    final (source, _) = sourceAnswering(
      () => _json(503, {
        'error': {'code': 'ANALYSIS_DISABLED', 'message': 'off'},
      }),
    );

    final result = await source.fetch(page);

    expect(result.failureOrNull, const VoiceServiceFailure());
  });

  test('connectivity keeps its own failures', () async {
    Future<AppFailure?> failureOf(DioExceptionType type) async {
      final (source, _) = sourceAnswering(
        () => throw DioException(requestOptions: RequestOptions(), type: type),
      );
      return (await source.fetch(page)).failureOrNull;
    }

    expect(
      await failureOf(DioExceptionType.connectionError),
      isA<NoInternetFailure>(),
    );
    expect(
      await failureOf(DioExceptionType.receiveTimeout),
      isA<RequestTimeoutFailure>(),
    );
    expect(
      await failureOf(DioExceptionType.badCertificate),
      const VoiceServiceFailure(),
    );
  });

  test('a server that keeps the reader waiting is a timeout', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/functions/v1'))
      ..httpClientAdapter = _SilentAdapter();
    final source = EdgeFunctionSpeechScriptSource(
      dio,
      answerWithin: const Duration(milliseconds: 10),
    );

    final result = await source.fetch(page);

    expect(result.failureOrNull, const RequestTimeoutFailure());
  });
}
