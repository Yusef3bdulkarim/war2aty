import 'dart:async';

import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../entities/speech_script.dart';
import '../entities/spoken_card_span.dart';
import '../entities/synthesized_page.dart';
import '../entities/voice_replay_event.dart';
import '../services/saved_audio_player.dart';
import 'spoken_span_timeline.dart';
import 'synthesize_page.dart';

final class ReplaySavedAudio {
  ReplaySavedAudio(this._player, this._synthesizePage);

  final SavedAudioPlayer _player;
  final SynthesizePage _synthesizePage;

  _Replay? _current;
  double _speed = 1;

  Stream<VoiceReplayEvent> call({
    required String audioId,
    List<SpokenCardSpan> spans = const [],
  }) => _replay(_Replay(spans: spans), () => _player.load(audioId));

  Stream<VoiceReplayEvent> fromScript(SpeechScript script) {
    final replay = _Replay(script: script);
    return _replay(replay, () => _loadScript(replay, script));
  }

  Stream<VoiceReplayEvent> _replay(
    _Replay replay,
    Future<Result<Duration, AppFailure>> Function() load,
  ) {
    final out = replay.out;
    out.onListen = () {
      unawaited(_start(replay, load));
    };
    out.onCancel = () async {
      replay.cancelled = true;
      await _release(replay);
    };
    return out.stream;
  }

  /// Holds the replay in place, and answers whether it is now paused.
  ///
  /// `false` means nothing changed: there is no replay, or it is already
  /// paused. The streaming phase's [ReadPaperAloud.pause] answers on the same
  /// terms, which is what lets the cubit treat the two phases alike.
  Future<bool> pause() async {
    final replay = _current;
    if (replay == null || replay.paused) return false;
    replay.paused = true;
    await _player.pause();
    return true;
  }

  /// Resumes a replay [pause] paused, and answers whether it is now playing.
  ///
  /// A reading that ran to its end counts as paused — there is nothing left to
  /// play and the screen offers the same button — so resuming one reads the
  /// paper **again from the top**: the player is sitting on the last frame,
  /// and playing from there would be a voice the state claims is speaking and
  /// the user cannot hear. Dragging back into the reading first clears that,
  /// and then resuming carries on from wherever the finger left it.
  Future<bool> resume() async {
    final replay = _current;
    if (replay == null || !replay.paused) return false;
    replay.paused = false;
    if (replay.atEnd) {
      replay.atEnd = false;
      await _player.seek(Duration.zero);
    }
    unawaited(_play(replay));
    return true;
  }

  /// Jumps to [position], clamped into the audio.
  ///
  /// Answers whether the jump happened — `false` with no replay in flight.
  /// A negative [position] lands at the start, and one past the end lands at
  /// the end rather than being refused: the caller is usually a finger on a
  /// scrubber, and a tap a few milliseconds past the last frame means the end.
  Future<bool> seek(Duration position) async {
    final replay = _current;
    if (replay == null) return false;
    var target = position;
    if (target < Duration.zero) target = Duration.zero;
    if (replay.duration > Duration.zero && target > replay.duration) {
      target = replay.duration;
    }
    await _player.seek(target);
    // Back inside the reading: resuming now carries on from here rather than
    // starting the paper over.
    replay.atEnd = false;
    return true;
  }

  Future<void> setSpeed(double multiplier) async {
    _speed = multiplier;
    final replay = _current;
    final script = replay?.script;
    if (replay == null || script == null) {
      await _player.setSpeed(multiplier);
    } else {
      await _continueAtNewSpeed(replay, script);
    }
  }

  Future<void> _start(
    _Replay replay,
    Future<Result<Duration, AppFailure>> Function() load,
  ) async {
    final out = replay.out;

    final previous = _current;
    if (previous != null) await _release(previous);

    final loaded = await load();

    if (replay.cancelled) {
      if (loaded.isOk) await _stopUnlessTaken();
      return;
    }

    if (loaded.failureOrNull case final failure?) {
      await _fail(replay, failure);
      return;
    }
    replay.duration = loaded.valueOrNull ?? Duration.zero;
    _current = replay;

    replay.positions = _player.position.listen((position) {
      if (out.isClosed || replay.changingSpeed) return;
      replay.position = position;
      out.add(
        VoiceReplayPositionChanged(
          position: position,
          segmentId: segmentAt(replay.spans, position),
        ),
      );
    });
    replay.completions = _player.completions.listen((_) {
      replay.paused = true;
      replay.atEnd = true;
      unawaited(_player.pause());
      if (!out.isClosed) out.add(const VoiceReplayFinished());
    });

    out.add(VoiceReplayReady(replay.duration, spans: replay.spans));
    await _play(replay);
  }

  Future<void> _play(_Replay replay) async {
    try {
      await _player.play();
    } on Object {
      if (identical(_current, replay)) {
        await _fail(replay, const AudioPlaybackFailure());
      }
    }
  }

  Future<void> _fail(_Replay replay, AppFailure failure) async {
    await _release(replay);
    if (replay.out.isClosed) return;
    replay.out.add(VoiceReplayFailed(failure));
    await replay.out.close();
  }

