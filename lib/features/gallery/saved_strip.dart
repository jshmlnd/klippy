/// One strip kept in the app's own album.
class SavedStrip {
  final String id;
  final DateTime date;
  final String place;
  final DateTime savedAt;

  const SavedStrip({
    required this.id,
    required this.date,
    required this.place,
    required this.savedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'place': place,
        'saved_at': savedAt.toIso8601String(),
      };

  factory SavedStrip.fromJson(Map<String, dynamic> json) => SavedStrip(
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String),
        place: json['place'] as String? ?? '',
        savedAt: DateTime.parse(json['saved_at'] as String),
      );
}
