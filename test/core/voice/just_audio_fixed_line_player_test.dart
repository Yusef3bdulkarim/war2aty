import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/voice/just_audio_fixed_line_player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const globalChannel = MethodChannel('com.ryanheise.just_audio.methods');
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  final playerIds = <String>[];
  final eventSinks = <String, MockStreamHandlerEventSink>{};
  final playerCalls = <String>[];

  Map<String, dynamic> stateEvent(int processingState) => <String, dynamic>{
    'processingState': processingState,
    'updateTime': DateTime.now().millisecondsSinceEpoch,
    'updatePosition': 0,
    'bufferedPosition': 0,
    'duration': -1,
    'icyMetadata': null,
    'currentIndex': null,
    'androidAudioSessionId': null,
    'errorCode': null,
    'errorMessage': null,
  };

  Map<String, dynamic> readyEvent() => stateEvent(3);
  Map<String, dynamic> completedEvent() => stateEvent(4);

  var failNextLoad = false;

  setUp(() {
    playerIds.clear();
    eventSinks.clear();
    playerCalls.clear();
    failNextLoad = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          pathProviderChannel,
          (call) async => Directory.systemTemp.createTempSync().path,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(globalChannel, (call) async {
          if (call.method == 'disposeAllPlayers') return <String, dynamic>{};
          if (call.method == 'init') {
            final id = (call.arguments as Map)['id'] as String;
            playerIds.add(id);
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                .setMockMethodCallHandler(
                  MethodChannel('com.ryanheise.just_audio.methods.$id'),
                  (playerCall) async {
                    playerCalls.add(playerCall.method);
                    if (playerCall.method == 'load') {
                      if (failNextLoad) {
                        throw PlatformException(
                          code: 'UNSUPPORTED',
                          message: 'test environment',
                        );
                      }
                      return <String, dynamic>{'duration': -1};
                    }
                    return <String, dynamic>{};
                  },
                );
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                .setMockStreamHandler(
                  EventChannel('com.ryanheise.just_audio.events.$id'),
                  MockStreamHandler.inline(
                    onListen: (args, events) {
                      eventSinks[id] = events;
                    },
                  ),
                );
            return <String, dynamic>{};
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(globalChannel, null);
    for (final id in playerIds) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            MethodChannel('com.ryanheise.just_audio.methods.$id'),
            null,
          );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            EventChannel('com.ryanheise.just_audio.events.$id'),
            null,
          );
    }
  });

  group('JustAudioFixedLinePlayer.playToEnd', () {
    final owner = Object();

    test('completes when the line reaches its natural end', () async {
      final player = JustAudioFixedLinePlayer();

      final future = player.playToEnd(
        'assets/voice_lines/female/waiting_reading.m4a',
        owner: owner,
      );
      await pumpEventQueue();

      final id = playerIds.single;
      eventSinks[id]!.success(completedEvent());

      final result = await future;
      expect(result.isOk, isTrue);

      await player.dispose();
    });

    test('completes when its owner stops it mid-playback', () async {
      final player = JustAudioFixedLinePlayer();

      final future = player.playToEnd(
        'assets/voice_lines/female/waiting_reading.m4a',
        owner: owner,
      );
      await pumpEventQueue();

      await player.stop(owner: owner);

      final result = await future;
      expect(result.isOk, isTrue);

      await player.dispose();
    });

    test('keeps playing when a different owner asks to stop', () async {
      final player = JustAudioFixedLinePlayer();
      var finished = false;

      unawaited(
        player
            .playToEnd(
              'assets/voice_lines/female/waiting_reading.m4a',
              owner: owner,
            )
            .then((_) => finished = true),
      );
      await pumpEventQueue();

      await player.stop(owner: Object());
      await pumpEventQueue();

      expect(finished, isFalse);

      await player.stop(owner: owner);
      await player.dispose();
    });

    test(
      'returns AudioPlaybackFailure on a load failure, never hangs',
      () async {
        failNextLoad = true;
        final player = JustAudioFixedLinePlayer();

        final result = await player.playToEnd(
          'assets/voice_lines/female/waiting_reading.m4a',
          owner: owner,
        );

        expect(result.failureOrNull, isA<AudioPlaybackFailure>());

        await player.dispose();
      },
    );

    Future<void> finishLoading() async {
      await pumpEventQueue();
      eventSinks[playerIds.single]!.success(readyEvent());
      await pumpEventQueue();
    }

    JustAudioFixedLinePlayer playerWithoutSession() => JustAudioFixedLinePlayer(
      player: AudioPlayer(handleAudioSessionActivation: false),
    );

    Future<(JustAudioFixedLinePlayer, List<bool>)> startLine() async {
      final player = playerWithoutSession();
      final ends = <bool>[];
      unawaited(
        player
            .playToEnd(
              'assets/voice_lines/female/video_paper.m4a',
              owner: owner,
            )
            .then((result) => ends.add(result.isOk)),
      );
      await finishLoading();
      return (player, ends);
    }

    test('a paused line has not ended', () async {
      final (player, ends) = await startLine();

      await player.pause(owner: owner);
      await pumpEventQueue();

      expect(playerCalls, contains('pause'));
      expect(ends, isEmpty);

      await player.dispose();
    });

    test('a resumed line plays on and ends at its natural end', () async {
      final (player, ends) = await startLine();
      await player.pause(owner: owner);
      await pumpEventQueue();
      playerCalls.clear();

      await player.resume(owner: owner);
      await pumpEventQueue();
      expect(playerCalls, contains('play'));

      eventSinks[playerIds.single]!.success(completedEvent());
      await pumpEventQueue();
      expect(ends, [true]);

      await player.dispose();
    });

    test('a line paused while it loads stays silent until resumed', () async {
      final player = playerWithoutSession();
      unawaited(
        player.playToEnd(
          'assets/voice_lines/female/video_paper.m4a',
          owner: owner,
        ),
      );
      await player.pause(owner: owner);
      await finishLoading();
      expect(playerCalls, isNot(contains('play')));

      await player.resume(owner: owner);
      await pumpEventQueue();
      expect(playerCalls, contains('play'));

      await player.dispose();
    });

    test('a different owner cannot pause the line', () async {
      final (player, _) = await startLine();

      await player.pause(owner: Object());
      await pumpEventQueue();

      expect(playerCalls, isNot(contains('pause')));

      await player.dispose();
    });
  });
}
