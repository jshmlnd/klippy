import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooth_app/core/strip/strip_layout.dart';
import 'package:photobooth_app/core/strip/strip_preset.dart';

void main() {
  group('StripLayout', () {
    test('2x6 4-photo: four square photos and a caption on 2:6 paper', () {
      final layout = StripLayout.forPreset(StripPreset.twoBySixFour);

      expect(layout.width, 1200);
      expect(layout.height, 3600);
      // 2:6 exactly, so a strip prints edge to edge on 2x6 paper.
      expect(layout.width * 3, layout.height);
      expect(layout.photoRects, hasLength(4));
      expect(layout.photoRects.first, const Rect.fromLTWH(195, 60, 810, 810));
      expect(layout.photoRects[1].top, 910);
      expect(layout.photoRects.last.bottom, 3420);
      expect(layout.captionRect, const Rect.fromLTWH(60, 3420, 1080, 180));
    });

    test('2x6 3-photo: three square photos fill the same paper', () {
      final layout = StripLayout.forPreset(StripPreset.twoBySixThree);

      expect(layout.width, 1200);
      expect(layout.height, 3600);
      expect(layout.photoRects, hasLength(3));
      expect(layout.photoRects.first, const Rect.fromLTWH(60, 80, 1080, 1080));
      expect(layout.photoRects.last.bottom, 3400);
    });

    test('4x6 portrait: one square photo centred on a 2:3 sheet', () {
      final layout = StripLayout.forPreset(StripPreset.fourBySixPortrait);

      expect(layout.width, 2400);
      expect(layout.height, 3600);
      expect(layout.photoRects.single, const Rect.fromLTWH(120, 600, 2160, 2160));
      expect(layout.captionRect, const Rect.fromLTWH(120, 3240, 2160, 360));
    });

    test('4x6 landscape: one square photo centred on a 3:2 sheet', () {
      final layout = StripLayout.forPreset(StripPreset.fourBySixLandscape);

      expect(layout.width, 3600);
      expect(layout.height, 2400);
      expect(
          layout.photoRects.single, const Rect.fromLTWH(840, 120, 1920, 1920));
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

      expect(layout.photoRects.first, const Rect.fromLTWH(49, 16, 202, 202));
      expect(layout.height, 869);
    });
  });

  group('centerCrop', () {
    test('crops the sides of a 16:9 photo to a square', () {
      expect(centerCrop(const Size(1920, 1080)),
          const Rect.fromLTWH(420, 0, 1080, 1080));
    });

    test('crops the top and bottom of a portrait photo to a square', () {
      expect(centerCrop(const Size(1080, 1440)),
          const Rect.fromLTWH(0, 180, 1080, 1080));
    });

    test('keeps a square photo whole', () {
      expect(centerCrop(const Size(1080, 1080)),
          const Rect.fromLTWH(0, 0, 1080, 1080));
    });
  });
}
