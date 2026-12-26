import 'package:flutter/material.dart';

import '../../../../core/audio/reading_speed.dart';
import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/settings_section.dart';
import '../../../voice/domain/entities/narrator_voice.dart';

const double _rowPadding = 16;
const double _voiceRowHeight = 64;
const double _touchTarget = 48;
const double _radioSize = 24;
const double _speedTrackRadius = 14;
const double _speedTrackPadding = 4;
const double _speedOptionRadius = 11;
const double _largestOneLineTextScale = 1.3;

class VoiceAndSpeedSection extends StatelessWidget {
  const VoiceAndSpeedSection({
    required this.chosenVoice,
    required this.previewingVoice,
    required this.speed,
    required this.onChooseVoice,
    required this.onPreview,
    required this.onStopPreview,
    required this.onChooseSpeed,
    super.key,
  });

  final NarratorVoice chosenVoice;
  final NarratorVoice? previewingVoice;
  final ReadingSpeed speed;
  final ValueChanged<NarratorVoice> onChooseVoice;
  final ValueChanged<NarratorVoice> onPreview;
  final VoidCallback onStopPreview;
  final ValueChanged<ReadingSpeed> onChooseSpeed;

  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: context.strings.settingsAudioSection,
      rows: [
        for (final voice in NarratorVoice.values)
          _VoiceRow(
            voice: voice,
            isChosen: voice == chosenVoice,
            isPlaying: voice == previewingVoice,
            onChoose: () => onChooseVoice(voice),
            onPreview: () => onPreview(voice),
            onStopPreview: onStopPreview,
          ),
        _SpeedRow(speed: speed, onChoose: onChooseSpeed),
      ],
    );
  }
}

class _VoiceRow extends StatelessWidget {
  const _VoiceRow({
    required this.voice,
    required this.isChosen,
    required this.isPlaying,
    required this.onChoose,
    required this.onPreview,
    required this.onStopPreview,
  });

  final NarratorVoice voice;
  final bool isChosen;
  final bool isPlaying;
  final VoidCallback onChoose;
  final VoidCallback onPreview;
  final VoidCallback onStopPreview;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final name = _voiceName(voice, context.strings);

    return Material(
      type: MaterialType.transparency,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              selected: isChosen,
              inMutuallyExclusiveGroup: true,
              label: name,
              onTap: onChoose,
              excludeSemantics: true,
              child: InkWell(
                onTap: onChoose,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: _voiceRowHeight),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: _rowPadding,
                    ),
                    child: Row(
                      children: [
                        _Radio(isChosen: isChosen),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            name,
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 16,
                              fontWeight: isChosen
                                  ? AppTypography.bold
                                  : AppTypography.semiBold,
                              color: colors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          _PreviewButton(
            voiceName: name,
            isPlaying: isPlaying,
            onTap: isPlaying ? onStopPreview : onPreview,
          ),
        ],
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.isChosen});

  final bool isChosen;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      width: _radioSize,
      height: _radioSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isChosen ? colors.brandPrimary : null,
        border: Border.all(
          color: isChosen ? colors.brandPrimary : colors.iconMuted,
          width: 2,
        ),
      ),
      child: isChosen
          ? StrokeIcon(
              StrokeGlyph.check,
              size: 14,
              strokeWidth: 3.5,
              color: colors.onBrand,
            )
          : null,
    );
  }
}

class _PreviewButton extends StatelessWidget {
  const _PreviewButton({
    required this.voiceName,
    required this.isPlaying,
    required this.onTap,
  });

  final String voiceName;
  final bool isPlaying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;
    final label = isPlaying
        ? strings.settingsVoiceStop
        : strings.settingsVoiceListen;

    return Semantics(
      button: true,
      label: '$label $voiceName',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _voiceRowHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _rowPadding),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StrokeIcon(
                  isPlaying ? StrokeGlyph.stop : StrokeGlyph.play,
                  size: 20,
                  color: colors.brandPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTypography.bodyMedium.copyWith(
                    fontSize: 15,
                    fontWeight: AppTypography.bold,
                    color: colors.brandPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpeedRow extends StatelessWidget {
  const _SpeedRow({required this.speed, required this.onChoose});

  final ReadingSpeed speed;
  final ValueChanged<ReadingSpeed> onChoose;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fitsOneLine =
        MediaQuery.textScalerOf(context).scale(1) <= _largestOneLineTextScale;
    const speeds = ReadingSpeed.values;
    final half = speeds.length ~/ 2;
    final lines = fitsOneLine
        ? [speeds]
        : [speeds.sublist(0, half), speeds.sublist(half)];

    return Padding(
      padding: const EdgeInsets.all(_rowPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.strings.settingsAudioSpeedLabel,
            style: AppTypography.bodyMedium.copyWith(
              fontSize: 16,
              fontWeight: AppTypography.semiBold,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: colors.surfaceAlt,
            borderRadius: BorderRadius.circular(_speedTrackRadius),
            child: Padding(
              padding: const EdgeInsets.all(_speedTrackPadding),
              child: Column(
                children: [
                  for (final line in lines)
                    Row(
                      children: [
                        for (final option in line)
                          Expanded(
                            child: _SpeedOption(
                              speed: option,
                              isChosen: option == speed,
                              onChoose: () => onChoose(option),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeedOption extends StatelessWidget {
  const _SpeedOption({
    required this.speed,
    required this.isChosen,
    required this.onChoose,
  });

  final ReadingSpeed speed;
  final bool isChosen;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;
    final name = _speedName(speed, strings);

    return Semantics(
      button: true,
      selected: isChosen,
      inMutuallyExclusiveGroup: true,
      label: '${strings.settingsAudioSpeedLabel} $name',
      onTap: onChoose,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isChosen ? colors.card : null,
          borderRadius: BorderRadius.circular(_speedOptionRadius),
          boxShadow: isChosen ? AppShadows.low : null,
        ),
        child: InkWell(
          onTap: onChoose,
          borderRadius: BorderRadius.circular(_speedOptionRadius),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  name,
                  style: AppTypography.bodyMedium.copyWith(
                    fontSize: 14,
                    fontWeight: isChosen
                        ? AppTypography.extraBold
                        : AppTypography.semiBold,
                    color: isChosen ? colors.brandDeep : colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _voiceName(NarratorVoice voice, AppStrings strings) => switch (voice) {
  NarratorVoice.female => strings.settingsVoiceFemale,
  NarratorVoice.male => strings.settingsVoiceMale,
};

String _speedName(ReadingSpeed speed, AppStrings strings) => switch (speed) {
  ReadingSpeed.slower => strings.settingsSpeedSlower,
  ReadingSpeed.normal => strings.settingsSpeedNormal,
  ReadingSpeed.faster => strings.settingsSpeedFaster,
  ReadingSpeed.fastest => strings.settingsSpeedFastest,
};
