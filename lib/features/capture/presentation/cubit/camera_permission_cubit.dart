import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/permissions/permission_service.dart';
import '../../../../core/voice/usecases/speak_fixed_line.dart';
import '../../../../core/voice/voice_line.dart';
import '../../domain/usecases/get_camera_permission.dart';
import '../../domain/usecases/open_permission_settings.dart';
import '../../domain/usecases/request_camera_permission.dart';
import 'camera_permission_state.dart';

/// Owns the camera gate in front of the capture flow.
///
/// The order is deliberate: check silently, explain, *then* prompt. The system
/// dialog is a one-shot resource on Android and iOS — spending it before the
/// user understands why the app wants the camera is how a flow ends up
/// permanently denied.
final class CameraPermissionCubit extends Cubit<CameraPermissionState> {
  CameraPermissionCubit({
    required GetCameraPermission getCameraPermission,
    required RequestCameraPermission requestCameraPermission,
    required OpenPermissionSettings openPermissionSettings,
    required SpeakFixedLine speakFixedLine,
  }) : _getCameraPermission = getCameraPermission,
       _requestCameraPermission = requestCameraPermission,
       _openPermissionSettings = openPermissionSettings,
       _speakFixedLine = speakFixedLine,
       super(const CameraPermissionChecking());

  final GetCameraPermission _getCameraPermission;
  final RequestCameraPermission _requestCameraPermission;
  final OpenPermissionSettings _openPermissionSettings;
  final SpeakFixedLine _speakFixedLine;

  /// Set while the system prompt [allow] fired is still on screen.
  ///
  /// The prompt takes the app out of the foreground, so the gate's resume
  /// listener fires the instant it is dismissed — a [refresh] racing the very
  /// request that caused it, against an OS that may still be reporting the
  /// old answer. The request's own result is the authoritative one, so that
  /// resume read is skipped rather than left to overwrite it.
  bool _prompting = false;

  bool _requestSaidBlocked = false;

  /// Reads the current state without prompting. Call on entering the flow,
  /// and again whenever the app is resumed — the user may have granted the
  /// camera in Settings while away.
  ///
  /// Does nothing while our own prompt is up: that resume is this cubit's own
  /// doing, and [allow] is already waiting for the real answer.
  Future<void> refresh() async {
    if (isClosed || _prompting) return;

    final result = await _getCameraPermission();
    if (isClosed) return;

    final next = result.fold(_stateFor, _deniedOn);
    if (_requestSaidBlocked && next is CameraPermissionDenied) return;
    _show(next);
  }

  /// The sheet's primary action.
  ///
  /// Shows the system prompt while one can still be shown; once the OS has
  /// stopped prompting, the same button hands over to the settings app, since
  /// that is the only place the decision can still change.
  ///
  /// Ignored while a prompt is already up, so a second tap cannot fire a
  /// second one — Android rejects a request made while one is still running.
  Future<void> allow() async {
    if (isClosed || _prompting) return;
    unawaited(_speakFixedLine.stop());

    if (state is CameraPermissionBlocked) {
      _requestSaidBlocked = false;
      await _openPermissionSettings();
      // No emit: the answer arrives when the app resumes and [refresh] runs.
      return;
    }

    _prompting = true;
    try {
      final result = await _requestCameraPermission();
      if (isClosed) return;

      // Emitted with the flag still set: nothing a listener does in reaction
      // can slip a refresh in between the answer and the state it produces.
      final answer = result.fold(_stateFor, _deniedOn);
      _requestSaidBlocked = answer is CameraPermissionBlocked;
      emit(answer);
    } finally {
      _prompting = false;
    }
  }

  void _show(CameraPermissionState next) {
    final startsAsking =
        state is CameraPermissionChecking && next is! CameraPermissionGranted;
    emit(next);
    if (startsAsking) {
      unawaited(_speakFixedLine(VoiceLine.cameraPermission));
    } else if (next is CameraPermissionGranted) {
      unawaited(_speakFixedLine.stop());
    }
  }

  @override
  Future<void> close() async {
    await _speakFixedLine.stop();
    return super.close();
  }

  CameraPermissionState _stateFor(PermissionOutcome outcome) =>
      switch (outcome) {
        PermissionOutcome.granted => const CameraPermissionGranted(),
        PermissionOutcome.denied => const CameraPermissionDenied(),
        PermissionOutcome.permanentlyDenied => const CameraPermissionBlocked(),
      };

  /// A platform failure is treated as "not granted, ask again" rather than a
  /// dead end: the user keeps a working button.
  CameraPermissionState _deniedOn(Object _) => const CameraPermissionDenied();
}
