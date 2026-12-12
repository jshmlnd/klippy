import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import 'strip_composer.dart';
import 'strip_frame.dart';
import 'strip_layout.dart';
import 'strip_preset.dart';

const int thumbWidth = 300;
const int masterJpgQuality = 82;
const int thumbJpgQuality = 80;
const int framedJpgQuality = 90;
const String captionFontFamily = 'CourierPrime';

const ui.Color _paper = ui.Color(0xFFFFFFFF);

Future<void> loadCaptionFont() async {
  final loader = FontLoader(captionFontFamily)
    ..addFont(rootBundle.load('assets/fonts/CourierPrime-Regular.ttf'));
  await loader.load();
}

class CanvasStripComposer implements StripComposer {
  const CanvasStripComposer();

  @override
  Future<StripDraft> compose(
      {required List<Uint8List> shots,
      required bool mirror,
      StripPreset preset = StripPreset.twoBySixFour}) async {
    final images = <ui.Image>[];
    try {
      for (final shot in shots) {
        final codec = await ui.instantiateImageCodec(shot);
        final frame = await codec.getNextFrame();
        images.add(frame.image);
        codec.dispose();
      }

      final masterLayout = StripLayout.forPreset(preset, withCaption: false);
      final masterPicture = _recordStrip(images, masterLayout, mirror);
      final masterImage = await masterPicture
          .toImage(masterLayout.width, masterLayout.height);
      masterPicture.dispose();
      final masterJpg = await _encodeJpgImage(masterImage, masterJpgQuality);
      masterImage.dispose();

      final thumbLayout =
          StripLayout.forPreset(preset, width: thumbWidth, withCaption: false);
      final thumbPicture = _recordStrip(images, thumbLayout, mirror);
      final thumbImage =
          await thumbPicture.toImage(thumbLayout.width, thumbLayout.height);
      thumbPicture.dispose();
      final thumbJpg = await _encodeJpgImage(thumbImage, thumbJpgQuality);
      thumbImage.dispose();

      return StripDraft(
          masterJpg: masterJpg, thumbJpg: thumbJpg, preset: preset);
    } finally {
      for (final image in images) {
        image.dispose();
      }
    }
  }

  @override
  Future<ui.Image> renderFramedImage(
      {required Uint8List masterJpg,
      required StripFrame frame,
      required String caption,
      StripPreset preset = StripPreset.twoBySixFour}) async {
    final codec = await ui.instantiateImageCodec(masterJpg);
    final master = (await codec.getNextFrame()).image;
    codec.dispose();
    try {
      final layout = StripLayout.forPreset(preset);
      final picture = _recordFramed(master, frame, caption, preset);
      try {
        return await picture.toImage(layout.width, layout.height);
      } finally {
        picture.dispose();
      }
    } finally {
      master.dispose();
    }
  }

  @override
  Future<Uint8List> renderFramedJpg(
      {required Uint8List masterJpg,
      required StripFrame frame,
      required String caption,
      StripPreset preset = StripPreset.twoBySixFour}) async {
    final image = await renderFramedImage(
        masterJpg: masterJpg, frame: frame, caption: caption, preset: preset);
    try {
      return await _encodeJpgImage(image, framedJpgQuality);
    } finally {
      image.dispose();
    }
  }

  ui.Picture _recordStrip(
      List<ui.Image> images, StripLayout layout, bool mirror) {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawRect(
      ui.Rect.fromLTWH(
          0, 0, layout.width.toDouble(), layout.height.toDouble()),
      ui.Paint()..color = _paper,
    );
    for (var i = 0; i < images.length; i++) {
      final image = images[i];
      final target = layout.photoRects[i];
      final source = centerCrop(
          ui.Size(image.width.toDouble(), image.height.toDouble()),
          aspect: target.width / target.height);
      canvas.save();
      if (mirror) {
        canvas.translate(target.left + target.right, 0);
        canvas.scale(-1, 1);
      }
      canvas.drawImageRect(
          image,
          source,
          target,
          ui.Paint()..filterQuality = ui.FilterQuality.medium);
      canvas.restore();
    }
    return recorder.endRecording();
  }

  ui.Picture _recordFramed(
      ui.Image master, StripFrame frame, String caption, StripPreset preset) {
    final layout = StripLayout.forPreset(preset);
    final masterRects =
        StripLayout.forPreset(preset, withCaption: false).photoRects;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawRect(
      ui.Rect.fromLTWH(
          0, 0, layout.width.toDouble(), layout.height.toDouble()),
      ui.Paint()..color = frame.background,
    );
    // The master's own margins are white paper; only its photos belong on the
    // frame, so the frame colour shows in the margins and between shots.
    for (var i = 0; i < layout.photoRects.length; i++) {
      canvas.drawImageRect(
          master, masterRects[i], layout.photoRects[i], ui.Paint());
    }
    _paintCaption(canvas, layout.captionRect, caption, frame.caption);
    return recorder.endRecording();
  }

  void _paintCaption(
      ui.Canvas canvas, ui.Rect rect, String caption, ui.Color color) {
    final fontSize = 44.0 * rect.width / 1080;
    final painter = TextPainter(
      text: TextSpan(
        text: caption,
        style: TextStyle(
          color: color,
          fontFamily: captionFontFamily,
          fontSize: fontSize,
          letterSpacing: fontSize * 3 / 44,
          fontFamilyFallback: const ['Noto Color Emoji', 'sans-serif'],
        ),
      ),
      textAlign: ui.TextAlign.center,
      textDirection: ui.TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(minWidth: rect.width, maxWidth: rect.width);
    painter.paint(
        canvas, ui.Offset(rect.left, rect.top + (rect.height - painter.height) / 2));
    painter.dispose();
  }

  Future<Uint8List> _encodeJpgImage(ui.Image image, int quality) async {
    final width = image.width;
    final height = image.height;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return _encodeJpg(data!.buffer.asUint8List(), width, height, quality);
  }

  /// Encodes RGBA pixels to JPEG off the UI thread, so the app does not freeze
  /// while a multi-megapixel strip is compressed.
  // shortcut: a browser has no isolates, so the page pauses while it encodes;
  // use a web worker or the canvas encoder if that pause is too long.
  Future<Uint8List> _encodeJpg(
          Uint8List rgba, int width, int height, int quality) =>
      compute(_encodeJpgSync, (rgba, width, height, quality));
}

Uint8List _encodeJpgSync((Uint8List, int, int, int) job) {
  final (rgba, width, height, quality) = job;
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    numChannels: 4,
  );
  return img.encodeJpg(image, quality: quality);
}
