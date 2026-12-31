import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../../../capture/domain/entities/captured_photo.dart';
import '../../domain/entities/paper_failure_kind.dart';
import '../../domain/services/paper_explain_runner.dart';
import 'paper_waiting_state.dart';

final class PaperWaitingCubit extends Cubit<PaperWaitingState> {
  PaperWaitingCubit({required PaperExplainRunner runner, CapturedPhoto? photo})
    : super(const PaperWaitingInProgress()) {
    final results = photo == null ? runner.join() : runner.start(photo);
    _subscription = (results ?? _noJobToJoin).listen(_onResult);
  }

  static Stream<Result<String, AppFailure>> get _noJobToJoin =>
      Stream.value(const Err(AnalysisServiceFailure()));

  late final StreamSubscription<Result<String, AppFailure>> _subscription;

  void _onResult(Result<String, AppFailure> result) => emit(switch (result) {
    Ok(value: final paperId) => PaperWaitingNavigateToPaper(paperId),
    Err(failure: final failure) => PaperWaitingFailed(
      PaperFailureKind.fromFailure(failure),
    ),
  });

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
