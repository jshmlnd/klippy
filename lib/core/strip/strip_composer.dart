import 'dart:typed_data';
import 'dart:ui' as ui;

import 'strip_frame.dart';
import 'strip_preset.dart';

/// The frameless master JPEG and its thumbnail, ready to upload.
class StripDraft {
  /// The shots, no frame, no caption, in the layout of [preset].
  final Uint8List masterJpg;

  /// The master at thumbnail width.
  final Uint8List thumbJpg;

  /// The paper layout the master was composed for.
  final StripPreset preset;

  const StripDraft({
    required this.masterJpg,
    required this.thumbJpg,
    this.preset = StripPreset.twoBySixFour,
  });
}

abstract class StripComposer {
  Future<StripDraft> compose(
      {required List<Uint8List> shots,
      required bool mirror,
      StripPreset preset = StripPreset.twoBySixFour});

  Future<ui.Image> renderFramedImage(
      {required Uint8List masterJpg,
      required StripFrame frame,
      required String caption,
      StripPreset preset = StripPreset.twoBySixFour});

  Future<Uint8List> renderFramedJpg(
      {required Uint8List masterJpg,
      required StripFrame frame,
      required String caption,
      StripPreset preset = StripPreset.twoBySixFour});
}
