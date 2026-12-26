import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../models/paper_player_view.dart';

const double _tileSize = 46;
const double _tileRadius = 15;
const double _iconSize = 26;
const double _spinnerSize = 22;
const double _spinnerWidth = 3;
const double _gap = 10;

class PaperListenButton extends StatelessWidget {
  const PaperListenButton({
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

    final (label, text, icon) = switch (playback) {
      null => (
        strings.paperRowPlayLabel,
        strings.paperListenAction,
        Icons.play_arrow_rounded,
      ),
      PaperPlayerView(preparing: true) => (
        strings.paperPlayerPreparingLabel,
        strings.paperStopListeningAction,
        null,
      ),
      PaperPlayerView(enabled: false) => (
        strings.paperRowStopLabel,
        strings.paperStopListeningAction,
        Icons.stop_rounded,
      ),
      PaperPlayerView(action: PaperPlayerAction.pause) => (
        strings.paperRowStopLabel,
        strings.paperStopListeningAction,
        Icons.pause_rounded,
      ),
      _ => (
        strings.audioReaderResumeLabel,
        strings.paperListenAction,
        Icons.play_arrow_rounded,
      ),
    };

    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(_tileRadius),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: _gap),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: _tileSize,
                height: _tileSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.brandPrimary,
                  borderRadius: BorderRadius.circular(_tileRadius),
                ),
                child: icon == null
                    ? SizedBox.square(
                        dimension: _spinnerSize,
                        child: CircularProgressIndicator(
                          strokeWidth: _spinnerWidth,
                          color: colors.onBrand,
                        ),
                      )
                    : Icon(icon, size: _iconSize, color: colors.onBrand),
              ),
              const SizedBox(width: _gap),
              Flexible(
                child: Text(
                  text,
                  style: AppTypography.labelLarge.copyWith(
                    fontSize: 15,
                    color: colors.brandDeep,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
