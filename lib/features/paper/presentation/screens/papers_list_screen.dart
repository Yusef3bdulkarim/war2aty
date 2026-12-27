import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/audio/reading_speed.dart';
import '../../../../core/audio/reading_speed_cubit.dart';
import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/navigation/on_screen_listener.dart';
import '../../../../core/papers/saved_paper.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/voice/voice_playback_cubit.dart';
import '../../../../core/voice/voice_playback_state.dart';
import '../cubit/papers_list_cubit.dart';
import '../cubit/papers_list_state.dart';
import '../models/paper_list_card_view.dart';
import '../models/paper_player_view.dart';
import '../models/paper_voice_start.dart';
import '../play_paper_voice.dart';
import '../widgets/paper_list_card.dart';
import '../widgets/paper_voice_failure_listener.dart';
import '../widgets/papers_empty_state.dart';
import '../widgets/papers_list_header.dart';
import '../widgets/papers_list_message.dart';

const double _headerTop = 12;
const double _headerSide = 20;
const double _headerBottom = 6;
const double _listTop = 16;
const double _listSide = 16;
const double _cardGap = 12;
const double _navBarClearance = 108;
const double _messageTop = 72;

class PapersListScreen extends StatefulWidget {
  const PapersListScreen({
    required this.onScan,
    required this.onOpenPaper,
    super.key,
  });

  final VoidCallback onScan;
  final Future<bool> Function(String paperId) onOpenPaper;

  @override
  State<PapersListScreen> createState() => _PapersListScreenState();
}

class _PapersListScreenState extends State<PapersListScreen> {
  String? _playingId;
  var _isPaperOpen = false;

  void _onScreenChanged(bool isOnScreen) {
    final papers = context.read<PapersListCubit>();
    if (isOnScreen) {
      papers.shown();
    } else {
      papers.hidden();
      _stopVoice();
    }
  }

  void _stopVoice() {
    if (_playingId == null) return;
    setState(() => _playingId = null);
    unawaited(context.read<VoicePlaybackCubit>().stop());
  }

  void _togglePlay(SavedPaper paper) {
    final voice = context.read<VoicePlaybackCubit>();
    if (_playingId != paper.id) {
      setState(() => _playingId = paper.id);
      unawaited(voice.play(PaperVoiceStart.of(paper, fresh: false)));
      return;
    }
    if (!voice.state.canPause) return _stopVoice();
    unawaited(voice.state.isSpeaking ? voice.pause() : voice.resume());
  }

  Future<void> _open(SavedPaper paper) async {
    if (_isPaperOpen) return;
    _isPaperOpen = true;
    _stopVoice();
    final papers = context.read<PapersListCubit>();
    final wasDeleted = await widget.onOpenPaper(paper.id);
    _isPaperOpen = false;
    if (wasDeleted && mounted) papers.returnedFromDeletedPaper();
  }

  void _scan() {
    _stopVoice();
    widget.onScan();
  }

  void _onVoice(VoicePlaybackState state) {
    final paperId = _playingId;
    if (paperId == null) return;
    switch (state) {
      case VoicePlaybackReadFinished(:final outcome):
        unawaited(
          context.read<PapersListCubit>().recordReading(paperId, outcome),
        );
        _stopVoice();
      case VoicePlaybackFile(:final duration, :final position, isPaused: true)
          when position >= duration:
        _stopVoice();
      case VoicePlaybackFailed():
        _stopVoice();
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
        child: PaperVoiceFailureListener(
          child: Scaffold(
            backgroundColor: AppColors.of(context).surface,
            body: SafeArea(
              bottom: false,
              child: BlocBuilder<PapersListCubit, PapersListState>(
                builder: _buildBody,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, PapersListState state) {
    final strings = context.strings;
    return switch (state) {
      PapersListLoading() => Center(
        child: CircularProgressIndicator(
          color: AppColors.of(context).brandPrimary,
          semanticsLabel: strings.stateLoading,
        ),
      ),
      PapersListEmpty() => CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxxl,
                AppSpacing.xxl,
                AppSpacing.xxxl,
                _navBarClearance,
              ),
              child: PapersEmptyState(onScan: _scan),
            ),
          ),
        ],
      ),
      PapersListFailed() => _MessageBody(
        PapersListMessage(
          glyph: StrokeGlyph.warningTriangle,
          title: strings.documentsListErrorTitle,
          actionLabel: strings.actionRetry,
          onAction: () => unawaited(context.read<PapersListCubit>().retry()),
        ),
      ),
      PapersListReady(:final papers, :final now) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              _headerSide,
              _headerTop,
              _headerSide,
              _headerBottom,
            ),
            child: PapersListHeader(count: papers.length),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                _listSide,
                _listTop,
                _listSide,
                _navBarClearance,
              ),
              itemCount: papers.length,
              separatorBuilder: (_, _) => const SizedBox(height: _cardGap),
              itemBuilder: (_, index) => _buildCard(papers[index], now),
            ),
          ),
        ],
      ),
    };
  }

  Widget _buildCard(SavedPaper paper, DateTime now) {
    final isPlaying = paper.id == _playingId;

    return BlocSelector<
      VoicePlaybackCubit,
      VoicePlaybackState,
      PaperPlayerView?
    >(
      key: ValueKey(paper.id),
      selector: (state) => isPlaying ? PaperPlayerView.of(state) : null,
      builder: (context, playback) => PaperListCard(
        view: PaperListCardView.from(paper, context.strings, now: now),
        playback: playback,
        onOpen: () => unawaited(_open(paper)),
        onPlay: () => _togglePlay(paper),
      ),
    );
  }
}

class _MessageBody extends StatelessWidget {
  const _MessageBody(this.message);

  final Widget message;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        _messageTop,
        AppSpacing.xxl,
        _navBarClearance,
      ),
      child: Center(child: message),
    );
  }
}
