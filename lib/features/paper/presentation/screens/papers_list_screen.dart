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
import '../../../../core/theme/app_typography.dart';
import '../../../../core/voice/voice_playback_cubit.dart';
import '../../../../core/voice/voice_playback_state.dart';
import '../cubit/paper_photo_cubit.dart';
import '../cubit/papers_list_cubit.dart';
import '../cubit/papers_list_state.dart';
import '../models/paper_player_view.dart';
import '../models/paper_row_view.dart';
import '../models/paper_voice_start.dart';
import '../play_paper_voice.dart';
import '../widgets/paper_help_button.dart';
import '../widgets/paper_row.dart';
import '../widgets/paper_voice_failure_listener.dart';
import '../widgets/papers_list_message.dart';

const double _headerSide = 20;
const double _headerTop = 12;
const double _listSide = 16;
const double _rowGap = 8;
const double _navBarClearance = 108;
const double _messageTop = 72;

class PapersListScreen extends StatefulWidget {
  const PapersListScreen({
    required this.onScan,
    required this.onOpenPaper,
    required this.createPhotoCubit,
    super.key,
  });

  final VoidCallback onScan;
  final Future<bool> Function(String paperId) onOpenPaper;
  final PaperPhotoCubit Function() createPhotoCubit;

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
              child: Column(
                children: [
                  const _Header(),
                  Expanded(
                    child: BlocBuilder<PapersListCubit, PapersListState>(
                      builder: _buildBody,
                    ),
                  ),
                ],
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
      PapersListEmpty() => _MessageBody(
        PapersListMessage(
          glyph: StrokeGlyph.paperExplanationSheet,
          title: strings.documentsEmptyTitle,
          message: strings.documentsEmptySubtitle,
          actionLabel: strings.documentsEmptyCta,
          onAction: _scan,
        ),
      ),
      PapersListFailed() => _MessageBody(
        PapersListMessage(
          glyph: StrokeGlyph.warningTriangle,
          title: strings.documentsListErrorTitle,
          actionLabel: strings.actionRetry,
          onAction: () => unawaited(context.read<PapersListCubit>().retry()),
        ),
      ),
      PapersListReady(:final papers, :final now) => _buildList([
        if (papers.upcoming.isNotEmpty) ...[
          _SectionTitle(strings.papersUpcomingTitle, isUpcoming: true),
          for (final paper in papers.upcoming) _buildRow(paper, now),
        ],
        if (papers.rest.isNotEmpty) ...[
          if (papers.upcoming.isNotEmpty)
            _SectionTitle(strings.papersRestTitle),
          for (final paper in papers.rest) _buildRow(paper, now),
        ],
      ]),
    };
  }

  Widget _buildList(List<Widget> children) => ListView.separated(
    padding: const EdgeInsets.fromLTRB(
      _listSide,
      0,
      _listSide,
      _navBarClearance,
    ),
    itemCount: children.length,
    separatorBuilder: (_, _) => const SizedBox(height: _rowGap),
    itemBuilder: (_, index) => children[index],
  );

  Widget _buildRow(SavedPaper paper, DateTime now) {
    final isPlaying = paper.id == _playingId;

    return BlocProvider<PaperPhotoCubit>(
      key: ValueKey(paper.id),
      create: (_) {
        final photo = widget.createPhotoCubit();
        if (paper.encryptedImagePath != null) unawaited(photo.load(paper.id));
        return photo;
      },
      child:
          BlocSelector<
            VoicePlaybackCubit,
            VoicePlaybackState,
            PaperPlayerView?
          >(
            selector: (state) => isPlaying ? PaperPlayerView.of(state) : null,
            builder: (context, playback) => PaperRow(
              view: PaperRowView.from(paper, context.strings, now: now),
              playback: playback,
              onOpen: () => unawaited(_open(paper)),
              onPlay: () => _togglePlay(paper),
            ),
          ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _headerSide,
        _headerTop,
        _headerSide,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                context.strings.navDocuments,
                style: AppTypography.headlineLarge.copyWith(
                  color: AppColors.of(context).ink,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          const PaperHelpButton(),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.isUpcoming = false});

  final String title;
  final bool isUpcoming;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: AppTypography.labelMedium.copyWith(
            fontSize: 13,
            fontWeight: AppTypography.bold,
            color: isUpcoming ? colors.warningInk : colors.textSecondary,
          ),
        ),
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
