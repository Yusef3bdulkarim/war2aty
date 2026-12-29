import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/app_update/minimum_app_version_store.dart';
import 'package:war2aty/core/app_update/usecases/is_update_required.dart';
import 'package:war2aty/core/database/app_database.dart';
import 'package:war2aty/core/env/app_environment.dart';
import 'package:war2aty/core/env/usecases/get_app_version.dart';

import '../../support/fakes.dart';

void main() {
  late AppDatabase db;
  late DriftMinimumAppVersionStore store;

  setUp(() {
    db = memoryDatabase();
    store = DriftMinimumAppVersionStore(db);
  });
  tearDown(() => db.close());

  Future<bool> isRequiredFor(String installed) => IsUpdateRequired(
    store,
    GetAppVersion(AppEnvironment.dev(isAndroid: true, appVersion: installed)),
  )();

  test('not before the server has named a minimum', () async {
    expect(await isRequiredFor('1.1.0'), isFalse);
  });

  test('for a version below the minimum', () async {
    await store.write('1.2.0');

    expect(await isRequiredFor('1.1.0'), isTrue);
  });

  test('not for the minimum itself', () async {
    await store.write('1.2.0');

    expect(await isRequiredFor('1.2.0'), isFalse);
  });

  test('not when the phone could not say which version is installed', () async {
    await store.write('1.2.0');

    expect(await isRequiredFor(AppEnvironment.fallbackAppVersion), isFalse);
  });

  test('not when the minimum is not a version', () async {
    await store.write('soon');

    expect(await isRequiredFor('1.1.0'), isFalse);
  });

  test('not when the saved minimum cannot be read', () async {
    await store.write('1.2.0');
    await db.close();

    expect(await isRequiredFor('1.1.0'), isFalse);
  });
}
