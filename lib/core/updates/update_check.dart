import 'dart:convert';
import 'dart:io';

/// The version shipped in this build. Bump it together with the release tag.
const String appVersion = '0.2.0';

/// The GitHub repository the releases are published to.
const String releasesRepo = 'jshmlnd/klippy';

/// The newest published release tag (e.g. `v0.1.1`), or null when GitHub
/// answers without one.
// shortcut: dart:io works on mobile and desktop but not web; swap for package:http when web is added.
Future<String?> fetchLatestTag() async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(
        Uri.parse('https://api.github.com/repos/$releasesRepo/releases/latest'));
    request.headers.set('User-Agent', 'Klippy/$appVersion');
    request.headers.set('Accept', 'application/vnd.github+json');
    final response = await request.close();
    if (response.statusCode != 200) return null;
    final body = await response.transform(utf8.decoder).join();
    final tag = (jsonDecode(body) as Map<String, dynamic>)['tag_name'];
    return tag is String ? tag : null;
  } finally {
    client.close();
  }
}

/// True when [latestTag] names a version after [current].
bool isNewer(String latestTag, String current) {
  final latest = _parts(latestTag);
  final mine = _parts(current);
  for (var i = 0; i < 3; i++) {
    final a = i < latest.length ? latest[i] : 0;
    final b = i < mine.length ? mine[i] : 0;
    if (a != b) return a > b;
  }
  return false;
}

List<int> _parts(String tag) => tag
    .trim()
    .replaceFirst(RegExp(r'^[vV]'), '')
    .split('.')
    .map((part) => int.tryParse(part) ?? 0)
    .toList();
