import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:photobooth_app/core/strip/canvas_strip_composer.dart';
import 'package:photobooth_app/core/strip/strip_frame.dart';
import 'package:photobooth_app/core/strip/strip_layout.dart';
import 'package:photobooth_app/core/strip/strip_preset.dart';

import '../../support/fake_shots.dart';

final red = img.ColorRgb8(220, 30, 30);
final green = img.ColorRgb8(30, 200, 30);
final blue = img.ColorRgb8(30, 30, 220);
final yellow = img.ColorRgb8(230, 220, 30);

img.Pixel pixelAt(img.Image image, Rect rect) =>
    image.getPixel(rect.center.dx.round(), rect.center.dy.round());

void expectClose(img.Pixel actual, img.ColorRgb8 expected) {
  expect((actual.r - expected.r).abs(), lessThanOrEqualTo(12),
      reason: 'red channel');
  expect((actual.g - expected.g).abs(), lessThanOrEqualTo(12),
      reason: 'green channel');
  expect((actual.b - expected.b).abs(), lessThanOrEqualTo(12),
      reason: 'blue channel');
}

List<Uint8List> fourShots() => [
      solidJpg(1920, 1440, red),
      solidJpg(1920, 1440, green),
      solidJpg(1920, 1440, blue),
      solidJpg(1920, 1440, yellow),
    ];

/// A 4 px black-and-white checkerboard: fine detail that only survives a
/// downscale if neighbouring pixels are averaged instead of point-sampled.
Uint8List checkerboardJpg(int width, int height) {
  final bytes = Uint8List(width * height * 3);
  var i = 0;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final value = ((x ~/ 4) + (y ~/ 4)).isEven ? 255 : 0;
      bytes[i++] = value;
      bytes[i++] = value;
      bytes[i++] = value;
    }
  }
  final image = img.Image.fromBytes(
      width: width, height: height, bytes: bytes.buffer, numChannels: 3);
  return Uint8List.fromList(img.encodeJpg(image));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCaptionFont);

  test('the master holds the four shots in order', () async {
    final draft =
        await const CanvasStripComposer().compose(shots: fourShots(), mirror: false);

    final master = img.decodeJpg(draft.masterJpg)!;
    final layout = StripLayout.forPreset(StripPreset.twoBySixFour, withCaption: false);
    expect(master.width, 1200);
    expect(master.height, 3120);
    expectClose(pixelAt(master, layout.photoRects[0]), red);
    expectClose(pixelAt(master, layout.photoRects[1]), green);
    expectClose(pixelAt(master, layout.photoRects[2]), blue);
    expectClose(pixelAt(master, layout.photoRects[3]), yellow);
  });

  test('the thumbnail is 300 px wide', () async {
    final draft =
        await const CanvasStripComposer().compose(shots: fourShots(), mirror: false);

    final thumb = img.decodeJpg(draft.thumbJpg)!;
    expect(thumb.width, 300);
    expect(thumb.height, 780);
  });

  test('mirroring flips each shot left to right', () async {
    final shot = splitJpg(1920, 1440, red, blue);
    final draft = await const CanvasStripComposer()
        .compose(shots: [shot, shot, shot, shot], mirror: true);

    final master = img.decodeJpg(draft.masterJpg)!;
    final rect = StripLayout.forPreset(StripPreset.twoBySixFour, withCaption: false).photoRects.first;
    expectClose(
        pixelAt(
            master,
            Rect.fromLTWH(
                rect.left + rect.width * 0.25, rect.top, 1, rect.height)),
        blue);
    expectClose(
        pixelAt(
            master,
            Rect.fromLTWH(
                rect.left + rect.width * 0.75, rect.top, 1, rect.height)),
        red);
  });

  test('a framed strip is the master plus a caption area in the frame colour',
      () async {
    final draft =
        await const CanvasStripComposer().compose(shots: fourShots(), mirror: false);

    final framed = await const CanvasStripComposer().renderFramedImage(
        masterJpg: draft.masterJpg,
        frame: StripFrame.black,
        caption: '14.03.26 · LA PLAYA');

    expect(framed.width, 1200);
    expect(framed.height, 3600);
    final bytes = (await framed.toByteData(format: ImageByteFormat.rawRgba))!
        .buffer
        .asUint8List();
    expect(bytes[0], 17); // pixel (2, 2) is in the black margin
    expect(bytes[1], 17);
    expect(bytes[2], 17);
    var ink = 0; // caption-coloured pixels inside the caption area
    final caption = StripLayout.forPreset(StripPreset.twoBySixFour).captionRect;
    for (var y = caption.top.round(); y < caption.bottom.round(); y++) {
      for (var x = caption.left.round(); x < caption.right.round(); x++) {
        final i = (y * 1200 + x) * 4;
        if (bytes[i] > 200 && bytes[i + 1] > 200 && bytes[i + 2] > 200) ink++;
      }
    }
    expect(ink, greaterThan(500));
  });

  test('the framed JPEG decodes at strip size', () async {
    final draft =
        await const CanvasStripComposer().compose(shots: fourShots(), mirror: false);

    final jpg = await const CanvasStripComposer().renderFramedJpg(
        masterJpg: draft.masterJpg, frame: StripFrame.white, caption: '14.03.26');

    final decoded = img.decodeJpg(jpg)!;
    expect(decoded.width, 1200);
    expect(decoded.height, 3600);
  });

  test('a caption with an accent and an emoji renders', () async {
    final draft =
        await const CanvasStripComposer().compose(shots: fourShots(), mirror: false);

    await const CanvasStripComposer().renderFramedImage(
        masterJpg: draft.masterJpg,
        frame: StripFrame.kraft,
        caption: '14.03.26 · CAFÉ ☕');
  });

  test('downscaled shots are averaged, not point-sampled', () async {
    final shot = checkerboardJpg(1920, 1440);

    final draft =
        await const CanvasStripComposer().compose(shots: [shot, shot, shot, shot], mirror: false);

    final thumb = img.decodeJpg(draft.thumbJpg)!;
    final rect = StripLayout.forPreset(StripPreset.twoBySixFour, width: 300, withCaption: false).photoRects.first;
    var mid = 0;
    var total = 0;
    for (var y = rect.top.round() + 20; y < rect.bottom.round() - 20; y++) {
      for (var x = rect.left.round() + 20; x < rect.right.round() - 20; x++) {
        final pixel = thumb.getPixel(x, y);
        final value = (pixel.r + pixel.g + pixel.b) / 3;
        if (value > 85 && value < 170) mid++;
        total++;
      }
    }
    expect(mid / total, greaterThan(0.5));
  });

  test('the master stays under 1 MB with photo-like 1080p shots', () async {
    final shots = List.generate(4, (i) => photoLikeJpg(1920, 1080, i + 1));

    final draft = await const CanvasStripComposer().compose(shots: shots, mirror: false);

    expect(draft.masterJpg.lengthInBytes, lessThanOrEqualTo(1000000));
  });
}
