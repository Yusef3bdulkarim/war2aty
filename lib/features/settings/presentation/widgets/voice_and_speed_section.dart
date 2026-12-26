import 'package:flutter/material.dart';

import '../../../../core/audio/reading_speed.dart';
import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/settings_section.dart';
import '../../../voice/domain/entities/narrator_voice.dart';

const double _sectionPadding = 16;
const double _cardGap = 12;
const double _cardRadius = 16;
const double _faceSize = 64;
const double _faceIconSize = 36;
const double _chosenMarkHeight = 20;
const double _touchTarget = 48;
const double _pillGap = 8;
const double _buttonRadius = 12;
const double _largestSideBySideTextScale = 1.3;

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
    final isLargeText =
        MediaQuery.textScalerOf(context).scale(1) > _largestSideBySideTextScale;

    return SettingsSection(
      title: context.strings.settingsAudioSection,
      rows: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(_sectionPadding),
              child: _EqualGrid(
                columns: isLargeText ? 1 : 2,
                gap: _cardGap,
                children: [
                  for (final voice in NarratorVoice.values)
                    _VoiceCard(
                      voice: voice,
                      isChosen: voice == chosenVoice,
                      isPlaying: voice == previewingVoice,
                      onChoose: () => onChooseVoice(voice),
                      onPreview: () => onPreview(voice),
                      onStopPreview: onStopPreview,
                    ),
                ],
              ),
            ),
            const _SpeedLabel(),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            _sectionPadding,
            _pillGap,
            _sectionPadding,
            _sectionPadding,
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: _EqualGrid(
              columns: isLargeText ? 2 : 4,
              gap: _pillGap,
              children: [
                for (final option in ReadingSpeed.values)
                  _SpeedPill(
                    speed: option,
                    isChosen: option == speed,
                    onChoose: () => onChooseSpeed(option),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EqualGrid extends StatelessWidget {
  const _EqualGrid({
    required this.columns,
    required this.gap,
    required this.children,
  });

  final int columns;
  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var first = 0; first < children.length; first += columns) ...[
          if (first > 0) SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var column = 0; column < columns; column++) ...[
                  if (column > 0) SizedBox(width: gap),
                  Expanded(child: children[first + column]),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _VoiceCard extends StatelessWidget {
  const _VoiceCard({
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
      color: isChosen
          ? Color.alphaBlend(
              colors.brandPrimary.withValues(alpha: 0.05),
              colors.card,
            )
          : colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_cardRadius),
        side: BorderSide(
          color: isChosen ? colors.brandPrimary : colors.border,
          width: isChosen ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onChoose,
        excludeFromSemantics: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 16, 10, 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                selected: isChosen,
                inMutuallyExclusiveGroup: true,
                label: name,
                onTap: onChoose,
                excludeSemantics: true,
                child: _VoiceIdentity(
                  voice: voice,
                  name: name,
                  isChosen: isChosen,
                ),
              ),
              const SizedBox(height: 10),
              _PreviewButton(
                voiceName: name,
                isPlaying: isPlaying,
                onTap: isPlaying ? onStopPreview : onPreview,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoiceIdentity extends StatelessWidget {
  const _VoiceIdentity({
    required this.voice,
    required this.name,
    required this.isChosen,
  });

  final NarratorVoice voice;
  final String name;
  final bool isChosen;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Column(
      children: [
        Container(
          width: _faceSize,
          height: _faceSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isChosen ? colors.brandPrimary : colors.surfaceAlt,
          ),
          child: StrokeIcon(
            switch (voice) {
              NarratorVoice.female => StrokeGlyph.woman,
              NarratorVoice.male => StrokeGlyph.man,
            },
            size: _faceIconSize,
            strokeWidth: 2,
            color: isChosen ? colors.onBrand : colors.brandDeep,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          name,
          textAlign: TextAlign.center,
          style: AppTypography.bodyMedium.copyWith(
            fontSize: 16,
            fontWeight: AppTypography.bold,
            color: colors.ink,
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _chosenMarkHeight),
          child: isChosen ? const _ChosenMark() : null,
        ),
      ],
    );
  }
}

class _ChosenMark extends StatelessWidget {
  const _ChosenMark();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        StrokeIcon(
          StrokeGlyph.check,
          size: 14,
          strokeWidth: 3,
          color: colors.brandDeep,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            context.strings.settingsVoiceChosen,
            style: AppTypography.caption.copyWith(
              fontSize: 13,
              fontWeight: AppTypography.bold,
              color: colors.brandDeep,
            ),
          ),
        ),
      ],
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
      child: Material(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(_buttonRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _touchTarget),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                StrokeIcon(
                  isPlaying ? StrokeGlyph.stop : StrokeGlyph.play,
                  size: 22,
                  strokeWidth: 2,
                  color: colors.brandDeep,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 14,
                      fontWeight: AppTypography.bold,
                      color: colors.brandDeep,
                    ),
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

class _SpeedLabel extends StatelessWidget {
  const _SpeedLabel();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _sectionPadding,
        4,
        _sectionPadding,
        14,
      ),
      child: Row(
        children: [
          StrokeIcon(StrokeGlyph.clock, color: colors.brandPrimary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.strings.settingsAudioSpeedLabel,
              style: AppTypography.bodyMedium.copyWith(
                fontSize: 15,
                fontWeight: AppTypography.semiBold,
                color: colors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeedPill extends StatelessWidget {
  const _SpeedPill({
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
    final foreground = isChosen ? colors.onBrand : colors.ink;

    return Semantics(
      button: true,
      selected: isChosen,
      inMutuallyExclusiveGroup: true,
      label: '${context.strings.settingsAudioSpeedLabel} ${speed.label}',
      onTap: onChoose,
      excludeSemantics: true,
      child: Material(
        color: isChosen ? colors.brandPrimary : colors.surfaceAlt,
        borderRadius: BorderRadius.circular(_buttonRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onChoose,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _touchTarget),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isChosen) ...[
                    StrokeIcon(
                      StrokeGlyph.check,
                      size: 12,
                      strokeWidth: 3,
                      color: foreground,
                    ),
                    const SizedBox(width: 3),
                  ],
                  Text(
                    speed.label,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 14,
                      fontWeight: AppTypography.bold,
                      color: foreground,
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
}

String _voiceName(NarratorVoice voice, AppStrings strings) => switch (voice) {
  NarratorVoice.female => strings.settingsVoiceFemale,
  NarratorVoice.male => strings.settingsVoiceMale,
};
