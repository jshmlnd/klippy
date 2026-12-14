import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/camera/camera_service.dart';
import '../../core/gallery/plugin_gallery_saver.dart';
import '../../core/prefs/app_prefs.dart';
import '../../core/strip/strip_composer.dart';
import '../../core/strip/strip_layout.dart';
import '../../core/strip/strip_preset.dart';
import '../../core/theme/klippy_theme.dart';
import '../../core/ui/page_turn_route.dart';
import '../../core/ui/paper.dart';
import '../result/result_screen.dart';
import 'capture_controller.dart';

/// The viewfinder, the self timer and the four-shot session.
class CameraScreen extends StatefulWidget {
  const CameraScreen({
    super.key,
    required this.camera,
    required this.composer,
    required this.prefs,
    this.onStripReady,
  });

  final CameraService camera;
  final StripComposer composer;
  final AppPrefs prefs;

  /// Called with the composed strip. When null the screen opens the result
  /// screen instead.
  final ValueChanged<StripDraft>? onStripReady;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  late CaptureController _controller;
  Object? _cameraError;
  bool _developing = false;
  bool _handled = false;
  bool _flipping = false;
  bool _flash = false;
  Timer? _flashTimer;
  int _lastShots = 0;
  int _delaySeconds = 10;
  StripPreset _preset = StripPreset.twoBySixFour;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = _newController(10);
    widget.prefs.getDelaySeconds().then((seconds) {
      if (!mounted || !_controller.canStart) return;
      _delaySeconds = seconds;
      _controller.setDelay(seconds);
    });
    widget.prefs.getPreset().then((preset) {
      if (!mounted || preset == _preset || !_controller.canStart) return;
      setState(() => _preset = preset);
      _restart();
    });
    _init();
    _setWakelock(true);
  }

  CaptureController _newController(int delaySeconds) {
    return CaptureController(
      camera: widget.camera,
      delaySeconds: delaySeconds,
      shotCount: _preset.photoCount,
    )..addListener(_onControllerChanged);
  }

  void _setWakelock(bool enable) {
    final future = enable ? WakelockPlus.enable() : WakelockPlus.disable();
    unawaited(future.catchError((Object _) {}));
  }

  Future<void> _init() async {
    try {
      await widget.camera.initialize();
      if (!mounted) return;
      // Always redraw: the preview only exists once the camera is ready.
      setState(() => _cameraError = null);
    } catch (error) {
      if (!mounted) return;
      setState(() => _cameraError = error);
    }
  }

  void _onControllerChanged() {
    if (!mounted) return;
    if (_controller.shotsTaken > _lastShots) {
      _lastShots = _controller.shotsTaken;
      _flashShot();
    }
    if (_controller.phase == CapturePhase.done && !_handled) {
      _handled = true;
      _finish();
    }
    setState(() {});
  }

  void _flashShot() {
    unawaited(HapticFeedback.mediumImpact());
    _flashTimer?.cancel();
    _flash = true;
    _flashTimer = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      setState(() => _flash = false);
    });
  }

  Future<void> _finish() async {
    setState(() => _developing = true);
    final StripDraft draft;
    try {
      draft = await widget.composer.compose(
        shots: _controller.shots,
        mirror: widget.camera.isFront,
        preset: _preset,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _developing = false);
      _restart();
      return;
    }
    if (!mounted) return;
    setState(() => _developing = false);
    final onStripReady = widget.onStripReady;
    if (onStripReady != null) {
      onStripReady(draft);
    } else {
      // Release the camera while the result screen is on top; it reopens
      // when the user comes back.
      await widget.camera.dispose().catchError((Object _) {});
      if (!mounted) return;
      await Navigator.of(context).push(
        PageTurnRoute<void>(
          builder: (_) => ResultScreen(
            draft: draft,
            composer: widget.composer,
            saver: const PluginGallerySaver(),
            prefs: widget.prefs,
          ),
        ),
      );
    }
    if (!mounted) return;
    _restart();
    if (onStripReady == null) await _init();
  }

  /// The controller has no reset once a session ended, so a fresh one starts
  /// the next session.
  void _restart() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _controller = _newController(_delaySeconds);
    _lastShots = 0;
    _handled = false;
    setState(() {});
  }

  Future<void> _flip() async {
    if (_flipping) return;
    _flipping = true;
    try {
      await widget.camera.flip();
    } catch (error) {
      if (mounted) setState(() => _cameraError = error);
      return;
    } finally {
      _flipping = false;
    }
    if (!mounted) return;
    setState(() {});
  }

  void _selectDelay(int seconds) {
    _controller.setDelay(seconds);
    _delaySeconds = seconds;
    unawaited(widget.prefs.setDelaySeconds(seconds));
  }

  void _selectPreset(StripPreset preset) {
    if (!_controller.canStart || preset == _preset) return;
    setState(() => _preset = preset);
    unawaited(widget.prefs.setPreset(preset));
    _restart();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _stopCameraForBackground();
    } else if (state == AppLifecycleState.resumed) {
      _init();
    }
  }

  Future<void> _stopCameraForBackground() async {
    _controller.cancel();
    await widget.camera.dispose();
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _flashTimer?.cancel();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    unawaited(widget.camera.dispose().catchError((Object _) {}));
    _setWakelock(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isPortrait = size.height >= size.width;
    final counting = _controller.phase == CapturePhase.counting ||
        _controller.phase == CapturePhase.shooting;
    return Scaffold(
      backgroundColor: KlippyColors.ink,
      body: PaperBackground(
        color: KlippyColors.ink,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _preview(isPortrait),
            _guide(),
            if (_flash)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    key: const Key('flash'),
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ),
            if (counting) _countdown(size.shortestSide),
            _topBar(),
            _bottomControls(counting),
            if (_developing) _developingOverlay(),
            if (_cameraError != null) _errorPanel(),
          ],
        ),
      ),
    );
  }

  Widget _preview(bool isPortrait) {
    // A browser reports the video as it is shown; a phone reports the sensor.
    final aspect = isPortrait && !kIsWeb
        ? 1 / widget.camera.previewAspect
        : widget.camera.previewAspect;
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 56, 14, 56),
        child: Transform.rotate(
          angle: -0.012,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 26),
                decoration: BoxDecoration(
                  color: KlippyColors.paper,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.55),
                      offset: const Offset(3, 6),
                      blurRadius: 18,
                    ),
                  ],
                ),
                child: AspectRatio(
                  aspectRatio: aspect,
                  child: Transform.flip(
                    flipX: widget.camera.isFront,
                    child: widget.camera.buildPreview(),
                  ),
                ),
              ),
              const Positioned.fill(
                child: IgnorePointer(child: PhotoCorners(size: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _guide() {
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final rect = _guideRect(constraints.biggest);
          return Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: CustomPaint(painter: _GuidePainter(rect)),
              ),
              Positioned.fromRect(
                rect: rect,
                child: const IgnorePointer(
                  child: CustomPaint(
                    key: Key('capture-guide'),
                    painter: DashedBorderPainter(
                      color: Colors.white70,
                      dash: 12,
                      gap: 9,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Rect _guideRect(Size size) {
    const margin = 16.0;
    final maxWidth = (size.width - margin * 2).clamp(0.0, double.infinity);
    final maxHeight = (size.height - margin * 2).clamp(0.0, double.infinity);
    // The shape of one photo on the chosen strip, so what is inside the guide
    // is what gets printed.
    final aspect =
        StripLayout.forPreset(_preset).photoRects.first.size.aspectRatio;
    final width = math.min(maxWidth, maxHeight * aspect);
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: width,
      height: width / aspect,
    );
  }

  Widget _countdown(double shortestSide) {
    return IgnorePointer(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: KlippyColors.ink.withValues(alpha: 0.55),
                border: Border.all(color: Colors.white38),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Text(
                _controller.isInitialDelay
                    ? 'Get ready'
                    : 'Shot ${_controller.shotsTaken + 1} of ${_preset.photoCount}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: KlippyType.courier,
                  color: Colors.white70,
                  fontSize: 13,
                  letterSpacing: 2,
                ),
              ),
            ),
            TweenAnimationBuilder<double>(
              key: ValueKey<int>(_controller.secondsLeft),
              tween: Tween<double>(begin: 0.82, end: 1),
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Text(
                '${_controller.secondsLeft}',
                style: TextStyle(
                  fontFamily: KlippyType.hand,
                  fontWeight: FontWeight.w700,
                  color: KlippyColors.cream,
                  height: 1,
                  fontSize: math.max(shortestSide * 0.4, 100),
                  shadows: [
                    Shadow(
                      color: KlippyColors.ink.withValues(alpha: 0.7),
                      blurRadius: 18,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            children: [
              PaperIconButton(
                key: const Key('back'),
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Icon(Icons.arrow_back),
              ),
              Expanded(child: _thumbnails()),
              PaperIconButton(
                key: const Key('flip'),
                tooltip: 'Flip camera',
                onPressed: _flip,
                child: const Icon(Icons.cameraswitch),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumbnails() {
    final shots = _controller.shots;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < _preset.photoCount; i++)
          _Thumb(index: i, bytes: i < shots.length ? shots[i] : null),
      ],
    );
  }

  Widget _bottomControls(bool counting) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: KlippyColors.cream,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                offset: const Offset(0, -3),
                blurRadius: 16,
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (counting)
                PaperButton(
                  key: const Key('cancel'),
                  filled: false,
                  onPressed: _controller.cancel,
                  minHeight: 44,
                  child: const Text('Cancel'),
                )
              else if (_controller.phase == CapturePhase.failed)
                _failedControls()
              else ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Row(
                    children: [
                      for (final preset in StripPreset.values)
                        Expanded(child: _presetButton(preset)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Row(
                    spacing: 8,
                    children: [
                      for (final seconds in CaptureController.delayChoices)
                        Expanded(child: _delayButton(seconds)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _shutter(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _failedControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _controller.errorMessage ?? 'Could not take the photo.',
          style: const TextStyle(color: KlippyColors.ink),
        ),
        const SizedBox(height: 8),
        PaperButton(
          filled: false,
          onPressed: _restart,
          minHeight: 44,
          child: const Text('Try again'),
        ),
      ],
    );
  }

  /// The paper itself, drawn to shape with its photo slots, over a short name.
  Widget _presetButton(StripPreset preset) {
    final selected = _preset == preset;
    final name = switch (preset) {
      StripPreset.twoBySixThree => '3 shots',
      StripPreset.twoBySixFour => '4 shots',
      StripPreset.fourBySixPortrait => 'Portrait',
      StripPreset.fourBySixLandscape => 'Wide',
    };
    // Every paper is as long as the others on its longest side.
    const long = 44.0;
    final scale = long / math.max(preset.width, preset.height);
    return Semantics(
      button: true,
      selected: selected,
      label: preset.label,
      excludeSemantics: true,
      onTap: () => _selectPreset(preset),
      child: GestureDetector(
        key: Key('layout-${preset.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _selectPreset(preset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: long + 4,
              child: Center(
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOutCubic,
                  offset: Offset(0, selected ? -0.05 : 0),
                  child: CustomPaint(
                    size: Size(preset.width * scale, preset.height * scale),
                    painter: _PaperPainter(preset, selected),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                style: TextStyle(
                  fontFamily: KlippyType.courier,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  color: KlippyColors.ink.withValues(alpha: selected ? 1 : 0.75),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _delayButton(int seconds) {
    final selected = _controller.delaySeconds == seconds;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        key: Key('delay-$seconds'),
        onTap: () => _selectDelay(seconds),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? KlippyColors.vermilion : Colors.transparent,
            border: Border.all(
              color: selected ? KlippyColors.ink : KlippyColors.ink.withValues(alpha: 0.35),
              width: selected ? 1.5 : 1,
            ),
            borderRadius: BorderRadius.circular(3),
          ),
        child: Text(
          '${seconds}s',
          style: TextStyle(
            fontFamily: KlippyType.courier,
            fontSize: 14,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            color: selected ? KlippyColors.cream : KlippyColors.ink,
          ),
        ),
        ),
      ),
    );
  }

  Widget _shutter() {
    return Semantics(
      button: true,
      label: 'Take the photos',
      child: GestureDetector(
        key: const Key('shutter'),
        onTap: _controller.canStart
            ? () {
                unawaited(HapticFeedback.lightImpact());
                _controller.start();
              }
            : null,
        child: Container(
          width: 78,
          height: 78,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: KlippyColors.vermilion,
            border: Border.all(color: KlippyColors.ink, width: 2),
            boxShadow: [
              BoxShadow(
                color: KlippyColors.ink.withValues(alpha: 0.35),
                offset: const Offset(1, 3),
                blurRadius: 6,
              ),
            ],
          ),
          child: Center(
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: KlippyColors.cream.withValues(alpha: 0.5)),
              ),
              child: const Icon(
                Icons.photo_camera,
                color: KlippyColors.cream,
                size: 30,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _developingOverlay() {
    return Positioned.fill(
      child: ColoredBox(
        color: KlippyColors.ink.withValues(alpha: 0.82),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Developing…',
                style: TextStyle(
                  fontFamily: KlippyType.hand,
                  color: KlippyColors.cream,
                  fontSize: 36,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 140,
                child: LinearProgressIndicator(
                  minHeight: 4,
                  color: KlippyColors.vermilion,
                  backgroundColor: KlippyColors.cream.withValues(alpha: 0.2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorPanel() {
    return Positioned.fill(
      child: ColoredBox(
        color: KlippyColors.ink.withValues(alpha: 0.88),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: PaperCard(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    kIsWeb
                        ? 'Camera access is off. Allow the camera for this '
                            'site in your browser, then try again.'
                        : 'Camera access is off. Turn it on in Settings > '
                            'Apps > Klippy > Permissions, then try again.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: KlippyType.courier,
                      color: KlippyColors.ink,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  PaperButton(
                    key: const Key('retry-camera'),
                    onPressed: _init,
                    minHeight: 44,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A mini print: empty slot, then the shot drops onto the page.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.index, required this.bytes});

  final int index;
  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) {
    final image = bytes;
    return TweenAnimationBuilder<double>(
      key: ValueKey<bool>(image != null),
      tween: Tween<double>(begin: image == null ? 1 : 0.4, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) => Transform.scale(
        scale: scale,
        child: Transform.rotate(
          angle: index.isEven ? -0.05 : 0.05,
          child: child,
        ),
      ),
      child: Container(
        width: 34,
        height: 42,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.fromLTRB(3, 3, 3, 8),
        decoration: BoxDecoration(
          color: KlippyColors.paper,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              offset: const Offset(1, 2),
              blurRadius: 3,
            ),
          ],
        ),
        child: image != null
            ? Image.memory(image, fit: BoxFit.cover, gaplessPlayback: true)
            : Container(
                color: KlippyColors.ink.withValues(alpha: 0.06),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontFamily: KlippyType.hand,
                      fontSize: 15,
                      color: KlippyColors.ink.withValues(alpha: 0.55),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _GuidePainter extends CustomPainter {
  _GuidePainter(this.rect);

  final Rect rect;

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)));
    canvas.drawPath(
      Path.combine(PathOperation.difference, overlay, hole),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(_GuidePainter oldDelegate) => oldDelegate.rect != rect;
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter(this.preset, this.selected);

  final StripPreset preset;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final paper = RRect.fromRectAndRadius(
        Offset.zero & size, const Radius.circular(2));
    canvas.drawRRect(
      paper.shift(Offset(0, selected ? 3 : 1)),
      Paint()
        ..color = KlippyColors.ink.withValues(alpha: selected ? 0.3 : 0.16)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, selected ? 3 : 1.5),
    );
    canvas.drawRRect(paper, Paint()..color = KlippyColors.paper);
    // The same geometry the printed strip uses.
    final scale = size.width / preset.width;
    final slot = Paint()
      ..color = selected
          ? KlippyColors.vermilion
          : KlippyColors.ink.withValues(alpha: 0.3);
    for (final rect in StripLayout.forPreset(preset).photoRects) {
      canvas.drawRect(
          Rect.fromLTRB(rect.left * scale, rect.top * scale,
              rect.right * scale, rect.bottom * scale)
              // Keeps the gaps between shots visible at this size.
              .deflate(0.4),
          slot);
    }
    canvas.drawRRect(
      paper,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 1.5 : 1
        ..color = selected
            ? KlippyColors.ink
            : KlippyColors.ink.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(_PaperPainter oldDelegate) =>
      oldDelegate.preset != preset || oldDelegate.selected != selected;
}
