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

  group('parseLatestRelease', () {
    test('reads the tag and the APK asset', () {
      final release = parseLatestRelease('''
        {"tag_name": "v0.2.0", "assets": [
          {"name": "notes.txt", "browser_download_url": "https://x/notes.txt"},
          {"name": "klippy.apk", "browser_download_url": "https://x/klippy.apk"}
        ]}''');

      expect(release!.tag, 'v0.2.0');
      expect(release.apkUrl, 'https://x/klippy.apk');
    });

    test('is null when the release has no APK', () {
      expect(
          parseLatestRelease(
              '{"tag_name": "v0.2.0", "assets": [{"name": "notes.txt", "browser_download_url": "https://x"}]}'),
          isNull);
    });

    test('is null for a malformed body', () {
      expect(parseLatestRelease('not json'), isNull);
    });
  });
}
