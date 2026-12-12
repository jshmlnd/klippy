import 'dart:ui';

const int _baseWidth = 1200;
const int _sideMargin = 60;
const int _topMargin = 60;
const int _gap = 40;
const int _captionHeight = 180; // keeps the framed strip exactly 2:6, i.e. 2x6 paper
const int _photoCount = 4;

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

  static StripLayout forWidth(int width, {required bool withCaption}) {
    final scale = width / _baseWidth;
    final side = (_sideMargin * scale).round();
    final top = (_topMargin * scale).round();
    final gap = (_gap * scale).round();
    final captionHeight = (_captionHeight * scale).round();
    final photoWidth = width - 2 * side;
    final photoHeight = (photoWidth * 3 / 4).round();

    final photoRects = [
      for (var i = 0; i < _photoCount; i++)
        Rect.fromLTWH(
          side.toDouble(),
          (top + i * (photoHeight + gap)).toDouble(),
          photoWidth.toDouble(),
          photoHeight.toDouble(),
        ),
    ];
    final photosBottom =
        top + _photoCount * photoHeight + (_photoCount - 1) * gap;

    return StripLayout(
      width: width,
      height: withCaption ? photosBottom + captionHeight : photosBottom + top,
      photoRects: photoRects,
      captionRect: withCaption
          ? Rect.fromLTWH(
              side.toDouble(),
              photosBottom.toDouble(),
              photoWidth.toDouble(),
              captionHeight.toDouble(),
            )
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
