import '../database/app_database.dart';
import 'explained_papers_store.dart';

final class DriftExplainedPapersStore implements ExplainedPapersStore {
  const DriftExplainedPapersStore(this._db);

  static const String _key = 'explained_papers_count';

  final AppDatabase _db;

  @override
  Future<int> readCount() async =>
      int.tryParse(await _db.getSetting(_key) ?? '') ?? 0;

  @override
  Future<void> writeCount(int count) => _db.setSetting(_key, '$count');
}
