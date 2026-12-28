import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/voice/usecases/get_narrator_voice.dart';
import '../../../../core/voice/usecases/speak_fixed_line.dart';
import '../../../voice/domain/entities/narrator_voice.dart';
import '../../domain/entities/film_sound.dart';
import '../../domain/entities/video_scene.dart';
import '../../domain/usecases/keep_screen_on.dart';
import '../../domain/usecases/play_film_sound.dart';
import 'video_player_state.dart';

final class VideoPlayerCubit extends Cubit<VideoPlayerState> {
  VideoPlayerCubit({
    required SpeakFixedLine speak,
    required PlayFilmSound playSound,
    required KeepScreenOn keepScreenOn,
    required GetNarratorVoice getNarratorVoice,
    required List<VideoScene> scenes,
  }) : _speak = speak,
       _playSound = playSound,
       _keepScreenOn = keepScreenOn,
       _getNarratorVoice = getNarratorVoice,
       _scenes = scenes,
       super(
         VideoPlayerShowing(
           scene: scenes.first,
           index: 0,
           count: scenes.length,
         ),
       );

  final SpeakFixedLine _speak;
  final PlayFilmSound _playSound;
  final KeepScreenOn _keepScreenOn;
  final GetNarratorVoice _getNarratorVoice;
  final List<VideoScene> _scenes;

  NarratorVoice? _voice;
  bool _pausedByUser = false;
  bool _isHidden = false;
  bool _lineStarted = false;
  bool _lineEnded = false;
  bool _motionEnded = false;

  Future<void> start() async {
    unawaited(_playSound.prepare());
    unawaited(_keepScreenOn(isOn: true));
    _voice = await _getNarratorVoice();
    _speakSceneLine();
  }

  void togglePause() {
    _pausedByUser = !_pausedByUser;
    _applyPause();
  }

  void appHidden() {
    _isHidden = true;
    _applyPause();
  }

  void appShown() {
    _isHidden = false;
    _applyPause();
  }

  void motionEnded(int index) {
    final current = state;
    if (current is! VideoPlayerShowing || current.index != index) return;
    _motionEnded = true;
    _advanceWhenSceneIsOver();
  }

  void soundReached(FilmSound sound) {
    if (state is VideoPlayerShowing) unawaited(_playSound(sound));
  }

  void skip() => _end();

  void _applyPause() {
    final current = state;
    if (current is! VideoPlayerShowing) return;
    final isPaused = _pausedByUser || _isHidden;
    if (isPaused == current.isPaused) return;
    emit(current.withPaused(isPaused: isPaused));
    unawaited(_keepScreenOn(isOn: !isPaused));
    if (isPaused) {
      unawaited(_speak.pause());
    } else if (_lineStarted) {
      unawaited(_speak.resume());
    } else {
      _speakSceneLine();
    }
  }

  void _speakSceneLine() {
    final current = state;
    final voice = _voice;
    if (isClosed || voice == null || _lineStarted) return;
    if (current is! VideoPlayerShowing || current.isPaused) return;
    _lineStarted = true;
    unawaited(_speakToEnd(current, voice));
  }

  Future<void> _speakToEnd(
    VideoPlayerShowing spoken,
    NarratorVoice voice,
  ) async {
    await _speak.playToEnd(spoken.scene.line, voice: voice);
    final current = state;
    if (isClosed || current is! VideoPlayerShowing) return;
    if (current.index != spoken.index) return;
    _lineEnded = true;
    _advanceWhenSceneIsOver();
  }

  void _advanceWhenSceneIsOver() {
    final current = state;
    if (current is! VideoPlayerShowing || !_lineEnded || !_motionEnded) return;
    final next = current.index + 1;
    if (next == _scenes.length) {
      _end();
      return;
    }
    _lineStarted = false;
    _lineEnded = false;
    _motionEnded = false;
    emit(
      VideoPlayerShowing(
        scene: _scenes[next],
        index: next,
        count: _scenes.length,
        isPaused: current.isPaused,
      ),
    );
    _speakSceneLine();
  }

  void _end() {
    if (state is VideoPlayerEnded) return;
    emit(const VideoPlayerEnded());
    unawaited(_keepScreenOn(isOn: false));
    unawaited(_speak.stop());
  }

  @override
  Future<void> close() async {
    await _speak.stop();
    await _playSound.release();
    await _keepScreenOn(isOn: false);
    return super.close();
  }
}
