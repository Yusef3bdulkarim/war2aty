import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/features/intro_video/domain/entities/film_sound.dart';
import 'package:war2aty/features/intro_video/domain/entities/video_scene.dart';
import 'package:war2aty/features/intro_video/domain/usecases/keep_screen_on.dart';
import 'package:war2aty/features/intro_video/domain/usecases/play_film_sound.dart';
import 'package:war2aty/features/intro_video/presentation/cubit/video_player_cubit.dart';
import 'package:war2aty/features/intro_video/presentation/cubit/video_player_state.dart';

import '../../../../support/fakes.dart';
import '../../../../support/voice_fakes.dart';
import '../../intro_video_fakes.dart';

void main() {
  late FakeFixedLinePlayer lines;
  late FakeFilmSoundPlayer sounds;
  late FakeScreenWake screen;
  late VideoPlayerCubit cubit;

  setUp(() {
    lines = FakeFixedLinePlayer()..playToEndGate = Completer<void>();
    sounds = FakeFilmSoundPlayer();
    screen = FakeScreenWake();
    cubit = VideoPlayerCubit(
      speak: speakerThrough(lines),
      playSound: PlayFilmSound(sounds),
      keepScreenOn: KeepScreenOn(screen),
      getNarratorVoice: GetNarratorVoice(FakeNarratorVoiceStore()),
      scenes: const [VideoScene.app, VideoScene.openCamera],
    );
  });

  tearDown(() => cubit.close());

  VideoPlayerShowing showing() => cubit.state as VideoPlayerShowing;

  Future<void> endLine() async {
    final gate = lines.playToEndGate!;
    lines.playToEndGate = Completer<void>();
    gate.complete();
    await pumpEventQueue();
  }

  Future<void> endScene() async {
    cubit.motionEnded(showing().index);
    await endLine();
  }

  test('the sounds are ready before the first one is reached', () async {
    await cubit.start();

    expect(sounds.prepareCount, 1);
  });

  test('a sound the film reaches is played', () async {
    await cubit.start();

    cubit.soundReached(FilmSound.shutter);

    expect(sounds.played, [FilmSound.shutter]);
  });

  test('nothing sounds after the video was skipped', () async {
    await cubit.start();
    cubit.skip();

    cubit.soundReached(FilmSound.tap);

    expect(sounds.played, isEmpty);
  });

  test('closing the video releases its sounds', () async {
    await cubit.start();

    await cubit.close();

    expect(sounds.disposeCount, 1);
  });

  test('the screen stays on only while the video plays', () async {
    await cubit.start();
    expect(screen.isOn, isTrue);

    cubit.togglePause();
    expect(screen.isOn, isFalse);

    cubit.togglePause();
    expect(screen.isOn, isTrue);

    cubit.skip();
    expect(screen.isOn, isFalse);
  });

  test('the first scene is spoken when the video starts', () async {
    await cubit.start();

    expect(showing().scene, VideoScene.app);
    expect(lines.played.single, endsWith('/video_app.m4a'));
  });

  test('a scene waits for its line after its motion ends', () async {
    await cubit.start();

    cubit.motionEnded(0);
    await pumpEventQueue();

    expect(showing().index, 0);
  });

  test('a scene waits for its motion after its line ends', () async {
    await cubit.start();

    await endLine();

    expect(showing().index, 0);
  });

  test('the next scene comes when both the line and the motion end', () async {
    await cubit.start();

    await endScene();

    expect(showing().scene, VideoScene.openCamera);
    expect(lines.played.last, endsWith('/video_open_camera.m4a'));
  });

  test('the end of a motion that already left the screen is ignored', () async {
    await cubit.start();
    await endScene();

    cubit.motionEnded(0);
    await endLine();

    expect(showing().index, 1);
  });

  test('the video ends after its last scene', () async {
    await cubit.start();
    await endScene();
    await endScene();

    expect(cubit.state, const VideoPlayerEnded());
  });

  test(
    'a line that cannot be played leaves the motion to time the scene',
    () async {
      lines
        ..playToEndGate = null
        ..failure = const AudioPlaybackFailure();
      await cubit.start();
      await pumpEventQueue();
      expect(showing().index, 0);

      cubit.motionEnded(0);

      expect(showing().index, 1);
    },
  );

  test('skipping ends the video and stops the voice', () async {
    await cubit.start();

    cubit.skip();
    await pumpEventQueue();

    expect(cubit.state, const VideoPlayerEnded());
    expect(lines.playing, isNull);
  });

  test('pausing holds the line and pressing again resumes it', () async {
    await cubit.start();

    cubit.togglePause();
    expect(showing().isPaused, isTrue);
    expect(lines.isPaused, isTrue);

    cubit.togglePause();
    expect(showing().isPaused, isFalse);
    expect(lines.isPaused, isFalse);
  });

  test('leaving the app pauses the video and coming back resumes it', () async {
    await cubit.start();

    cubit.appHidden();
    expect(showing().isPaused, isTrue);

    cubit.appShown();
    expect(showing().isPaused, isFalse);
  });

  test('coming back does not resume a video the user paused', () async {
    await cubit.start();
    cubit
      ..togglePause()
      ..appHidden()
      ..appShown();

    expect(showing().isPaused, isTrue);
  });

  test('a video left before its first line speaks only on return', () async {
    final starting = cubit.start();
    cubit.appHidden();
    await starting;
    expect(lines.played, isEmpty);

    cubit.appShown();
    await pumpEventQueue();

    expect(lines.played, hasLength(1));
  });

  test('closing the page stops the voice', () async {
    await cubit.start();

    await cubit.close();

    expect(lines.playing, isNull);
  });
}
