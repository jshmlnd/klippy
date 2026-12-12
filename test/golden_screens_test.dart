import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooth_app/core/prefs/app_prefs.dart';
import 'package:photobooth_app/core/strip/canvas_strip_composer.dart';
import 'package:photobooth_app/core/strip/strip_composer.dart';
import 'package:photobooth_app/core/strip/strip_frame.dart';
import 'package:photobooth_app/core/strip/strip_preset.dart';
import 'package:photobooth_app/core/theme/klippy_theme.dart';
import 'package:photobooth_app/features/capture/camera_screen.dart';
import 'package:photobooth_app/features/home/home_screen.dart';
import 'package:photobooth_app/features/result/result_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_camera_service.dart';
import 'support/fake_gallery_saver.dart';
import 'support/fake_shots.dart';

/// The screens as they ship, rendered at one Android phone size.
Future<void> _loadFonts() async {
  await loadCaptionFont();
  final caveat = FontLoader('Caveat')
    ..addFont(rootBundle.load('assets/fonts/Caveat.ttf'));
  await caveat.load();
}

Future<void> _pump(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(theme: klippyTheme(), home: home),
  );
}

/// A warm two-people preview instead of the fake's blank box.
class _PreviewCamera extends FakeCameraService {
  @override
  Widget buildPreview() => CustomPaint(painter: _PreviewPainter());
}

class _PreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7A6357), Color(0xFF2E2622)],
        ).createShader(rect),
    );
    final figure = Paint()..color = const Color(0xFF1C1613);
    for (final dx in [0.34, 0.66]) {
      final head = Offset(size.width * dx, size.height * 0.42);
      canvas.drawCircle(head, size.width * 0.11, figure);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(head.dx, size.height * 0.72),
            width: size.width * 0.34,
            height: size.height * 0.5,
          ),
          Radius.circular(size.width * 0.16),
        ),
        figure,
      );
    }
  }

  @override
  bool shouldRepaint(_PreviewPainter oldDelegate) => false;
}

/// A strip that draws in-process, so the golden settles without isolates.
class _GoldenComposer implements StripComposer {
  @override
  Future<StripDraft> compose({
    required List<Uint8List> shots,
    required bool mirror,
    StripPreset preset = StripPreset.twoBySixFour,
  }) async =>
      StripDraft(
        masterJpg: photoLikeJpg(120, 160, 1),
        thumbJpg: photoLikeJpg(30, 40, 2),
        preset: preset,
      );

  @override
  Future<ui.Image> renderFramedImage({
    required Uint8List masterJpg,
    required StripFrame frame,
    required String caption,
    StripPreset preset = StripPreset.twoBySixFour,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    const width = 240.0;
    const height = 720.0;
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width, height),
      ui.Paint()..color = frame.background,
    );
    final tones = [
      const Color(0xFF6D584C),
      const Color(0xFF8A7266),
      const Color(0xFF4E4038),
      const Color(0xFF7A6357),
    ];
    for (var i = 0; i < 4; i++) {
      final top = 12.0 + i * 168;
      canvas.drawRect(
        Rect.fromLTWH(12, top, width - 24, 156),
        ui.Paint()..color = tones[i],
      );
      canvas.drawCircle(
        Offset(width / 2 - 26, top + 70),
        26,
        ui.Paint()..color = const Color(0xFF2E2622),
      );
      canvas.drawCircle(
        Offset(width / 2 + 26, top + 70),
        26,
        ui.Paint()..color = const Color(0xFF3E322C),
      );
    }
    final captionPainter = TextPainter(
      text: TextSpan(
        text: caption,
        style: TextStyle(
          color: frame.caption,
          fontFamily: captionFontFamily,
          fontSize: 14,
          letterSpacing: 1,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout(maxWidth: width);
    captionPainter.paint(
      canvas,
      Offset((width - captionPainter.width) / 2, height - 34),
    );
    captionPainter.dispose();
    return recorder.endRecording().toImage(width.toInt(), height.toInt());
  }

  @override
  Future<Uint8List> renderFramedJpg({
    required Uint8List masterJpg,
    required StripFrame frame,
    required String caption,
    StripPreset preset = StripPreset.twoBySixFour,
  }) async =>
      Uint8List(0);
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('home page', (tester) async {
    await _pump(tester, const HomeScreen());
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/brand/klippy-app-icon.png'),
        tester.element(find.byType(HomeScreen)),
      );
    });
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(HomeScreen),
      matchesGoldenFile('goldens/home.png'),
    );
  });

  testWidgets('booth idle', (tester) async {
    await _pump(
      tester,
      CameraScreen(
        camera: _PreviewCamera(),
        composer: const CanvasStripComposer(),
        prefs: AppPrefs(),
        onStripReady: (_) {},
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await expectLater(
      find.byType(CameraScreen),
      matchesGoldenFile('goldens/camera.png'),
    );
  });

  testWidgets('booth counting down', (tester) async {
    await _pump(
      tester,
      CameraScreen(
        camera: _PreviewCamera(),
        composer: const CanvasStripComposer(),
        prefs: AppPrefs(),
        onStripReady: (_) {},
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('shutter')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await expectLater(
      find.byType(CameraScreen),
      matchesGoldenFile('goldens/camera_counting.png'),
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('result page', (tester) async {
    await _pump(
      tester,
      ResultScreen(
        draft: StripDraft(
          masterJpg: photoLikeJpg(120, 160, 1),
          thumbJpg: photoLikeJpg(30, 40, 2),
        ),
        composer: _GoldenComposer(),
        saver: FakeGallerySaver(),
        prefs: AppPrefs(),
        now: () => DateTime(2026, 3, 14),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(ResultScreen),
      matchesGoldenFile('goldens/result.png'),
    );
  });
}
