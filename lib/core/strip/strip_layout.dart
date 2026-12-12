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
    final photosTop = top;
    final photosBottom = h - captionHeight;
    final count = preset.photoCount;

    // Square photos: the slot is as wide as the column allows, capped by the
    // height left for each one, and the block is centred in the photo area.
    final area = photosBottom - photosTop;
    final available = area - (count - 1) * gap;
    final slot = photoWidth < available ~/ count ? photoWidth : available ~/ count;
    final blockHeight = count * slot + (count - 1) * gap;
    final firstTop = photosTop + ((area - blockHeight) / 2).round();
    final left = ((w - slot) / 2).roundToDouble();
    final photoRects = [
      for (var i = 0; i < count; i++)
        Rect.fromLTWH(left, (firstTop + i * (slot + gap)).toDouble(),
            slot.toDouble(), slot.toDouble()),
    ];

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
