import 'dart:typed_data';

import 'package:photobooth_app/core/gallery/gallery_saver.dart';

/// A saver that records what it was asked to save instead of writing files.
class FakeGallerySaver implements GallerySaver {
  final List<Uint8List> saved = [];
  final List<String> fileNames = [];
  String? failWith;

  @override
  Future<void> saveStrip(Uint8List jpg,
      {required DateTime date, required String place}) async {
    final fail = failWith;
    if (fail != null) throw GallerySaveException(fail);
    saved.add(jpg);
    fileNames.add(stripFileName(date, place));
  }
}
