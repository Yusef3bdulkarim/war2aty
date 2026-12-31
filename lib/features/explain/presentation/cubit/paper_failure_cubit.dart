import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/voice/usecases/remind_with_fixed_line.dart';
import '../../../../core/voice/voice_line.dart';
import '../../domain/entities/paper_failure_kind.dart';
import 'paper_failure_state.dart';

final class PaperFailureCubit extends Cubit<PaperFailureState> {
  PaperFailureCubit({
    required RemindWithFixedLine reminder,
    required PaperFailureKind kind,
  }) : _reminder = reminder,
       super(const PaperFailureReady()) {
    _reminder.start(_lineFor(kind), repeat: _canBeFixedNow(kind));
  }

  final RemindWithFixedLine _reminder;

  static VoiceLine _lineFor(PaperFailureKind kind) => switch (kind) {
    PaperFailureKind.offline => VoiceLine.failOffline,
    PaperFailureKind.limitReached => VoiceLine.failLimit,
    PaperFailureKind.serviceUsedUp => VoiceLine.failServiceDay,
    PaperFailureKind.serviceProblem => VoiceLine.failService,
  };

  static bool _canBeFixedNow(PaperFailureKind kind) => switch (kind) {
    PaperFailureKind.offline || PaperFailureKind.serviceProblem => true,
    PaperFailureKind.limitReached || PaperFailureKind.serviceUsedUp => false,
  };

  void userActed() => _reminder.userActed();

  void appHidden() => _reminder.appHidden();

  void appShown() => _reminder.appShown();

  @override
  Future<void> close() async {
    await _reminder.stop();
    return super.close();
  }
}
