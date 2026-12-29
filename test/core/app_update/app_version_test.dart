import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/app_update/app_version.dart';

void main() {
  bool isOlder(String version, String than) =>
      AppVersion.tryParse(version)!.compareTo(AppVersion.tryParse(than)!) < 0;

  for (final (version, than) in [
    ('1.0.9', '1.1.0'),
    ('1.9.0', '1.10.0'),
    ('1.1.1', '1.1.2'),
    ('1.99.99', '2.0.0'),
  ]) {
    test('$version is older than $than', () {
      expect(isOlder(version, than), isTrue);
      expect(isOlder(than, version), isFalse);
    });
  }

  test('a version is not older than itself', () {
    expect(isOlder('1.1.0', '1.1.0'), isFalse);
  });

  for (final text in ['', '1.1', '1.1.0+4', 'v1.1.0', '1.1.x']) {
    test('«$text» is not a version', () {
      expect(AppVersion.tryParse(text), isNull);
    });
  }
}
