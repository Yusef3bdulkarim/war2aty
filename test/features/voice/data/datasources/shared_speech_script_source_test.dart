import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/features/voice/data/datasources/shared_speech_script_source.dart';
import 'package:war2aty/features/voice/domain/entities/voice_segment.dart';

import '../../../../support/voice_fakes.dart';

void main() {
  late FakeSpeechScriptSource server;
  late SharedSpeechScriptSource scripts;

  setUp(() {
    server = FakeSpeechScriptSource();
    scripts = SharedSpeechScriptSource(server);
  });

  List<VoiceSegment> page(String text) => [
    VoiceSegment(id: 'explain', text: text),
  ];

  test('two readers of the same page share one request', () async {
    server.hold = Completer<void>();
    final early = scripts.fetch(page('فاتورة'));
    final joined = scripts.fetch(page('فاتورة'));
    server.hold!.complete();

    expect((await early).valueOrNull, same((await joined).valueOrNull));
    expect(server.fetches, 1);
  });

  test('another page sends its own request', () async {
    await scripts.fetch(page('فاتورة'));
    await scripts.fetch(page('عقد'));

    expect(server.fetches, 2);
  });

  test('a failed request is not remembered', () async {
    server.failure = const NoInternetFailure();
    final failed = await scripts.fetch(page('فاتورة'));
    server.failure = null;
    final retried = await scripts.fetch(page('فاتورة'));

    expect(failed.failureOrNull, const NoInternetFailure());
    expect(retried.isOk, isTrue);
  });

  test('a request that throws is not remembered', () async {
    server.throwsOnFetch = true;
    await expectLater(scripts.fetch(page('فاتورة')), throwsStateError);
    server.throwsOnFetch = false;

    expect((await scripts.fetch(page('فاتورة'))).isOk, isTrue);
  });
}
