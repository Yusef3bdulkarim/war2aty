import '../../../../core/error/app_failure.dart';
import '../../../../core/papers/saved_paper.dart';
import '../../../../core/utils/list_equality.dart';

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
  PapersListReady({required List<SavedPaper> papers, required this.now})
    : papers = List.unmodifiable(papers);

  final List<SavedPaper> papers;
  final DateTime now;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PapersListReady &&
          listEquals(other.papers, papers) &&
          other.now == now;

  @override
  int get hashCode => Object.hash(Object.hashAll(papers), now);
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