  Future<Result<Duration, AppFailure>> _loadScript(
    _Replay replay,
    SpeechScript script,
  ) async {
    double speed;
    Result<SynthesizedPage, AppFailure> synthesized;
    do {
      speed = _speed;
      synthesized = await _synthesizePage(
        script,
        speed: speed,
        isStillWanted: () => !replay.cancelled && _speed == speed,
      );
    } while (!replay.cancelled && _speed != speed);

    switch (synthesized) {
      case Ok(:final value) when !replay.cancelled:
        replay.show(value);
        return _loadPage(value);
      case Ok():
        return const Err(AudioPlaybackFailure());
      case Err(:final failure):
        return Err(failure);
    }
  }

  Future<void> _continueAtNewSpeed(_Replay replay, SpeechScript script) async {
    final speed = _speed;
    bool isStillWanted() => identical(_current, replay) && _speed == speed;

    final synthesized = await _synthesizePage(
      script,
      speed: speed,
      isStillWanted: isStillWanted,
    );
    if (!isStillWanted()) return;

    switch (synthesized) {
      case Ok(:final value):
        await _swapPage(replay, value);
      case Err():
        await _player.setSpeed(speed / (replay.page?.speed ?? speed));
    }
  }

  Future<void> _swapPage(_Replay replay, SynthesizedPage page) async {
    final position = _samePlace(replay.page ?? page, page, replay.position);

    replay.changingSpeed = true;
    final loaded = await _loadPage(page, startAt: position);
    replay.changingSpeed = false;

    if (!identical(_current, replay)) {
      if (loaded.isOk) await _stopUnlessTaken();
      return;
    }
    if (loaded.failureOrNull case final failure?) {
      await _fail(replay, failure);
      return;
    }

    replay
      ..show(page)
      ..position = position;
    replay.out.add(
      VoiceReplayReady(page.duration, position: position, spans: page.spans),
    );
    if (!replay.paused) await _play(replay);
  }

  Future<Result<Duration, AppFailure>> _loadPage(
    SynthesizedPage page, {
    Duration startAt = Duration.zero,
  }) async {
    await _player.setSpeed(1);
    final loaded = await _player.loadPcm(
      page.pcm,
      page.format,
      startAt: startAt,
    );
    return loaded.map((_) => page.duration);
  }

  static Duration _samePlace(
    SynthesizedPage before,
    SynthesizedPage after,
    Duration position,
  ) {
    List<int> boundaries(SynthesizedPage page) => [
      0,
      for (final end in page.sentenceEnds) end.inMicroseconds,
    ];
    return Duration(
      microseconds: interpolateAt(
        boundaries(before),
        boundaries(after),
        position.inMicroseconds,
      ),
    );
  }

  /// Ends [replay] and releases the player, absorbing a throw from either.
  ///
  /// By the time this runs the replay is over on every path — cancelled,
  /// superseded, or refused — and a player that throws on its way out must not
  /// leave the subscriptions behind it alive.
  ///
  /// The player is only stopped for the replay that *holds* it. A replay that
  /// never got that far — cancelled while its audio was being decrypted, or
  /// refused by the store — would otherwise silence whatever is playing now.
  Future<void> _release(_Replay replay) async {
    final holdsPlayer = identical(_current, replay);
    if (holdsPlayer) _current = null;
    // Separately, so a throw from one does not leave the other listening to a
    // player that has stopped. Neither shipping implementation throws today;
    // a future one on iOS would have found this.
    await _cancelQuietly(replay.positions);
    await _cancelQuietly(replay.completions);
    if (holdsPlayer) await _stopQuietly();
  }

  Future<void> _cancelQuietly(StreamSubscription<void>? subscription) async {
    try {
      await subscription?.cancel();
    } on Object {
      // Nothing left to recover, and nothing in reach worth logging.
    }
  }

  Future<void> _stopUnlessTaken() async {
    if (_current == null) await _stopQuietly();
  }

  /// Stops the player, absorbing a throw: every caller is already past
  /// deciding anything.
  Future<void> _stopQuietly() async {
    try {
      await _player.stop();
    } on Object {
      // The replay is over either way.
    }
  }
}

/// One replay in flight: the stream it reports on, and what it holds.
final class _Replay {
  _Replay({this.script, this.spans = const []});

  final out = StreamController<VoiceReplayEvent>();
  final SpeechScript? script;
  List<SpokenCardSpan> spans;
  SynthesizedPage? page;
  Duration position = Duration.zero;
  bool changingSpeed = false;

  /// The audio's full length, as the player reported it on load — the bound
  /// every seek is clamped into. Zero until the load answers.
  Duration duration = Duration.zero;

  /// Whether the reading is being held — which a reading that reached its own
  /// end is, since there is nothing left for it to play.
  bool paused = false;

  /// Whether the player is sitting on the last frame.
  ///
  /// The difference between the two ways a replay can be stopped: one the user
  /// asked for mid-paper, which carries on where it was, and one the audio
  /// reached by itself, which has to start over.
  bool atEnd = false;

  /// Whether the listener left. Set before the load answers, in the window
  /// where there is nothing yet to release.
  bool cancelled = false;

  StreamSubscription<Duration>? positions;
  StreamSubscription<void>? completions;

  void show(SynthesizedPage page) {
    this.page = page;
    spans = page.spans;
    duration = page.duration;
  }
}
