import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// The album's files, in this browser's IndexedDB. Clearing the site's data
/// removes them.
class AlbumFiles {
  static const _store = 'files';
  Future<web.IDBDatabase>? _database;

  Future<web.IDBDatabase> _open() {
    final request = web.window.indexedDB.open('klippy-album', 1);
    request.onupgradeneeded = ((web.Event _) {
      (request.result as web.IDBDatabase).createObjectStore(_store);
    }).toJS;
    return _done(request).then((result) => result as web.IDBDatabase);
  }

  Future<JSAny?> _done(web.IDBRequest request) {
    final completer = Completer<JSAny?>();
    request.onsuccess = ((web.Event _) => completer.complete(request.result)).toJS;
    request.onerror = ((web.Event _) => completer.completeError(
        StateError(request.error?.message ?? 'Browser storage failed'))).toJS;
    return completer.future;
  }

  /// Runs one request and, for writes, waits for the commit so that a full
  /// disk is reported instead of silently dropped.
  Future<JSAny?> _run(
      String mode, web.IDBRequest Function(web.IDBObjectStore) body) async {
    final database = await (_database ??= _open());
    final transaction = database.transaction(_store.toJS, mode);
    final committed = Completer<void>();
    transaction.oncomplete = ((web.Event _) => committed.complete()).toJS;
    transaction.onabort = ((web.Event _) => committed.completeError(
        StateError(transaction.error?.message ?? 'Browser storage failed'))).toJS;
    final result = _done(body(transaction.objectStore(_store)));
    return (await Future.wait([result, committed.future])).first as JSAny?;
  }

  Future<Uint8List?> read(String name) async {
    final value = await _run('readonly', (store) => store.get(name.toJS));
    return value.isUndefinedOrNull ? null : (value as JSUint8Array).toDart;
  }

  Future<void> write(String name, Uint8List bytes) =>
      _run('readwrite', (store) => store.put(bytes.toJS, name.toJS));

  Future<void> delete(String name) =>
      _run('readwrite', (store) => store.delete(name.toJS));
}
