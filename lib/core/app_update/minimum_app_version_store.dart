import '../database/app_database.dart';
import '../error/app_failure.dart';
import '../result/result.dart';

abstract interface class MinimumAppVersionStore {
  Future<Result<String?, AppFailure>> read();

  Future<Result<void, AppFailure>> write(String version);
}

final class DriftMinimumAppVersionStore implements MinimumAppVersionStore {
  const DriftMinimumAppVersionStore(this._db);

  static const String _key = 'minimum_app_version';

  final AppDatabase _db;

  @override
  Future<Result<String?, AppFailure>> read() async {
    try {
      return Ok(await _db.getSetting(_key));
    } on Object {
      return const Err(LocalDatabaseFailure());
    }
  }

  @override
  Future<Result<void, AppFailure>> write(String version) async {
    try {
      await _db.setSetting(_key, version);
      return const Ok(null);
    } on Object {
      return const Err(LocalDatabaseFailure());
    }
  }
}
