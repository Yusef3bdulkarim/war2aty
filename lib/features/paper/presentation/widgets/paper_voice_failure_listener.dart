import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/voice/voice_playback_cubit.dart';
import '../../../../core/voice/voice_playback_state.dart';
import '../../../../core/widgets/action_prompt_sheet.dart';
import '../cubit/paper_voice_failure_cubit.dart';

class PaperVoiceFailureListener extends StatelessWidget {
  const PaperVoiceFailureListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<VoicePlaybackCubit, VoicePlaybackState>(
      listenWhen: (_, current) => current is VoicePlaybackFailed,
      listener: (context, state) {
        if (state is! VoicePlaybackFailed) return;
        final failureCubit = context.read<PaperVoiceFailureCubit>();
        unawaited(failureCubit.speakFor(state.failure));
        if (state.failure is NoArabicVoiceFailure) {
          unawaited(_promptForArabicVoice(context, failureCubit));
        }
      },
      child: child,
    );
  }

  Future<void> _promptForArabicVoice(
    BuildContext context,
    PaperVoiceFailureCubit failureCubit,
  ) async {
    final strings = context.strings;
    final canOpenSettings = await failureCubit.canOpenSystemTtsSettings();
    if (!context.mounted) return;

    final wantsSettings = await showActionPromptSheet(
      context,
      title: strings.audioReaderNoArabicVoiceTitle,
      message: strings.audioReaderNoArabicVoiceMessage,
      dismissLabel: strings.audioReaderNoArabicVoiceDismiss,
      actionLabel: canOpenSettings
          ? strings.audioReaderNoArabicVoiceAction
          : null,
    );
    if (!wantsSettings || !context.mounted) return;

    await failureCubit.openSystemTtsSettings();
  }
}
