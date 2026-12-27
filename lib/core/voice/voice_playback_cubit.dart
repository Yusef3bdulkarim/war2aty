import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/voice/domain/entities/speech_script.dart';
import '../../features/voice/domain/entities/spoken_card_span.dart';
import '../../features/voice/domain/entities/voice_read_event.dart';
import '../../features/voice/domain/entities/voice_replay_event.dart';
import '../../features/voice/domain/entities/voice_segment.dart';
import '../../features/voice/domain/usecases/read_paper_aloud.dart';
import '../../features/voice/domain/usecases/replay_saved_audio.dart';
import '../../features/voice/domain/usecases/spoken_span_timeline.dart';
import '../audio/reading_speed.dart';
import '../error/app_failure.dart';
import '../papers/usecases/save_paper_speech_script.dart';
import 'voice_playback_state.dart';

/// Drives the voice: reading a paper aloud, and replaying a saved one
/// (F37-T19).
///
/// The spine's one presentation-facing object. Everything under it reports and
/// decides nothing about a screen; everything above it — F39's capture flow,
/// F40's result screen, F41's screens — holds this and nothing else.
///
/// **It is the whole of the voice's state machine**, and there is not much of
/// it: the two phases, the lead-in to them, what a finished read left behind,
/// and a failure. See [VoicePlaybackState].
///
/// Lives in `core/` rather than in the `voice` feature for the reason
/// `AudioReaderCubit` does: the screens that build it belong to other features
/// (F39's capture, F40's result, F41's saved papers), and a feature screen
/// never imports another feature. F37 wires nothing into a tree — this exists
/// to be injected, and the scope fence keeps it that way.
///
/// **Depends on use cases only** (CLAUDE.md §B2). The tier ladder and the
/// replay are both use cases that own a reading in flight, which is why
/// pausing goes through them rather than through a sink or a player this layer
/// is not allowed to see.
///
/// **Privacy.** Nothing here is logged, and nothing it holds is a word of the
/// paper: segments pass straight through to the use case, and the state is
/// positions, ids and booleans (CLAUDE.md §7).
final class VoicePlaybackCubit extends Cubit<VoicePlaybackState> {
  VoicePlaybackCubit(
    this._readPaperAloud,
    this._replaySavedAudio,
    this._savePaperSpeechScript,
  ) : super(const VoicePlaybackIdle());

  final ReadPaperAloud _readPaperAloud;
  final ReplaySavedAudio _replaySavedAudio;
  final SavePaperSpeechScript _savePaperSpeechScript;

  /// The read in flight. Cancelling it is what stops the voice (T17), so this
  /// is also the stop.
  StreamSubscription<VoiceReadEvent>? _readSubscription;

  /// The replay in flight. Cancelled the same way, for the same reason.
  StreamSubscription<VoiceReplayEvent>? _replaySubscription;

  String? _paperId;
  List<VoiceSegment> _segments = const [];
  SpeechScript? _script;

  ReadingSpeed _speed = ReadingSpeed.normal;
  int _latestRequest = 0;
  Future<void>? _silencing;

  /// Reads [segments] aloud, in page order.
  ///
  /// Replaces whatever was playing. The tier is chosen under here, not by the
  /// caller: a screen asks for the paper to be read and is told which engine
  /// answered, because that decides what it may offer.
  Future<void> readAloud({
    required List<VoiceSegment> segments,
    required String audioId,
  }) async {
    if (isClosed) return;
    final request = ++_latestRequest;
    await _silence();
    if (_isOutdated(request)) return;
    _paperId = audioId;
    _segments = segments;
    _script = null;
    emit(const VoicePlaybackPreparing());
    await _readPaperAloud.setSpeed(_speed);
    if (_isOutdated(request)) return;
    _readSubscription = _readPaperAloud(
      segments: segments,
    ).listen(_onReadEvent, onDone: () => _readSubscription = null);
  }

  Future<void> replay({
    String? audioId,
    List<SpokenCardSpan> spans = const [],
  }) async {
    if (isClosed) return;
    if (audioId == null) return _replayLastReading();
    final request = ++_latestRequest;
    await _silence();
    if (_isOutdated(request)) return;
    _script = null;
    await _followReplay(
      request,
      () => _replaySavedAudio(audioId: audioId, spans: spans),
    );
  }

