import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../film/film_brush.dart';

const double _outerMargin = 12;
const double _padding = 20;
const double _headerHeight = 60;
const double _controlsHeight = 78;
const double _cardRadius = 28;
const double _filmRadius = 20;
const double _filmBorder = 1.5;
const double _closeSize = 48;
const Size _buttonSize = Size(64, 48);
const double _buttonRadius = 16;
const double _lineHeight = 6;

class FilmCard extends StatelessWidget {
  const FilmCard({
    required this.film,
    required this.isPaused,
    required this.progress,
    required this.onTogglePause,
    required this.onClose,
    super.key,
  });

  final Widget film;
  final bool isPaused;
  final ValueNotifier<double> progress;
  final VoidCallback onTogglePause;
  final VoidCallback onClose;

  static Size filmSizeIn(BuildContext context) {
    final free = MediaQuery.paddingOf(
      context,
    ).deflateSize(MediaQuery.sizeOf(context));
    final height = math.min(
      free.height - 2 * _outerMargin - _headerHeight - _controlsHeight,
      (free.width - 2 * (_outerMargin + _padding)) / filmFrame.size.aspectRatio,
    );
    return Size(height * filmFrame.size.aspectRatio, height);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final filmSize = filmSizeIn(context);

    return Padding(
      padding: MediaQuery.paddingOf(context),
      child: Center(
        child: Material(
          color: colors.card,
          borderRadius: BorderRadius.circular(_cardRadius),
          child: SizedBox(
            width: filmSize.width + 2 * _padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Header(onClose: onClose),
                Container(
                  width: filmSize.width,
                  height: filmSize.height,
                  foregroundDecoration: BoxDecoration(
                    border: Border.all(
                      color: colors.border,
                      width: _filmBorder,
                    ),
                    borderRadius: BorderRadius.circular(_filmRadius),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(_filmRadius),
                    child: film,
                  ),
                ),
                _Controls(
                  isPaused: isPaused,
                  progress: progress,
                  onTogglePause: onTogglePause,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;

    return SizedBox(
      height: _headerHeight,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: _padding, end: 12),
        child: Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  header: true,
                  child: Text(
                    strings.homeHowToTitle,
                    style: AppTypography.titleMedium.copyWith(
                      fontSize: 19,
                      fontWeight: AppTypography.extraBold,
                      color: colors.ink,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: strings.videoClose,
              excludeSemantics: true,
              onTap: onClose,
              child: Material(
                color: colors.surfaceAlt,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onClose,
                  child: SizedBox.square(
                    dimension: _closeSize,
                    child: Icon(
                      Icons.close_rounded,
                      size: 26,
                      color: colors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.isPaused,
    required this.progress,
    required this.onTogglePause,
  });

  final bool isPaused;
  final ValueNotifier<double> progress;
  final VoidCallback onTogglePause;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;

    return SizedBox(
      height: _controlsHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _padding),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: isPaused ? strings.videoResume : strings.videoPause,
              excludeSemantics: true,
              onTap: onTogglePause,
              child: Material(
                color: colors.ink,
                borderRadius: BorderRadius.circular(_buttonRadius),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTogglePause,
                  child: SizedBox.fromSize(
                    size: _buttonSize,
                    child: Icon(
                      isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                      size: 30,
                      color: colors.card,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(child: _ProgressLine(progress: progress)),
          ],
        ),
      ),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.progress});

  final ValueNotifier<double> progress;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ExcludeSemantics(
      child: RepaintBoundary(
        child: ValueListenableBuilder<double>(
          valueListenable: progress,
          builder: (_, played, _) => LinearProgressIndicator(
            value: played,
            minHeight: _lineHeight,
            borderRadius: BorderRadius.circular(_lineHeight / 2),
            backgroundColor: colors.border,
            color: colors.ink,
          ),
        ),
      ),
    );
  }
}
