import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooth_app/core/strip/strip_layout.dart';

void main() {
  group('StripLayout', () {
    test('four 4:3 photos stacked on a 1200 px strip, with a caption area', () {
      final layout = StripLayout.forWidth(1200, withCaption: true);

      expect(layout.width, 1200);
      expect(layout.height, 3600);
      // 2:6 exactly, so a strip prints edge to edge on 2x6 paper.
      expect(layout.width * 3, layout.height);
      expect(layout.photoRects, hasLength(4));
      expect(layout.photoRects.first, const Rect.fromLTWH(60, 60, 1080, 810));
      expect(layout.photoRects[1].top, 910);
      expect(layout.photoRects.last.bottom, 3420);
      expect(layout.captionRect, const Rect.fromLTWH(60, 3420, 1080, 180));
    });

    test('the master has no caption area', () {
      final layout = StripLayout.forWidth(1200, withCaption: false);

      expect(layout.height, 3480);
      expect(layout.captionRect, Rect.zero);
      expect(layout.photoRects, hasLength(4));
    });

    test('scales down to thumbnail width', () {
      final layout = StripLayout.forWidth(300, withCaption: true);

      expect(layout.photoRects.first, const Rect.fromLTWH(15, 15, 270, 203));
      expect(layout.height, 902);
    });
  });

  group('centerCrop', () {
    test('crops the sides of a 16:9 photo', () {
      expect(centerCrop(const Size(1920, 1080)), const Rect.fromLTWH(240, 0, 1440, 1080));
    });

    test('crops the top and bottom of a portrait photo', () {
      expect(centerCrop(const Size(1080, 1440)), const Rect.fromLTWH(0, 315, 1080, 810));
    });

    test('keeps a 4:3 photo whole', () {
      expect(centerCrop(const Size(1440, 1080)), const Rect.fromLTWH(0, 0, 1440, 1080));
    });
  });
}
