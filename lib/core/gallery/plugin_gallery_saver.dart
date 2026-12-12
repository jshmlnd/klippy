import 'dart:typed_data';

import 'package:saver_gallery/saver_gallery.dart';

import 'gallery_saver.dart';

/// The real gallery behind the `saver_gallery` plugin.
class PluginGallerySaver implements GallerySaver {
  const PluginGallerySaver();

  @override
  Future<void> saveStrip(Uint8List jpg,
      {required DateTime date, required String place}) async {
    final result = await SaverGallery.saveImage(
      jpg,
      quality: 100,
      fileName: stripFileName(date, place),
      albumPath: 'Photobooth',
      skipIfExists: false,
    );
    if (!result.isSuccess) {
      throw GallerySaveException(result.errorMessage ?? 'Unknown error');
    }
  }
}
