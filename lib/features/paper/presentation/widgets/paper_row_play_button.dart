import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../models/paper_player_view.dart';

const double _size = 50;
const double _iconSize = 26;
const double _ringWidth = 4;

class PaperRowPlayButton extends StatelessWidget {
  const PaperRowPlayButton({
    required this.playback,
    required this.onPressed,
    super.key,
  });

  final PaperPlayerView? playback;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;
    final playback = this.playback;

    final (label, icon) = switch (playback) {
      null => (strings.paperRowPlayLabel, Icons.play_arrow_rounded),
      PaperPlayerView(preparing: true) => (
        strings.paperPlayerPreparingLabel,
        null,
      ),
      PaperPlayerView(enabled: false) => (
        strings.paperRowStopLabel,
        Icons.stop_rounded,
      ),
      PaperPlayerView(action: PaperPlayerAction.pause) => (
        strings.paperRowStopLabel,
        Icons.pause_rounded,
      ),
      _ => (strings.audioReaderResumeLabel, Icons.play_arrow_rounded),
    };

    return Semantics(
      button: true,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: _size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Material(
              color: playback == null ? colors.brandPrimary : colors.card,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPressed,
                child: icon == null
                    ? null
                    : Icon(
                        icon,
                        size: _iconSize,
                        color: playback == null
                            ? colors.onBrand
                            : colors.brandPrimary,
                      ),
              ),
            ),
            if (playback != null)
              IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.all(_ringWidth / 2),
                  child: CircularProgressIndicator(
                    value: playback.preparing ? null : playback.fill ?? 0,
                    strokeWidth: _ringWidth,
                    strokeCap: StrokeCap.round,
                    color: colors.brandPrimary,
                    backgroundColor: colors.borderCool,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
