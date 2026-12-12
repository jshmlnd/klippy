import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/gallery/gallery_saver.dart';
import '../../core/prefs/app_prefs.dart';
import '../../core/strip/caption.dart';
import '../../core/strip/strip_composer.dart';
import '../../core/strip/strip_frame.dart';

/// The framed strip, its caption and the way into the gallery.
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.draft,
    required this.composer,
    required this.saver,
    required this.prefs,
    this.now,
    this.retakeBuilder,
  });

  final StripDraft draft;
  final StripComposer composer;
  final GallerySaver saver;
  final AppPrefs prefs;
  final DateTime Function()? now;

  /// Builds the retake destination. Defaults to the camera screen with the
  /// same services.
  final Widget Function()? retakeBuilder;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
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
      await widget.saver
          .saveStrip(jpg, date: _date, place: _place.text);
      if (!mounted) return;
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
      MaterialPageRoute<void>(builder: (_) => retakeBuilder()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your strip')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(child: _stripPreview()),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final frame in StripFrame.values) _frameSwatch(frame),
                ],
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('date'),
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text(
                  '${_date.day.toString().padLeft(2, '0')}.'
                  '${_date.month.toString().padLeft(2, '0')}.${_date.year}',
                ),
              ),
              TextField(
                key: const Key('place'),
                controller: _place,
                maxLength: maxPlaceLength,
                onChanged: _onPlaceChanged,
                decoration: const InputDecoration(
                  labelText: 'Place',
                  counterText: '',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('retake'),
                      onPressed: _retake,
                      child: const Text('Retake'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('save'),
                      onPressed: _saving ? null : _save,
                      child: Text(_saving ? 'Saving…' : 'Save to photos'),
                    ),
                  ),
                ],
              ),
              if (_saved)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Saved to your photos'),
                ),
              if (_saveError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text("Couldn't save: $_saveError"),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stripPreview() {
    final image = _preview;
    if (image == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Center(
      child: RawImage(image: image, fit: BoxFit.contain),
    );
  }

  Widget _frameSwatch(StripFrame frame) {
    final selected = frame == _frame;
    return GestureDetector(
      key: Key('frame-${frame.name}'),
      onTap: () => _selectFrame(frame),
      child: Container(
        width: 40,
        height: 40,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: frame.background,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? Colors.black : Colors.black26,
            width: selected ? 3 : 1,
          ),
        ),
      ),
    );
  }
}
