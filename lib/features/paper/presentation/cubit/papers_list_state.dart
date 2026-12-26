import '../../../../core/error/app_failure.dart';
import '../../domain/usecases/group_papers_by_date.dart';

sealed class PapersListState {
  const PapersListState();
}

final class PapersListLoading extends PapersListState {
  const PapersListLoading();
}

final class PapersListEmpty extends PapersListState {
  const PapersListEmpty();
}

final class PapersListReady extends PapersListState {
  const PapersListReady({required this.papers, required this.now});

  final PapersByDate papers;
  final DateTime now;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PapersListReady && other.papers == papers && other.now == now;

  @override
  int get hashCode => Object.hash(papers, now);
}

final class PapersListFailed extends PapersListState {
  const PapersListFailed(this.failure);

  final AppFailure failure;

  @override
  bool operator ==(Object other) =>
      other is PapersListFailed && other.failure == failure;

  @override
  int get hashCode => failure.hashCode;
}
