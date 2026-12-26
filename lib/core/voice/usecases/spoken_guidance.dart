import '../explained_papers_store.dart';

final class SpokenGuidance {
  const SpokenGuidance(this._store);

  static const int papersUntilLearned = 2;

  final ExplainedPapersStore _store;

  Future<bool> isNeeded() async =>
      await _store.readCount() < papersUntilLearned;

  Future<void> paperExplained() async {
    final explained = await _store.readCount();
    if (explained < papersUntilLearned) await _store.writeCount(explained + 1);
  }
}
