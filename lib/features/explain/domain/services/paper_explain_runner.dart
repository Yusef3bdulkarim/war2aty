import 'dart:async';

import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../../../capture/domain/entities/captured_photo.dart';
import '../usecases/explain_and_save_paper.dart';

final class PaperExplainRunner {
  PaperExplainRunner(this._explainAndSavePaper);

  final ExplainAndSavePaper _explainAndSavePaper;

  _ExplainJob? _latest;

  bool get isRunning => _latest != null;

  Stream<Result<String, AppFailure>>? join() => _latest?.results.stream;

  Stream<Result<String, AppFailure>> start(CapturedPhoto photo) {
    final previous = _latest;
    if (previous != null && previous.photo == photo) {
      return previous.results.stream;
    }

    final job = _ExplainJob(photo);
    _latest = job;
    unawaited(_run(job, after: previous));
    return job.results.stream;
  }

  Future<void> _run(_ExplainJob job, {_ExplainJob? after}) async {
    if (after != null) await after.finished.future;
    Result<String, AppFailure> result;
    try {
      result = await _explainAndSavePaper(job.photo);
    } catch (_) {
      result = const Err(AnalysisServiceFailure());
    } finally {
      if (identical(_latest, job)) _latest = null;
      job.finished.complete();
    }
    job.results.add(result);
    await job.results.close();
  }
}

final class _ExplainJob {
  _ExplainJob(this.photo);

  final CapturedPhoto photo;
  final StreamController<Result<String, AppFailure>> results =
      StreamController<Result<String, AppFailure>>.broadcast();
  final Completer<void> finished = Completer<void>();
}
