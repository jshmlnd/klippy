import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/klippy_theme.dart';
import '../../core/ui/page_turn_route.dart';
import '../../core/ui/paper.dart';
import 'saved_strip.dart';
import 'strip_detail_screen.dart';
import 'strip_store.dart';

/// The album of strips kept on this phone.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key, this.store});

  /// Injected by tests; the app uses the documents folder.
  final StripStore? store;

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  late final StripStore _store = widget.store ?? StripStore();
  List<SavedStrip>? _strips;
  final Map<String, Future<Uint8List>> _images = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final strips = await _store.load();
    if (!mounted) return;
    setState(() => _strips = strips);
  }

  Future<Uint8List> _imageOf(SavedStrip strip) =>
      _images.putIfAbsent(strip.id, () => _store.read(strip));

  Future<void> _open(SavedStrip strip) async {
    await Navigator.of(context).push(
      PageTurnRoute<void>(
        builder: (_) => StripDetailScreen(
          store: _store,
          strip: strip,
          image: _imageOf(strip),
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final strips = _strips;
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 20, 4),
                child: Row(
                  children: [
                    PaperIconButton(
                      key: const Key('gallery-back'),
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Icon(Icons.arrow_back),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Our album',
                      style: TextStyle(
                        fontFamily: KlippyType.courier,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: KlippyColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _body(strips)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(List<SavedStrip>? strips) {
    if (strips == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (strips.isEmpty) {
      return Center(
        child: Text(
          'No strips yet.\nTake one and save it.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: KlippyType.hand,
            fontSize: 28,
            height: 1.2,
            color: KlippyColors.ink.withValues(alpha: 0.7),
          ),
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.72,
      ),
      itemCount: strips.length,
      itemBuilder: (context, index) {
        final strip = strips[index];
        return GestureDetector(
          key: Key('strip-${strip.id}'),
          onTap: () => _open(strip),
          child: PaperCard(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
            angle: index.isEven ? -0.012 : 0.012,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: FutureBuilder<Uint8List>(
                    future: _imageOf(strip),
                    builder: (context, snapshot) => snapshot.hasData
                        ? Image.memory(
                            snapshot.data!,
                            fit: BoxFit.contain,
                            cacheWidth: 300,
                            errorBuilder: (_, _, _) => const SizedBox.expand(),
                          )
                        : const SizedBox.expand(),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _day(strip.date),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: KlippyType.courier,
                    fontSize: 11,
                    letterSpacing: 1,
                    color: KlippyColors.ink,
                  ),
                ),
                if (strip.place.isNotEmpty)
                  Text(
                    strip.place,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: KlippyType.hand,
                      fontSize: 16,
                      height: 1,
                      color: KlippyColors.ink.withValues(alpha: 0.7),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _day(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
}
