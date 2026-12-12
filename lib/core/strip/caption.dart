const int maxPlaceLength = 28;

String stripCaption({required DateTime date, required String place}) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final year = (date.year % 100).toString().padLeft(2, '0');
  final caption = '$day.$month.$year';

  var cleaned = place.replaceAll(RegExp(r'\s+'), ' ').trim().toUpperCase();
  if (cleaned.isEmpty) return caption;
  if (cleaned.length > maxPlaceLength) {
    cleaned = '${cleaned.substring(0, maxPlaceLength - 1)}…';
  }
  return '$caption · $cleaned';
}
