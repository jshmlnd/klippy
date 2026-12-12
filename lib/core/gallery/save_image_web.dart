import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// A browser cannot write to the photo library, so the strip is downloaded.
Future<void> saveImage(Uint8List jpg, String fileName) async {
  final url = web.URL.createObjectURL(web.Blob(
      [jpg.toJS].toJS, web.BlobPropertyBag(type: 'image/jpeg')));
  web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..click();
  web.URL.revokeObjectURL(url);
}
