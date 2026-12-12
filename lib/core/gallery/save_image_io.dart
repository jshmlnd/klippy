import 'dart:typed_data';

import 'package:saver_gallery/saver_gallery.dart';

import 'gallery_saver.dart';

Future<void> saveImage(Uint8List jpg, String fileName) async {
  final result = await SaverGallery.saveImage(
    jpg,
    quality: 100,
    fileName: fileName,
    albumPath: 'Klippy',
    skipIfExists: false,
  );
  if (!result.isSuccess) {
    throw GallerySaveException(result.errorMessage ?? 'Unknown error');
  }
}
