import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/voice/voice_playback_cubit.dart';
import '../../../../core/widgets/destructive_confirm_sheet.dart';
import '../cubit/paper_screen_cubit.dart';

const double _minHeight = 52;

class PaperDeleteRow extends StatefulWidget {
  const PaperDeleteRow({required this.onDeleted, super.key});

  final VoidCallback onDeleted;

  @override
  State<PaperDeleteRow> createState() => _PaperDeleteRowState();
}

class _PaperDeleteRowState extends State<PaperDeleteRow> {
  var _isBusy = false;

  Future<void> _delete() async {
    if (_isBusy) return;
    _isBusy = true;
    await _confirmAndDelete();
    _isBusy = false;
  }

  Future<void> _confirmAndDelete() async {
    final strings = context.strings;
    final papers = context.read<PaperScreenCubit>();
    final voice = context.read<VoicePlaybackCubit>();
    final messenger = ScaffoldMessenger.of(context);

    await (voice.state.canPause ? voice.pause() : voice.stop());
    if (!mounted) return;
    await papers.askBeforeDeleting();
    if (!mounted) return;
    final confirmed = await showDestructiveConfirmSheet(
      context,
      title: strings.paperDeleteConfirmTitle,
      message: strings.paperDeleteConfirmMessage,
      confirmLabel: strings.paperDeleteLabel,
      cancelLabel: strings.actionCancel,
    );
    await papers.stopAsking();
    if (!confirmed) return;

    await voice.stop();
    final deleted = await papers.delete();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            deleted
                ? strings.paperDeletedMessage
                : strings.paperDeleteFailedMessage,
          ),
        ),
      );
    if (deleted && mounted) widget.onDeleted();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: TextButton.icon(
        onPressed: _delete,
        style: TextButton.styleFrom(
          foregroundColor: colors.error,
          minimumSize: const Size.fromHeight(_minHeight),
          textStyle: AppTypography.labelLarge,
        ),
        icon: StrokeIcon(StrokeGlyph.trash, color: colors.error, size: 20),
        label: Text(context.strings.paperDeleteLabel),
      ),
    );
  }
}
