import 'dart:convert';
import 'dart:typed_data';

import 'album_files.dart';
import 'saved_strip.dart';

/// Keeps saved strips as JPEG files plus a JSON index, newest first.
///
/// [files] and [now] are for tests.
class StripStore {
  StripStore({AlbumFiles? files, DateTime Function()? now})
      : _files = files ?? AlbumFiles(),
        _now = now ?? DateTime.now;

  static const _index = 'index.json';

  final AlbumFiles _files;
  final DateTime Function() _now;

  Future<List<SavedStrip>> load() async {
    final bytes = await _files.read(_index);
    if (bytes == null) return [];
    try {
      final data = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final strips = [
        for (final item in data['strips'] as List)
          SavedStrip.fromJson(item as Map<String, dynamic>),
      ];
      strips.sort((a, b) => b.savedAt.compareTo(a.savedAt));
      return strips;
    } catch (_) {
      // A corrupt index should not lock the album. It is set aside so the next
      // save does not overwrite it; the image files stay too.
      await _files.write('$_index.corrupt', bytes);
      await _files.delete(_index);
      return [];
    }
  }

  Future<SavedStrip> add(Uint8List jpg,
      {required DateTime date, required String place}) async {
    final savedAt = _now();
    final id = savedAt.microsecondsSinceEpoch.toString();
    await _files.write('$id.jpg', jpg);
    final strip =
        SavedStrip(id: id, date: date, place: place, savedAt: savedAt);
    final strips = await load();
    strips.insert(0, strip);
    await _writeIndex(strips);
    return strip;
  }

  Future<void> remove(String id) async {
    final strips = await load();
    strips.removeWhere((strip) => strip.id == id);
    await _writeIndex(strips);
    await _files.delete('$id.jpg');
  }

  /// Empty when the image is gone, so the screens show a blank frame.
  Future<Uint8List> read(SavedStrip strip) async =>
      await _files.read('${strip.id}.jpg') ?? Uint8List(0);

  Future<void> _writeIndex(List<SavedStrip> strips) => _files.write(
      _index,
      utf8.encode(jsonEncode(
          {'strips': [for (final strip in strips) strip.toJson()]})));
}