  Future<void> replayScript({
    required String audioId,
    required List<VoiceSegment> segments,
    required SpeechScript script,
  }) async {
    if (isClosed) return;
    final request = ++_latestRequest;
    await _silence();
    if (_isOutdated(request)) return;
    _paperId = audioId;
    _segments = segments;
    _script = script;
    await _followReplay(request, () => _replaySavedAudio.fromScript(script));
  }

  Future<void> _replayLastReading() async {
    final paperId = _paperId;
    if (paperId == null) return;
    if (_script case final script?) {
      await replayScript(audioId: paperId, segments: _segments, script: script);
    } else {
      await readAloud(segments: _segments, audioId: paperId);
    }
  }

  bool _isOutdated(int request) => isClosed || request != _latestRequest;

  Future<void> _followReplay(
    int request,
    Stream<VoiceReplayEvent> Function() startReplay,
  ) async {
    emit(const VoicePlaybackPreparing());
    await _replaySavedAudio.setSpeed(_speed.multiplier);
    if (_isOutdated(request)) return;
    _replaySubscription = startReplay().listen(
      _onReplayEvent,
      onDone: () => _replaySubscription = null,
    );
  }

  /// Holds the voice where it is.
  ///
  /// A no-op where the state says it cannot be done — nothing playing, already
  /// paused, or a tier with no pause ([VoicePlaybackState.canPause]) — and a
  /// no-op if the use case refuses, so the state never claims a silence the
  /// user is not hearing.
  Future<void> pause() async {
    if (isClosed) return;
    switch (state) {
      case final VoicePlaybackStreaming current when current.canPause:
        if (current.isPaused) return;
        final paused = await _readPaperAloud.pause();
        if (isClosed || !paused) return;
        _holdStreaming(paused: true);
      case final VoicePlaybackFile current:
        if (current.isPaused) return;
        final paused = await _replaySavedAudio.pause();
        if (isClosed || !paused) return;
        _holdFile(paused: true);
      case _:
        return;
    }
  }

  /// Continues a voice [pause] held, from where it stopped. A no-op on the
  /// same three grounds [pause] is.
  Future<void> resume() async {
    if (isClosed) return;
    switch (state) {
      case final VoicePlaybackStreaming current when current.canPause:
        if (!current.isPaused) return;
        final resumed = await _readPaperAloud.resume();
        if (isClosed || !resumed) return;
        _holdStreaming(paused: false);
      case final VoicePlaybackFile current:
        if (!current.isPaused) return;
        final resumed = await _replaySavedAudio.resume();
        if (isClosed || !resumed) return;
        _holdFile(paused: false);
      case _:
        return;
    }
  }

  Future<void> setSpeed(ReadingSpeed speed) async {
    if (isClosed) return;
    _speed = speed;
    await _readPaperAloud.setSpeed(speed);
    if (isClosed) return;
    await _replaySavedAudio.setSpeed(speed.multiplier);
  }

  /// Jumps to [position].
  ///
  /// Only the second phase can: a read that is still arriving has nothing to
  /// jump to. The position itself is not emitted — the player reports where it
  /// lands, which is the only position that is true.
  Future<void> seek(Duration position) async {
    if (isClosed) return;
    if (!state.canSeek) return;
    await _replaySavedAudio.seek(position);
  }

  /// Jumps to the start of the card [segmentId] — what F40's card-tapping
  /// needs.
  ///
  /// A no-op when the reading has no span for that card, which is honest
  /// rather than approximate: a paper whose spans never resolved cannot say
  /// where a card begins, and jumping to a guess would read the user the wrong
  /// part of their bill.
  Future<void> seekToSegment(String segmentId) async {
    if (isClosed) return;
    final spans = switch (state) {
      final VoicePlaybackFile current => current.spans,
      _ => const <SpokenCardSpan>[],
    };
    for (final span in spans) {
      if (span.segmentId == segmentId) {
        await seek(span.start);
        return;
      }
    }
  }

  /// Stops the voice and clears the player.
  ///
  /// This is how a user leaving the screen is not followed by their paper
  /// being read to them.
  Future<void> stop() async {
    if (isClosed) return;
    final request = ++_latestRequest;
    await _silence();
    if (_isOutdated(request)) return;
    emit(const VoicePlaybackIdle());
  }

