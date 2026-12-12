import 'dart:io';
import 'dart:typed_data';

import 'package:photobooth_app/features/gallery/saved_strip.dart';
import 'package:photobooth_app/features/gallery/strip_store.dart';

/// An in-memory album: real file IO never completes inside `testWidgets`.
class FakeStripStore implements StripStore {
  final Map<String, (SavedStrip, Uint8List)> _strips = {};

  @override
  Future<Directory> directory() async => Directory('fake-album');

  @override
  Future<List<SavedStrip>> load() async =>
      [for (final (strip, _) in _strips.values) strip];

  @override
  Future<SavedStrip> add(Uint8List jpg,
      {required DateTime date, required String place}) async {
    final strip = SavedStrip(
        id: '${_strips.length}', date: date, place: place, savedAt: date);
    _strips[strip.id] = (strip, jpg);
    return strip;
  }

  @override
  Future<void> remove(String id) async => _strips.remove(id);

  @override
  Future<Uint8List> read(SavedStrip strip) async => _strips[strip.id]!.$2;
}
