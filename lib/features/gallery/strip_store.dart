import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'saved_strip.dart';

/// Keeps saved strips as JPEG files plus a JSON index, newest first.
///
/// [directory] and [now] are for tests; on the phone it uses the app's
/// documents folder.
class StripStore {
  StripStore({Directory? directory, DateTime Function()? now})
      : _directory = directory,
        _now = now ?? DateTime.now;

  final Directory? _directory;
  final DateTime Function() _now;
  Directory? _resolved;

  Future<Directory> directory() async {
    final existing = _resolved;
    if (existing != null) return existing;
    final dir = _directory ??
        Directory(
            '${(await getApplicationDocumentsDirectory()).path}${Platform.pathSeparator}gallery');
    await dir.create(recursive: true);
    return _resolved = dir;
  }

  File _imageFile(Directory dir, String id) =>
      File('${dir.path}${Platform.pathSeparator}$id.jpg');

  File _indexFile(Directory dir) =>
      File('${dir.path}${Platform.pathSeparator}index.json');

  Future<List<SavedStrip>> load() async {
    final dir = await directory();
    final file = _indexFile(dir);
    if (!await file.exists()) return [];
    try {
      final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final strips = [
        for (final item in data['strips'] as List)
          SavedStrip.fromJson(item as Map<String, dynamic>),
      ];
      strips.sort((a, b) => b.savedAt.compareTo(a.savedAt));
      return strips;
    } catch (_) {
      // A corrupt index should not lock the album. It is set aside so the next
      // save does not overwrite it; the image files stay on disk too.
      await file.rename('${file.path}.corrupt');
      return [];
    }
  }

  Future<SavedStrip> add(Uint8List jpg,
      {required DateTime date, required String place}) async {
    final dir = await directory();
    final savedAt = _now();
    final id = savedAt.microsecondsSinceEpoch.toString();
    await _imageFile(dir, id).writeAsBytes(jpg, flush: true);
    final strip =
        SavedStrip(id: id, date: date, place: place, savedAt: savedAt);
    final strips = await load();
    strips.insert(0, strip);
    await _writeIndex(dir, strips);
    return strip;
  }

  Future<void> remove(String id) async {
    final dir = await directory();
    final strips = await load();
    strips.removeWhere((strip) => strip.id == id);
    await _writeIndex(dir, strips);
    final file = _imageFile(dir, id);
    if (await file.exists()) await file.delete();
  }

  Future<Uint8List> read(SavedStrip strip) async {
    final dir = await directory();
    return _imageFile(dir, strip.id).readAsBytes();
  }

  Future<void> _writeIndex(Directory dir, List<SavedStrip> strips) async {
    final file = _indexFile(dir);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
        jsonEncode({'strips': [for (final strip in strips) strip.toJson()]}),
        flush: true);
    await tmp.rename(file.path);
  }
}
