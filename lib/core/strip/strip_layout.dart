import 'dart:ui';

import 'strip_preset.dart';

class StripLayout {
  const StripLayout({
    required this.width,
    required this.height,
    required this.photoRects,
    required this.captionRect,
  });

  final int width;
  final int height;
  final List<Rect> photoRects;
  final Rect captionRect;

  /// Lays [preset] out at [width] (the preset's own width by default).
  ///
  /// The photo slots are computed as if the caption were drawn, even when it
  /// is not, so the frameless master and the framed strip line up one to one.
  static StripLayout forPreset(StripPreset preset,
      {int? width, bool withCaption = true}) {
    final w = width ?? preset.width;
    final scale = w / preset.width;
    final h = (preset.height * scale).round();
    final short =
        (preset.width < preset.height ? preset.width : preset.height) * scale;
    final side = (short * 0.05).round();
    final top = side;
    final gap = (short / 30).round();
    final captionHeight = (short * 0.15).round();

    final photoWidth = w - 2 * side;
    final photosTop = top;
    final photosBottom = h - captionHeight;
    final count = preset.photoCount;

    final photoRects = <Rect>[];
    if (count == 1) {
      // A single photo keeps its 4:3 shape, centred, so nothing is cropped
      // away on a 4x6 sheet.
      var pw = photoWidth;
      var ph = (pw * 3 / 4).round();
      final area = photosBottom - photosTop;
      if (ph > area) {
        ph = area;
        pw = (ph * 4 / 3).round();
      }
      photoRects.add(Rect.fromLTWH(
        ((w - pw) / 2).roundToDouble(),
        (photosTop + (area - ph) / 2).roundToDouble(),
        pw.toDouble(),
        ph.toDouble(),
      ));
    } else {
      final slotHeight = (photosBottom - photosTop - (count - 1) * gap) ~/ count;
      for (var i = 0; i < count; i++) {
        photoRects.add(Rect.fromLTWH(
          side.toDouble(),
          (photosTop + i * (slotHeight + gap)).toDouble(),
          photoWidth.toDouble(),
          slotHeight.toDouble(),
        ));
      }
    }

    final lastBottom = photoRects.isEmpty ? photosTop : photoRects.last.bottom;
    return StripLayout(
      width: w,
      height: withCaption ? h : lastBottom.round() + top,
      photoRects: photoRects,
      captionRect: withCaption
          ? Rect.fromLTWH(side.toDouble(), photosBottom.toDouble(),
              photoWidth.toDouble(), captionHeight.toDouble())
          : Rect.zero,
    );
  }
}

/// The largest centred rect of [aspect] that fits inside [source].
Rect centerCrop(Size source, {double aspect = 4 / 3}) {
  final width = source.width;
  final height = source.height;
  if (width / height > aspect) {
    final croppedWidth = height * aspect;
    return Rect.fromLTWH((width - croppedWidth) / 2, 0, croppedWidth, height);
  }
  final croppedHeight = width / aspect;
  return Rect.fromLTWH(0, (height - croppedHeight) / 2, width, croppedHeight);
}
