import 'dart:convert';
import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

/// The version shipped in this build. Bump it together with the release tag.
const String appVersion = '0.5.0';

/// The GitHub repository the releases are published to.
const String releasesRepo = 'jshmlnd/klippy';

/// A published release with its installable APK.
class ReleaseInfo {
  final String tag;
  final String apkUrl;

  const ReleaseInfo({required this.tag, required this.apkUrl});
}

/// The newest published release, or null when GitHub answers without one.
// shortcut: dart:io works on mobile and desktop but not web; swap for package:http when web is added.
Future<ReleaseInfo?> fetchLatestRelease() async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(
        Uri.parse('https://api.github.com/repos/$releasesRepo/releases/latest'));
    request.headers.set('User-Agent', 'Klippy/$appVersion');
    request.headers.set('Accept', 'application/vnd.github+json');
    final response = await request.close();
    if (response.statusCode != 200) return null;
    final body = await response.transform(utf8.decoder).join();
    return parseLatestRelease(body);
  } finally {
    client.close();
  }
}

/// Reads the tag and the first `.apk` asset out of the release JSON.
ReleaseInfo? parseLatestRelease(String json) {
  final Object? data;
  try {
    data = jsonDecode(json);
  } on FormatException {
    return null;
  }
  if (data is! Map<String, dynamic>) return null;
  final tag = data['tag_name'];
  final assets = data['assets'];
  if (tag is! String || assets is! List) return null;
  for (final asset in assets) {
    if (asset is Map<String, dynamic>) {
      final name = asset['name'];
      final url = asset['browser_download_url'];
      if (name is String && name.endsWith('.apk') && url is String) {
        return ReleaseInfo(tag: tag, apkUrl: url);
      }
    }
  }
  return null;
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

/// Downloads the release APK and hands it to the system installer.
Future<void> downloadAndInstall(ReleaseInfo release,
    {void Function(double? progress)? onProgress}) async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/klippy-${release.tag}.apk');
  final client = HttpClient();
  try {
    final request = await client.getUrl(Uri.parse(release.apkUrl));
    request.headers.set('User-Agent', 'Klippy/$appVersion');
    final response = await request.close();
    if (response.statusCode != 200) {
      throw HttpException(
          'The update could not be downloaded (${response.statusCode}).');
    }
    final total = response.contentLength > 0 ? response.contentLength : null;
    final sink = file.openWrite();
    var received = 0;
    try {
      await for (final chunk in response) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(total == null ? null : received / total);
      }
    } finally {
      await sink.close();
    }
    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) {
      throw Exception(result.message);
    }
  } finally {
    client.close();
  }
}
