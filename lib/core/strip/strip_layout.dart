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
    // 15% of the height is the blank bottom border of a real booth strip
    // (where the date and place print).
    final captionHeight = (h * 0.15).round();

    final photoWidth = w - 2 * side;
    final photosBottom = h - captionHeight;
    final count = preset.photoCount;

    // Photos run the full column, with the same margin at the sides and top,
    // and share whatever height the caption leaves. So their shape follows the
    // preset (3:2 on a 4-shot strip); the capture guide reads it from here.
    final photoHeight = (photosBottom - top - (count - 1) * gap) ~/ count;
    final photoRects = [
      for (var i = 0; i < count; i++)
        Rect.fromLTWH(
            side.toDouble(),
            (top + i * (photoHeight + gap)).toDouble(),
            photoWidth.toDouble(),
            photoHeight.toDouble()),
    ];

    final lastBottom = photoRects.isEmpty ? top : photoRects.last.bottom;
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
Rect centerCrop(Size source, {double aspect = 1}) {
  final width = source.width;
  final height = source.height;
  if (width / height > aspect) {
    final croppedWidth = height * aspect;
    return Rect.fromLTWH((width - croppedWidth) / 2, 0, croppedWidth, height);
  }
  final croppedHeight = width / aspect;
  return Rect.fromLTWH(0, (height - croppedHeight) / 2, width, croppedHeight);
}
