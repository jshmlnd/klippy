import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// The album's files, in the app's documents folder.
class AlbumFiles {
  /// [directory] is for tests.
  AlbumFiles([this._directory]);

  final Directory? _directory;
  Directory? _resolved;

  Future<File> _file(String name) async {
    var dir = _resolved;
    if (dir == null) {
      dir = _directory ??
          Directory(
              '${(await getApplicationDocumentsDirectory()).path}${Platform.pathSeparator}gallery');
      await dir.create(recursive: true);
      _resolved = dir;
    }
    return File('${dir.path}${Platform.pathSeparator}$name');
  }

  Future<Uint8List?> read(String name) async {
    final file = await _file(name);
    return await file.exists() ? file.readAsBytes() : null;
  }

  /// Writes through a temporary file, so a crash cannot leave half a file.
  Future<void> write(String name, Uint8List bytes) async {
    final file = await _file(name);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(file.path);
  }

  Future<void> delete(String name) async {
    final file = await _file(name);
    if (await file.exists()) await file.delete();
  }
}
