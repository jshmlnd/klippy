import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// One flat colour.
Uint8List solidJpg(int width, int height, img.ColorRgb8 color) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: color);
  return Uint8List.fromList(img.encodeJpg(image));
}

/// Left half one colour, right half the other.
Uint8List splitJpg(
    int width, int height, img.ColorRgb8 left, img.ColorRgb8 right) {
  final image = img.Image(width: width, height: height);
  final half = width ~/ 2;
  img.fillRect(image, x1: 0, y1: 0, x2: half - 1, y2: height - 1, color: left);
  img.fillRect(
      image, x1: half, y1: 0, x2: width - 1, y2: height - 1, color: right);
  return Uint8List.fromList(img.encodeJpg(image));
}

/// A diagonal two-colour gradient with ±10 noise per channel, so it compresses
/// like a real photo instead of like flat colour.
Uint8List photoLikeJpg(int width, int height, int seed) {
  final random = Random(seed);
  const start = [30, 60, 120];
  const end = [230, 180, 60];
  final bytes = Uint8List(width * height * 3);
  final span = width + height - 2;
  var i = 0;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final t = (x + y) / span;
      for (var channel = 0; channel < 3; channel++) {
        final value = start[channel] +
            (end[channel] - start[channel]) * t +
            random.nextInt(21) -
            10;
        bytes[i++] = value.round().clamp(0, 255);
      }
    }
  }
  final image = img.Image.fromBytes(
      width: width, height: height, bytes: bytes.buffer, numChannels: 3);
  return Uint8List.fromList(img.encodeJpg(image));
}
