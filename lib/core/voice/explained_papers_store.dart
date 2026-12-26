abstract interface class ExplainedPapersStore {
  Future<int> readCount();

  Future<void> writeCount(int count);
}
