import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../cubit/papers_list_cubit.dart';
import '../cubit/papers_list_state.dart';
import '../models/paper_list_card_view.dart';
import '../widgets/paper_cards_player.dart';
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

class PapersListScreen extends StatelessWidget {
  const PapersListScreen({
    required this.onScan,
    required this.onOpenPaper,
    super.key,
  });

  final VoidCallback onScan;
  final Future<bool> Function(String paperId) onOpenPaper;

  Future<void> _open(PapersListCubit papers, String paperId) async {
    final wasDeleted = await onOpenPaper(paperId);
    if (wasDeleted && !papers.isClosed) papers.returnedFromDeletedPaper();
  }

  @override
  Widget build(BuildContext context) {
    final papers = context.read<PapersListCubit>();

    return PaperCardsPlayer(
      onScreenChanged: (isOnScreen) =>
          isOnScreen ? papers.shown() : papers.hidden(),
      onOpenPaper: (paperId) => _open(papers, paperId),
      onReadFinished: papers.recordReading,
      builder: (context, player) => Scaffold(
        backgroundColor: AppColors.of(context).surface,
        body: SafeArea(
          bottom: false,
          child: BlocBuilder<PapersListCubit, PapersListState>(
            builder: (context, state) => _buildBody(context, state, player),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PapersListState state,
    PaperCardsPlayerState player,
  ) {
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
              child: PapersEmptyState(
                onScan: () {
                  player.stopVoice();
                  onScan();
                },
              ),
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
              itemBuilder: (_, index) => player.buildCard(
                papers[index],
                PaperListCardView.from(papers[index], strings, now: now),
              ),
            ),
          ),
        ],
      ),
    };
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
