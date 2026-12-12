import 'dart:typed_data';

class GallerySaveException implements Exception {
  final String message;
  const GallerySaveException(this.message);
}

abstract class GallerySaver {
  Future<void> saveStrip(Uint8List jpg,
      {required DateTime date, required String place});
}

/// `Photobooth_yyyy-MM-dd[_Place].jpg`, place reduced to at most 28
/// letters, digits or underscores.
String stripFileName(DateTime date, String place) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final base = 'Photobooth_${date.year}-$month-$day';
  final cleaned = place
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  final cut = cleaned.length > 28 ? cleaned.substring(0, 28) : cleaned;
  return cut.isEmpty ? '$base.jpg' : '${base}_$cut.jpg';
}
