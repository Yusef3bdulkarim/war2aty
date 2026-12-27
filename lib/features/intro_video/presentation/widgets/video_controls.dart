import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';

const double videoControlsHeight = 64;
const double _iconSize = 34;
const double _buttonGap = 28;

class VideoControls extends StatelessWidget {
  const VideoControls({
    required this.isPaused,
    required this.onTogglePause,
    required this.onSkip,
    super.key,
  });

  final bool isPaused;
  final VoidCallback onTogglePause;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _RoundButton(
          icon: isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
          label: isPaused ? strings.videoResume : strings.videoPause,
          onTap: onTogglePause,
        ),
        const SizedBox(width: _buttonGap),
        _RoundButton(
          icon: Icons.keyboard_double_arrow_right_rounded,
          label: strings.videoSkip,
          onTap: onSkip,
          followsDirection: true,
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.followsDirection = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool followsDirection;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: colors.card,
        elevation: 2,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: videoControlsHeight,
            child: Transform.flip(
              flipX: followsDirection && isRtl,
              child: Icon(icon, size: _iconSize, color: colors.brandDeep),
            ),
          ),
        ),
      ),
    );
  }
}
