import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooth_app/features/gallery/album_files.dart';
import 'package:photobooth_app/features/gallery/strip_store.dart';

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('album');
  });

  tearDown(() => directory.delete(recursive: true));

  test('a strip survives a reload', () async {
    final store = StripStore(
        files: AlbumFiles(directory), now: () => DateTime(2026, 3, 14, 19, 30));
    final added = await store.add(Uint8List.fromList([1, 2, 3]),
        date: DateTime(2026, 3, 14), place: 'La Playa');

    final reopened = StripStore(files: AlbumFiles(directory));
    final strips = await reopened.load();

    expect(strips.single.id, added.id);
    expect(strips.single.place, 'La Playa');
    expect(strips.single.date, DateTime(2026, 3, 14));
    expect(await reopened.read(strips.single), [1, 2, 3]);
  });

  test('strips load newest first', () async {
    var clock = DateTime(2026, 2, 14);
    final store = StripStore(files: AlbumFiles(directory), now: () => clock);
    await store.add(Uint8List.fromList([1]),
        date: DateTime(2026, 2, 14), place: 'Home');
    clock = DateTime(2026, 3, 14);
    await store.add(Uint8List.fromList([2]),
        date: DateTime(2026, 3, 14), place: 'La Playa');

    final strips = await store.load();

    expect(strips.map((strip) => strip.place), ['La Playa', 'Home']);
  });

  test('remove deletes the entry and its file', () async {
    final store = StripStore(
        files: AlbumFiles(directory), now: () => DateTime(2026, 3, 14, 19, 30));
    final added = await store.add(Uint8List.fromList([1]),
        date: DateTime(2026, 3, 14), place: 'La Playa');

    await store.remove(added.id);

    expect(await store.load(), isEmpty);
    expect(
        File('${directory.path}${Platform.pathSeparator}${added.id}.jpg')
            .existsSync(),
        isFalse);
  });

  test('a corrupt index loads as empty instead of throwing', () async {
    await File('${directory.path}${Platform.pathSeparator}index.json')
        .writeAsString('not json');

    expect(await StripStore(files: AlbumFiles(directory)).load(), isEmpty);
    expect(
        File('${directory.path}${Platform.pathSeparator}index.json.corrupt')
            .readAsStringSync(),
        'not json');
  });
}
