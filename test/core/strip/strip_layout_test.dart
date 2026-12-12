import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooth_app/core/strip/strip_layout.dart';
import 'package:photobooth_app/core/strip/strip_preset.dart';

void main() {
  group('StripLayout', () {
    test('2x6 4-photo: four 4:3 photos and a caption on 2:6 paper', () {
      final layout = StripLayout.forPreset(StripPreset.twoBySixFour);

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

    test('2x6 3-photo: three taller photos fill the same paper', () {
      final layout = StripLayout.forPreset(StripPreset.twoBySixThree);

      expect(layout.width, 1200);
      expect(layout.height, 3600);
      expect(layout.photoRects, hasLength(3));
      expect(layout.photoRects.first, const Rect.fromLTWH(60, 60, 1080, 1093));
      expect(layout.photoRects.last.bottom, closeTo(3420, 1));
    });

    test('4x6 portrait: one 4:3 photo centred on a 2:3 sheet', () {
      final layout = StripLayout.forPreset(StripPreset.fourBySixPortrait);

      expect(layout.width, 2400);
      expect(layout.height, 3600);
      expect(layout.photoRects.single, const Rect.fromLTWH(120, 870, 2160, 1620));
      expect(layout.captionRect, const Rect.fromLTWH(120, 3240, 2160, 360));
    });

    test('4x6 landscape: one 4:3 photo centred on a 3:2 sheet', () {
      final layout = StripLayout.forPreset(StripPreset.fourBySixLandscape);

      expect(layout.width, 3600);
      expect(layout.height, 2400);
      expect(
          layout.photoRects.single, const Rect.fromLTWH(520, 120, 2560, 1920));
    });

    test('the master keeps the framed photo slots and has no caption', () {
      final framed = StripLayout.forPreset(StripPreset.twoBySixFour);
      final master =
          StripLayout.forPreset(StripPreset.twoBySixFour, withCaption: false);

      expect(master.height, 3480);
      expect(master.captionRect, Rect.zero);
      expect(master.photoRects, framed.photoRects);
    });

    test('scales down to thumbnail width', () {
      final layout = StripLayout.forPreset(StripPreset.twoBySixFour,
          width: 300, withCaption: false);

      expect(layout.photoRects.first, const Rect.fromLTWH(15, 15, 270, 202));
      expect(layout.height, 868);
    });
  });

  group('centerCrop', () {
    test('crops the sides of a 16:9 photo', () {
      expect(centerCrop(const Size(1920, 1080)),
          const Rect.fromLTWH(240, 0, 1440, 1080));
    });

    test('crops the top and bottom of a portrait photo', () {
      expect(centerCrop(const Size(1080, 1440)),
          const Rect.fromLTWH(0, 315, 1080, 810));
    });

    test('keeps a 4:3 photo whole', () {
      expect(centerCrop(const Size(1440, 1080)),
          const Rect.fromLTWH(0, 0, 1440, 1080));
    });
  });
}
