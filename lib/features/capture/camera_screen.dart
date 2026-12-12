import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/camera/camera_service.dart';
import '../../core/gallery/plugin_gallery_saver.dart';
import '../../core/prefs/app_prefs.dart';
import '../../core/strip/strip_composer.dart';
import '../../core/strip/strip_preset.dart';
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
      if (_cameraError != null) setState(() => _cameraError = null);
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
        MaterialPageRoute<void>(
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
      backgroundColor: Colors.black,
      body: Stack(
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
    );
  }

  Widget _preview(bool isPortrait) {
    final aspect = isPortrait
        ? 1 / widget.camera.previewAspect
        : widget.camera.previewAspect;
    return Center(
      child: AspectRatio(
        aspectRatio: aspect,
        child: Transform.flip(
          flipX: widget.camera.isFront,
          child: widget.camera.buildPreview(),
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
                child: IgnorePointer(
                  child: Container(
                    key: const Key('capture-guide'),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white70, width: 2),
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
    var width = maxWidth;
    var height = width * 3 / 4;
    if (height > maxHeight) {
      height = maxHeight;
      width = height * 4 / 3;
    }
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: width,
      height: height,
    );
  }

  Widget _countdown(double shortestSide) {
    return IgnorePointer(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _controller.isInitialDelay
                  ? 'Get ready'
                  : 'Shot ${_controller.shotsTaken + 1} of ${_preset.photoCount}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 18,
                letterSpacing: 2,
              ),
            ),
            Text(
              '${_controller.secondsLeft}',
              style: TextStyle(
                color: Colors.white,
                fontSize: shortestSide * 0.4,
                fontWeight: FontWeight.w700,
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
        child: Row(
          children: [
            IconButton(
              key: const Key('back'),
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back),
              color: Colors.white,
            ),
            Expanded(child: _thumbnails()),
            IconButton(
              key: const Key('flip'),
              onPressed: _flip,
              icon: const Icon(Icons.cameraswitch),
              color: Colors.white,
            ),
          ],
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
          Container(
            width: 28,
            height: 36,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: Colors.white12,
              border: Border.all(color: Colors.white38),
              borderRadius: BorderRadius.circular(3),
              image: i < shots.length
                  ? DecorationImage(
                      image: MemoryImage(shots[i]),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
          ),
      ],
    );
  }

  Widget _bottomControls(bool counting) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (counting)
                OutlinedButton(
                  key: const Key('cancel'),
                  onPressed: _controller.cancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  child: const Text('Cancel'),
                )
              else if (_controller.phase == CapturePhase.failed)
                _failedControls()
              else ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final preset in StripPreset.values)
                        _presetButton(preset),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    for (final seconds in CaptureController.delayChoices)
                      _delayButton(seconds),
                  ],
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
          style: const TextStyle(color: Colors.white),
        ),
        TextButton(
          onPressed: _restart,
          child: const Text('Try again'),
        ),
      ],
    );
  }

  Widget _presetButton(StripPreset preset) {
    final selected = _preset == preset;
    return TextButton(
      key: Key('layout-${preset.name}'),
      onPressed: () => _selectPreset(preset),
      style: TextButton.styleFrom(
        foregroundColor: selected ? Colors.black : Colors.white,
        backgroundColor: selected ? Colors.white : Colors.white12,
        minimumSize: const Size(48, 36),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        textStyle: const TextStyle(fontSize: 12),
      ),
      child: Text(preset.label),
    );
  }

  Widget _delayButton(int seconds) {
    final selected = _controller.delaySeconds == seconds;
    return TextButton(
      key: Key('delay-$seconds'),
      onPressed: () => _selectDelay(seconds),
      style: TextButton.styleFrom(
        foregroundColor: selected ? Colors.black : Colors.white,
        backgroundColor: selected ? Colors.white : Colors.white12,
        minimumSize: const Size(48, 40),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      child: Text('${seconds}s'),
    );
  }

  Widget _shutter() {
    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        shape: const CircleBorder(),
        color: Colors.white,
        child: InkWell(
          key: const Key('shutter'),
          customBorder: const CircleBorder(),
          onTap: _controller.canStart ? _controller.start : null,
          child: const Center(
            child: Icon(Icons.camera_alt, color: Colors.black, size: 32),
          ),
        ),
      ),
    );
  }

  Widget _developingOverlay() {
    return const Positioned.fill(
      child: ColoredBox(
        color: Colors.black54,
        child: Center(
          child: Text(
            'Developing…',
            style: TextStyle(color: Colors.white, fontSize: 24),
          ),
        ),
      ),
    );
  }

  Widget _errorPanel() {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black87,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Camera access is off. Turn it on in Settings > Apps > '
                  'Klippy > Permissions, then try again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('retry-camera'),
                  onPressed: _init,
                  child: const Text('Try again'),
                ),
              ],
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
