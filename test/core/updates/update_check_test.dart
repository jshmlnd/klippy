import 'package:flutter_test/flutter_test.dart';
import 'package:photobooth_app/core/updates/update_check.dart';

void main() {
  group('isNewer', () {
    test('a higher patch is newer', () {
      expect(isNewer('v0.1.1', '0.1.0'), isTrue);
    });

    test('the same version is not newer', () {
      expect(isNewer('v0.1.0', '0.1.0'), isFalse);
    });

    test('a higher minor beats a higher patch', () {
      expect(isNewer('v0.2', '0.1.9'), isTrue);
    });

    test('a lower version is not newer', () {
      expect(isNewer('v0.0.9', '0.1.0'), isFalse);
    });

    test('an unparseable tag counts as zero', () {
      expect(isNewer('garbage', '0.1.0'), isFalse);
    });
  });
}
