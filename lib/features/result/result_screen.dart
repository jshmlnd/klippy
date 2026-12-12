import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gallery/gallery_saver.dart';
import '../../core/prefs/app_prefs.dart';
import '../../core/strip/caption.dart';
import '../../core/strip/strip_composer.dart';
import '../../core/strip/strip_frame.dart';
import '../../core/theme/klippy_theme.dart';
import '../../core/ui/page_turn_route.dart';
import '../../core/ui/paper.dart';
import '../gallery/strip_store.dart';

/// The framed strip, its caption and the way into the gallery.
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.draft,
    required this.composer,
    required this.saver,
    required this.prefs,
    this.store,
    this.now,
    this.retakeBuilder,
  });

  final StripDraft draft;
  final StripComposer composer;
  final GallerySaver saver;
  final AppPrefs prefs;

  /// The app's own album. Injected by tests; the app uses the documents folder.
  final StripStore? store;
  final DateTime Function()? now;

  /// Builds the retake destination. Defaults to the camera screen with the
  /// same services.
  final Widget Function()? retakeBuilder;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

/// A print coming up: washed, low-contrast at [t] = 1; the real strip at 0.
List<double> _developMatrix(double t) {
  const identity = <double>[
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 1, 0, //
  ];
  const washed = <double>[
    0.32, 0.30, 0.22, 0, 170, //
    0.24, 0.38, 0.22, 0, 165, //
    0.20, 0.26, 0.38, 0, 160, //
    0, 0, 0, 1, 0, //
  ];
  return [
    for (var i = 0; i < 20; i++) identity[i] + (washed[i] - identity[i]) * t,
  ];
}

class _ResultScreenState extends State<ResultScreen> {
  late DateTime _date = _now();
  final TextEditingController _place = TextEditingController();
  StripFrame _frame = StripFrame.white;
  ui.Image? _preview;
  Timer? _debounce;
  bool _saving = false;
  bool _saved = false;
  String? _saveError;

  DateTime _now() => (widget.now ?? DateTime.now)();

  String get _caption => stripCaption(date: _date, place: _place.text);

