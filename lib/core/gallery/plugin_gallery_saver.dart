import 'dart:typed_data';

import 'gallery_saver.dart';
import 'save_image_io.dart' if (dart.library.js_interop) 'save_image_web.dart';

/// The real gallery: the phone's photos, or a download on the web.
class PluginGallerySaver implements GallerySaver {
  const PluginGallerySaver();

  @override
  Future<void> saveStrip(Uint8List jpg,
          {required DateTime date, required String place}) =>
      saveImage(jpg, stripFileName(date, place));
}
