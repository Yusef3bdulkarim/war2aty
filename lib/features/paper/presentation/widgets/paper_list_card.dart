import 'package:flutter/material.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/forward_chevron.dart';
import '../models/paper_list_card_view.dart';
import '../models/paper_player_view.dart';
import 'paper_listen_button.dart';

const double _radius = 22;
const double _border = 1.5;
const double _playingBorder = 2;
const double _paddingH = 16;
const double _paddingTop = 14;
const double _paddingBottom = 10;
const double _headGap = 10;
const double _lineTrack = 4;
const double _lineThickness = 1.5;
const double _largeTextScale = 1.3;

class PaperListCard extends StatelessWidget {
  const PaperListCard({
    required this.view,
    required this.playback,
    required this.onOpen,
    required this.onPlay,
    super.key,
  });

  final PaperListCardView view;
  final PaperPlayerView? playback;
  final VoidCallback onOpen;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;
    final isPlaying = playback != null;

    return Material(
      color: isPlaying ? colors.surfaceTeal : colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_radius),
        side: isPlaying
            ? BorderSide(color: colors.brandPrimary, width: _playingBorder)
            : BorderSide(color: colors.border, width: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        button: true,
        label: [
          view.title,
          ?view.daysLeft,
          view.savedOn,
          strings.paperDetailsAction,
        ].join('، '),
        onTap: onOpen,
        child: InkWell(
          onTap: onOpen,
          excludeFromSemantics: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              _paddingH,
              _paddingTop,
              _paddingH,
              _paddingBottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(child: _Summary(view)),
                const SizedBox(height: 8),
                _ReadingLine(playback),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 8,
                  children: [
                    PaperListenButton(playback: playback, onPressed: onPlay),
                    ExcludeSemantics(
                      child: _DetailsLink(strings.paperDetailsAction),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.view);

  final PaperListCardView view;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final daysLeft = view.daysLeft;
    final isTextLarge =
        MediaQuery.textScalerOf(context).scale(1) > _largeTextScale;

    final title = Text(
      view.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.titleMedium.copyWith(
        fontSize: 18,
        height: 1.4,
        fontWeight: AppTypography.extraBold,
        color: colors.ink,
      ),
    );
    final when = Wrap(
      spacing: _headGap,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (daysLeft != null) _DaysLeftChip(daysLeft),
        Text(
          view.savedOn,
          textDirection: TextDirection.ltr,
          style: AppTypography.labelMedium.copyWith(color: colors.textCaption),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isTextLarge) ...[
          title,
          const SizedBox(height: 4),
          when,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: title),
              const SizedBox(width: _headGap),
              Padding(padding: const EdgeInsets.only(top: 2), child: when),
            ],
          ),
        if (view.snippet.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            view.snippet,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: AppTypography.medium,
              height: 1.65,
              color: colors.textBody,
            ),
          ),
        ],
      ],
    );
  }
}

class _ReadingLine extends StatelessWidget {
  const _ReadingLine(this.playback);

  final PaperPlayerView? playback;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final playback = this.playback;

    return ExcludeSemantics(
      child: SizedBox(
        height: _lineTrack,
        child: Center(
          child: playback == null
              ? Container(height: _lineThickness, color: colors.borderSoft)
              : LinearProgressIndicator(
                  value: playback.fill ?? 0,
                  minHeight: _lineTrack,
                  color: colors.brandPrimary,
                  backgroundColor: colors.borderCool,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
        ),
      ),
    );
  }
}

class _DetailsLink extends StatelessWidget {
  const _DetailsLink(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.of(context).brandPrimary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            label,
            style: AppTypography.labelLarge.copyWith(
              fontSize: 15,
              fontWeight: AppTypography.extraBold,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 6),
        ForwardChevron(color: color, size: 20),
      ],
    );
  }
}

class _DaysLeftChip extends StatelessWidget {
  const _DaysLeftChip(this.daysLeft);

  final String daysLeft;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.warningTint,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StrokeIcon(StrokeGlyph.clock, color: colors.warningInk, size: 15),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                daysLeft,
                style: AppTypography.labelMedium.copyWith(
                  fontSize: 13,
                  fontWeight: AppTypography.extraBold,
                  color: colors.warningInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
