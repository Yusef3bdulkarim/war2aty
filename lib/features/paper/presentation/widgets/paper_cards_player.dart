import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/audio/reading_speed.dart';
import '../../../../core/audio/reading_speed_cubit.dart';
import '../../../../core/navigation/on_screen_listener.dart';
import '../../../../core/papers/saved_paper.dart';
import '../../../../core/voice/voice_playback_cubit.dart';
import '../../../../core/voice/voice_playback_state.dart';
import '../../../voice/domain/entities/voice_read_outcome.dart';
import '../models/paper_list_card_view.dart';
import '../models/paper_player_view.dart';
import '../models/paper_voice_start.dart';
import '../play_paper_voice.dart';
import 'paper_list_card.dart';
import 'paper_voice_failure_listener.dart';

class PaperCardsPlayer extends StatefulWidget {
  const PaperCardsPlayer({
    required this.onOpenPaper,
    required this.onReadFinished,
    required this.builder,
    this.onScreenChanged,
    super.key,
  });

  final Future<void> Function(String paperId) onOpenPaper;
  final Future<void> Function(String paperId, VoiceReadOutcome outcome)
  onReadFinished;
  final ValueChanged<bool>? onScreenChanged;
  final Widget Function(BuildContext context, PaperCardsPlayerState player)
  builder;

  @override
  State<PaperCardsPlayer> createState() => PaperCardsPlayerState();
}

class PaperCardsPlayerState extends State<PaperCardsPlayer> {
  String? _playingId;
  var _isPaperOpen = false;

  void stopVoice() {
    if (_playingId == null) return;
    setState(() => _playingId = null);
    unawaited(context.read<VoicePlaybackCubit>().stop());
  }

  Widget buildCard(SavedPaper paper, PaperListCardView view) {
    final isPlaying = paper.id == _playingId;

    return BlocSelector<
      VoicePlaybackCubit,
      VoicePlaybackState,
      PaperPlayerView?
    >(
      key: ValueKey(paper.id),
      selector: (state) => isPlaying ? PaperPlayerView.of(state) : null,
      builder: (context, playback) => PaperListCard(
        view: view,
        playback: playback,
        onOpen: () => unawaited(_open(paper)),
        onPlay: () => _togglePlay(paper),
      ),
    );
  }

  void _onScreenChanged(bool isOnScreen) {
    widget.onScreenChanged?.call(isOnScreen);
    if (!isOnScreen) stopVoice();
  }

  void _togglePlay(SavedPaper paper) {
    final voice = context.read<VoicePlaybackCubit>();
    if (_playingId != paper.id) {
      setState(() => _playingId = paper.id);
      unawaited(voice.play(PaperVoiceStart.of(paper, fresh: false)));
      return;
    }
    if (!voice.state.canPause) return stopVoice();
    unawaited(voice.state.isSpeaking ? voice.pause() : voice.resume());
  }

  Future<void> _open(SavedPaper paper) async {
    if (_isPaperOpen) return;
    _isPaperOpen = true;
    stopVoice();
    await widget.onOpenPaper(paper.id);
    _isPaperOpen = false;
  }

  void _onVoice(VoicePlaybackState state) {
    final paperId = _playingId;
    if (paperId == null) return;
    switch (state) {
      case VoicePlaybackReadFinished(:final outcome):
        unawaited(widget.onReadFinished(paperId, outcome));
        stopVoice();
      case VoicePlaybackFile(:final duration, :final position, isPaused: true)
          when position >= duration:
        stopVoice();
      case VoicePlaybackFailed():
        stopVoice();
      case _:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnScreenListener(
      onChanged: _onScreenChanged,
      child: MultiBlocListener(
        listeners: [
          BlocListener<ReadingSpeedCubit, ReadingSpeed>(
            listener: (context, speed) =>
                unawaited(context.read<VoicePlaybackCubit>().setSpeed(speed)),
          ),
          BlocListener<VoicePlaybackCubit, VoicePlaybackState>(
            listener: (_, state) => _onVoice(state),
          ),
        ],
        child: PaperVoiceFailureListener(child: widget.builder(context, this)),
      ),
    );
  }
}