  @override
  void initState() {
    super.initState();
    widget.prefs.getFrame().then((frame) {
      if (!mounted) return;
      _frame = frame;
      unawaited(_render());
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _place.dispose();
    _preview?.dispose();
    super.dispose();
  }

  Future<void> _render() async {
    final image = await widget.composer.renderFramedImage(
      masterJpg: widget.draft.masterJpg,
      frame: _frame,
      caption: _caption,
      preset: widget.draft.preset,
    );
    if (!mounted) {
      image.dispose();
      return;
    }
    final old = _preview;
    setState(() => _preview = image);
    old?.dispose();
  }

  void _selectFrame(StripFrame frame) {
    setState(() => _frame = frame);
    unawaited(widget.prefs.setFrame(frame));
    unawaited(_render());
  }

  void _onPlaceChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _render);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: _now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
    unawaited(_render());
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _saved = false;
      _saveError = null;
    });
    try {
      final jpg = await widget.composer.renderFramedJpg(
        masterJpg: widget.draft.masterJpg,
        frame: _frame,
        caption: _caption,
        preset: widget.draft.preset,
      );
      await widget.saver.saveStrip(jpg, date: _date, place: _place.text);
      await (widget.store ?? StripStore())
          .add(jpg, date: _date, place: _place.text);
      if (!mounted) return;
      unawaited(HapticFeedback.mediumImpact());
      setState(() => _saved = true);
    } on GallerySaveException catch (error) {
      if (!mounted) return;
      setState(() => _saveError = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _retake() {
    final retakeBuilder = widget.retakeBuilder;
    if (retakeBuilder == null) {
      // Popping lets the camera screen below resume and reopen its own
      // session instead of holding a second one.
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      PageTurnRoute<void>(builder: (_) => retakeBuilder()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(context),
                const SizedBox(height: 6),
                Expanded(child: _stripPreview()),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final frame in StripFrame.values) _frameSwatch(frame),
                  ],
                ),
                const SizedBox(height: 2),
                _dateButton(),
                _placeField(),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: PaperButton(
                        key: const Key('retake'),
                        filled: false,
                        onPressed: _retake,
                        child: const Text('Retake'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PaperButton(
                        key: const Key('save'),
                        onPressed: _saving ? null : _save,
                        child: Text(_saving
                            ? 'Saving…'
                            : (kIsWeb ? 'Download' : 'Save to photos')),
                      ),
                    ),
                  ],
                ),
                if (_saved) _savedStamp(),
                if (_saveError != null) _errorLine(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Row(
      children: [
        PaperIconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Icon(Icons.arrow_back),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your strip',
                style: TextStyle(
                  fontFamily: KlippyType.courier,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: KlippyColors.ink,
                ),
              ),
              Text(
                'still warm from the booth',
                style: TextStyle(
                  fontFamily: KlippyType.hand,
                  fontSize: 20,
                  height: 1.1,
                  color: KlippyColors.ink.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stripPreview() {
    final image = _preview;
    if (image == null) {
      return const Center(
        child: CircularProgressIndicator(color: KlippyColors.vermilion),
      );
    }
    return Center(
      child: Transform.rotate(
        angle: -0.015,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 1, end: 0),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOut,
                builder: (context, t, child) => Opacity(
                  opacity: 1 - t * 0.75,
                  child: ColorFiltered(
                    colorFilter: ColorFilter.matrix(_developMatrix(t)),
                    child: child,
                  ),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: RawImage(
                    key: ValueKey<int>(identityHashCode(image)),
                    image: image,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: IgnorePointer(child: PhotoCorners(size: 20)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _frameSwatch(StripFrame frame) {
    final selected = frame == _frame;
    return GestureDetector(
      key: Key('frame-${frame.name}'),
      onTap: () => _selectFrame(frame),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 44,
        height: 44,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: frame.background,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: selected
                ? KlippyColors.ink
                : KlippyColors.ink.withValues(alpha: 0.25),
            width: selected ? 2.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: KlippyColors.ink.withValues(alpha: 0.18),
                    offset: const Offset(1, 2),
                    blurRadius: 4,
                  ),
                ]
              : const [],
        ),
        child: selected
            ? Icon(
                Icons.check,
                size: 20,
                color: frame == StripFrame.black
                    ? KlippyColors.cream
                    : KlippyColors.ink,
              )
            : null,
      ),
    );
  }

  Widget _dateButton() {
    final date = _date;
    final label = '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.${date.year}';
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        key: const Key('date'),
        onTap: _pickDate,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            border: Border.all(
              color: KlippyColors.ink.withValues(alpha: 0.55),
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.calendar_today,
                size: 14,
                color: KlippyColors.ink.withValues(alpha: 0.75),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: KlippyType.courier,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                  color: KlippyColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeField() {
    return TextField(
      key: const Key('place'),
      controller: _place,
      maxLength: maxPlaceLength,
      onChanged: _onPlaceChanged,
      style: const TextStyle(
        fontFamily: KlippyType.hand,
        fontSize: 26,
        height: 1.1,
        color: KlippyColors.ink,
      ),
      decoration: InputDecoration(
        labelText: 'Place',
        counterText: '',
        isDense: true,
        labelStyle: TextStyle(
          fontFamily: KlippyType.courier,
          fontSize: 12,
          letterSpacing: 2,
          color: KlippyColors.ink.withValues(alpha: 0.7),
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(
            color: KlippyColors.ink.withValues(alpha: 0.35),
            width: 1.5,
          ),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: KlippyColors.vermilion, width: 2),
        ),
      ),
    );
  }

  Widget _savedStamp() {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 1.6, end: 1),
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Transform.rotate(
            angle: -0.05,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: KlippyColors.vermilion, width: 2),
                borderRadius: BorderRadius.circular(3),
              ),
              child: const Text(
                kIsWeb ? 'Downloaded' : 'Saved to your photos',
                style: TextStyle(
                  fontFamily: KlippyType.courier,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: KlippyColors.vermilion,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _errorLine() {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: KlippyColors.pink.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          "Couldn't save: $_saveError",
          style: const TextStyle(
            fontFamily: KlippyType.courier,
            fontSize: 13,
            color: KlippyColors.ink,
          ),
        ),
      ),
    );
  }
}