  /// Turns the tier ladder's events into the first phase.
  ///
  /// The envelope is the ladder's: one [VoiceReadStarted] per tier, which reads
  /// the page from the start, so the state is rebuilt rather than updated — and
  /// exactly one terminal event however many tiers were spent.
  void _onReadEvent(VoiceReadEvent event) {
    if (isClosed) return;
    switch (event) {
      case VoiceReadScriptReady(:final script):
        _keepScript(script);

      case VoiceReadStarted(:final engine):
        emit(VoicePlaybackStreaming(engine: engine));

      case VoiceReadSpansResolved(:final spans):
        if (state case final VoicePlaybackStreaming current) {
          emit(
            current.copyWith(
              spans: spans,
              // The position the user is at now falls in one of the cards that
              // just resolved, so the highlight appears with them rather than
              // at the next position event.
              segmentId: segmentAt(spans, current.position),
            ),
          );
        }

      case VoiceReadPositionChanged(:final position, :final segmentId):
        if (state case final VoicePlaybackStreaming current) {
          // `segmentId: null` means "nothing placed here", not "no card": the
          // gap between two cards keeps the highlight the user is looking at,
          // which `copyWith` does by leaving an unset id alone.
          emit(current.copyWith(position: position, segmentId: segmentId));
        }

      case VoiceReadCompleted(:final outcome):
        emit(VoicePlaybackReadFinished(outcome));

      case VoiceReadFailed(:final failure):
        emit(VoicePlaybackFailed(failure));
    }
  }

  void _keepScript(SpeechScript script) {
    _script = script;
    if (_paperId case final paperId?) {
      unawaited(_savePaperSpeechScript(id: paperId, script: script));
    }
  }

  /// Turns a replay's events into the second phase.
  void _onReplayEvent(VoiceReplayEvent event) {
    if (isClosed) return;
    switch (event) {
      case VoiceReplayReady(:final duration, :final position, :final spans):
        final isPaused = switch (state) {
          VoicePlaybackFile(:final isPaused) => isPaused,
          _ => false,
        };
        emit(
          VoicePlaybackFile(
            duration: duration,
            position: position,
            segmentId: segmentAt(spans, position),
            spans: spans,
            isPaused: isPaused,
          ),
        );

      case VoiceReplayPositionChanged(:final position, :final segmentId):
        if (state case final VoicePlaybackFile current) {
          emit(current.copyWith(position: position, segmentId: segmentId));
        }

      case VoiceReplayFinished():
        if (state case final VoicePlaybackFile current) {
          // Still the file phase: the audio is loaded, and dragging back into
          // it is the point of this phase.
          emit(current.copyWith(position: current.duration, isPaused: true));
        }

      case VoiceReplayFailed(:final failure):
        _onReplayFailed(failure);
    }
  }

  void _onReplayFailed(AppFailure failure) {
    final paperId = _paperId;
    if (paperId == null || _script == null) {
      emit(VoicePlaybackFailed(failure));
      return;
    }
    unawaited(readAloud(segments: _segments, audioId: paperId));
  }

  /// Writes a hold onto the reading **as it is now**, not as it was when the
  /// pause was asked for.
  ///
  /// A pause is two turns long — ask the tier, then say so — and the narrator
  /// reports a new position about five times a second, so the state almost
  /// always moved while the tier was answering. Re-reading it is what keeps a
  /// voice that has actually stopped from being drawn as still speaking.
  ///
  /// Nothing is written if the phase itself changed in that gap: a read that
  /// finished, failed, or fell to a tier that cannot pause has the truer
  /// state, and a pause belongs to the reading it was asked of.
  void _holdStreaming({required bool paused}) {
    if (state case final VoicePlaybackStreaming latest when latest.canPause) {
      emit(latest.copyWith(isPaused: paused));
    }
  }

  /// The same, for the replay. See [_holdStreaming].
  void _holdFile({required bool paused}) {
    if (state case final VoicePlaybackFile latest) {
      emit(latest.copyWith(isPaused: paused));
    }
  }

  /// Stops whatever is playing, without emitting anything.
  ///
  /// Cancelling the subscription is the stop in both phases: the ladder
  /// releases the speaker (T17), and the replay stops the player.
  Future<void> _silence() async {
    final read = _readSubscription;
    final replay = _replaySubscription;
    _readSubscription = null;
    _replaySubscription = null;
    final earlier = _silencing;
    final silencing = Future.wait<void>([
      ?earlier,
      ?read?.cancel(),
      ?replay?.cancel(),
    ]);
    _silencing = silencing.then((_) {}, onError: (_) {});
    await silencing;
  }

  @override
  Future<void> close() async {
    _latestRequest++;
    // The voice stops with the screen that owned it. Nothing is emitted: a
    // closed cubit has no state anyone is watching, and the thing that matters
    // is that the speaker is let go.
    await _silence();
    await super.close();
  }
}
