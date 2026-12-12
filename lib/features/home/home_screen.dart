import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/camera/plugin_camera_service.dart';
import '../../core/prefs/app_prefs.dart';
import '../../core/strip/canvas_strip_composer.dart';
import '../../core/theme/klippy_theme.dart';
import '../../core/ui/page_turn_route.dart';
import '../../core/ui/paper.dart';
import '../capture/camera_screen.dart';
import '../gallery/gallery_screen.dart';
import 'check_updates_button.dart';

/// The album cover: one page, one action.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _start(BuildContext context) {
    Navigator.of(context).push(
      PageTurnRoute<void>(
        builder: (_) => CameraScreen(
          camera: PluginCameraService(),
          composer: const CanvasStripComposer(),
          prefs: AppPrefs(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(),
                const Expanded(child: _AlbumNote()),
                PaperButton(
                  onPressed: () => _start(context),
                  minHeight: 64,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.photo_camera_outlined),
                      const SizedBox(width: 10),
                      const Text(
                        'Take a strip',
                        style: TextStyle(fontSize: 19, letterSpacing: 1.6),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < 5; i++)
                            Container(
                              width: 1.5,
                              height: 3,
                              margin:
                                  const EdgeInsets.symmetric(vertical: 1.5),
                              color: KlippyColors.ink.withValues(alpha: 0.4),
                            ),
                        ],
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'ADMIT 2',
                        style: TextStyle(fontSize: 9, letterSpacing: 1.2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                PaperButton(
                  key: const Key('open-album'),
                  onPressed: () => Navigator.of(context).push(
                    PageTurnRoute<void>(builder: (_) => const GalleryScreen()),
                  ),
                  filled: false,
                  minHeight: 48,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.photo_library_outlined, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Our album',
                        style: TextStyle(fontSize: 16, letterSpacing: 1.2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'EST. 2026 · MADE FOR TWO',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: KlippyType.courier,
                    fontSize: 11,
                    letterSpacing: 2.4,
                    color: KlippyColors.ink.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        SizedBox(
          width: 66,
          height: 66,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: -0.07,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: KlippyColors.paper,
                    boxShadow: [
                      BoxShadow(
                        color: KlippyColors.ink.withValues(alpha: 0.18),
                        offset: const Offset(2, 3),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/brand/klippy-app-icon.png',
                    width: 52,
                    height: 52,
                  ),
                ),
              ),
              Positioned(
                top: -7,
                child: TapeStrip(width: 34, height: 13, angle: 0.1),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Klippy',
                style: TextStyle(
                  fontFamily: KlippyType.courier,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                  height: 1,
                  color: KlippyColors.ink,
                ),
              ),
              Text(
                'our little photobooth',
                style: TextStyle(
                  fontFamily: KlippyType.hand,
                  fontSize: 22,
                  height: 1.2,
                  color: KlippyColors.ink.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
        if (!kIsWeb) const CheckUpdatesButton(),
      ],
    );
  }
}

/// A taped-in note with a winking frame doodle: the album's first page.
class _AlbumNote extends StatelessWidget {
  const _AlbumNote();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Transform.rotate(
        angle: -0.02,
        child: PaperCard(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 190,
                height: 110,
                child: CustomPaint(painter: _WinkPainter()),
              ),
              const SizedBox(height: 10),
              Text(
                'strips of our dates',
                style: TextStyle(
                  fontFamily: KlippyType.hand,
                  fontSize: 30,
                  height: 1,
                  color: KlippyColors.ink,
                ),
              ),
              Text(
                'kept on one page',
                style: TextStyle(
                  fontFamily: KlippyType.hand,
                  fontSize: 22,
                  height: 1.2,
                  color: KlippyColors.ink.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The Klippy frame, winking: one open eye, one closed, a smile.
class _WinkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = KlippyColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final frame = RRect.fromRectAndRadius(
      Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3),
      const Radius.circular(10),
    );
    canvas.drawRRect(frame, stroke);
    final cy = size.height * 0.46;
    canvas.drawCircle(Offset(size.width * 0.36, cy), 5,
        Paint()..color = KlippyColors.ink);
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(size.width * 0.64, cy), width: 18, height: 12),
      3.5,
      2.2,
      false,
      stroke,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.58),
        width: size.width * 0.34,
        height: size.height * 0.28,
      ),
      0.3,
      2.5,
      false,
      stroke..color = KlippyColors.vermilion,
    );
  }

  @override
  bool shouldRepaint(_WinkPainter oldDelegate) => false;
}
