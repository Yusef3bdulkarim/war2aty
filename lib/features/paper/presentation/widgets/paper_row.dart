import 'package:flutter/material.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../models/paper_player_view.dart';
import '../models/paper_row_view.dart';
import 'paper_row_photo.dart';
import 'paper_row_play_button.dart';

const double _paddingH = 12;
const double _paddingV = 10;
const double _gap = 12;
const double _playingBorder = 2;

class PaperRow extends StatelessWidget {
  const PaperRow({
    required this.view,
    required this.playback,
    required this.onOpen,
    required this.onPlay,
    super.key,
  });

  final PaperRowView view;
  final PaperPlayerView? playback;
  final VoidCallback onOpen;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isPlaying = playback != null;
    final daysLeft = view.daysLeft;

    return Material(
      color: isPlaying ? colors.surfaceTeal : colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: isPlaying
            ? BorderSide(color: colors.brandPrimary, width: _playingBorder)
            : BorderSide(
                color: daysLeft == null
                    ? colors.borderSoft
                    : colors.warningBorder,
              ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: '${view.title}، ${daysLeft ?? view.savedOn}',
              onTap: onOpen,
              excludeSemantics: true,
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    _paddingH,
                    _paddingV,
                    _gap,
                    _paddingV,
                  ),
                  child: Row(
                    children: [
                      const PaperRowPhoto(),
                      const SizedBox(width: _gap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              view.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.labelLarge.copyWith(
                                fontWeight: AppTypography.extraBold,
                                color: colors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            if (daysLeft == null)
                              Text(
                                view.savedOn,
                                textDirection: TextDirection.ltr,
                                style: _detailStyle.copyWith(
                                  color: colors.textSecondary,
                                ),
                              )
                            else
                              _DaysLeftChip(daysLeft),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: _paddingH),
            child: PaperRowPlayButton(playback: playback, onPressed: onPlay),
          ),
        ],
      ),
    );
  }
}

final TextStyle _detailStyle = AppTypography.labelMedium.copyWith(
  fontSize: 13,
  fontWeight: AppTypography.bold,
);

class _DaysLeftChip extends StatelessWidget {
  const _DaysLeftChip(this.daysLeft);

  final String daysLeft;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.warningTint,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StrokeIcon(StrokeGlyph.clock, color: colors.warningInk, size: 14),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                daysLeft,
                style: _detailStyle.copyWith(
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
