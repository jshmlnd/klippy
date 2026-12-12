import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:photobooth_app/core/strip/strip_composer.dart';
import 'package:photobooth_app/core/strip/strip_frame.dart';

/// A composer that records what it was asked to do instead of drawing.
class FakeComposer implements StripComposer {
  int composeCount = 0;
  bool lastMirror = false;
  Object? failOnCompose;
  final List<StripFrame> renderedFrames = [];
  final List<String> renderedCaptions = [];

  @override
  Future<StripDraft> compose(
      {required List<Uint8List> shots, required bool mirror}) async {
    composeCount++;
    lastMirror = mirror;
    final failure = failOnCompose;
    if (failure != null) throw failure;
    return StripDraft(masterJpg: Uint8List(0), thumbJpg: Uint8List(0));
  }

  @override
  Future<ui.Image> renderFramedImage(
      {required Uint8List masterJpg,
      required StripFrame frame,
      required String caption}) async {
    renderedFrames.add(frame);
    renderedCaptions.add(caption);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
        .drawRect(const ui.Rect.fromLTWH(0, 0, 4, 4), ui.Paint());
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(4, 4);
    } finally {
      picture.dispose();
    }
  }

  @override
  Future<Uint8List> renderFramedJpg(
      {required Uint8List masterJpg,
      required StripFrame frame,
      required String caption}) async {
    renderedFrames.add(frame);
    renderedCaptions.add(caption);
    return Uint8List(0);
  }
}
