import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/app_update/usecases/is_update_required.dart';
import '../../../../core/usage/usecases/sync_daily_usage.dart';
import '../../../../core/voice/usecases/remind_with_fixed_line.dart';
import '../../../../core/voice/voice_line.dart';
import 'app_update_state.dart';

final class AppUpdateCubit extends Cubit<AppUpdateState> {
  AppUpdateCubit({
    required IsUpdateRequired isUpdateRequired,
    required SyncDailyUsage syncDailyUsage,
    required RemindWithFixedLine speaker,
  }) : _isUpdateRequired = isUpdateRequired,
       _syncDailyUsage = syncDailyUsage,
       _speaker = speaker,
       super(const AppUpdateUnknown());

  final IsUpdateRequired _isUpdateRequired;
  final SyncDailyUsage _syncDailyUsage;
  final RemindWithFixedLine _speaker;

  Future<void> check() async {
    final isRequired = await _isUpdateRequired();
    if (isClosed) return;
    emit(isRequired ? const AppUpdateRequired() : const AppUpToDate());
  }

  Future<void> askServerThenCheck() async {
    await _syncDailyUsage();
    if (isClosed) return;
    await check();
  }

  void sayUpdateIsNeeded() =>
      _speaker.start(VoiceLine.updateRequired, repeat: false);

  Future<void> stopSpeaking() => _speaker.stop();

  @override
  Future<void> close() async {
    await _speaker.stop();
    return super.close();
  }
}
