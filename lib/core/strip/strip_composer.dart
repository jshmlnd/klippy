import 'dart:typed_data';
import 'dart:ui' as ui;

import 'strip_frame.dart';

/// The frameless master JPEG and its thumbnail, ready to upload.
class StripDraft {
  /// Four shots, no frame, no caption.
  final Uint8List masterJpg;

  /// The master at thumbnail width.
  final Uint8List thumbJpg;

  const StripDraft({required this.masterJpg, required this.thumbJpg});
}

abstract class StripComposer {
  Future<StripDraft> compose(
      {required List<Uint8List> shots, required bool mirror});

  Future<ui.Image> renderFramedImage(
      {required Uint8List masterJpg,
      required StripFrame frame,
      required String caption});

  Future<Uint8List> renderFramedJpg(
      {required Uint8List masterJpg,
      required StripFrame frame,
      required String caption});
}
