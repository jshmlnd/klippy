import 'package:flutter_test/flutter_test.dart';
import 'package:photobooth_app/core/strip/caption.dart';

void main() {
  group('stripCaption', () {
    test('prints the date and the place', () {
      expect(stripCaption(date: DateTime(2026, 3, 14), place: 'La Playa'), '14.03.26 · LA PLAYA');
    });

    test('prints the date alone when there is no place', () {
      expect(stripCaption(date: DateTime(2026, 3, 14), place: '   '), '14.03.26');
    });

    test('pads single-digit days and months', () {
      expect(stripCaption(date: DateTime(2026, 1, 2), place: ''), '02.01.26');
    });

    test('collapses spaces and uppercases the place', () {
      expect(stripCaption(date: DateTime(2026, 3, 14), place: '  the   noodle  bar '), '14.03.26 · THE NOODLE BAR');
    });

    test('cuts a long place to 28 characters', () {
      final caption = stripCaption(date: DateTime(2026, 3, 14), place: 'A' * 40);

      expect(caption.split(' · ').last, hasLength(28));
      expect(caption, endsWith('…'));
    });

    test('keeps accents and symbols', () {
      expect(stripCaption(date: DateTime(2026, 3, 14), place: 'Café ☕'), '14.03.26 · CAFÉ ☕');
    });
  });
}
