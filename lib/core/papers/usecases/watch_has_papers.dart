import '../../error/app_failure.dart';
import '../../result/result.dart';
import '../papers_repository.dart';

final class WatchHasPapers {
  const WatchHasPapers(this._repository);

  final PapersRepository _repository;

  Stream<Result<bool, AppFailure>> call() => _repository.watchHasPapers();
}
