
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/klippy_theme.dart';
import '../../core/ui/paper.dart';
import 'saved_strip.dart';
import 'strip_store.dart';

/// One strip from the album, full size, with a way to delete it.
class StripDetailScreen extends StatelessWidget {
  const StripDetailScreen({
    super.key,
    required this.store,
    required this.strip,
    required this.image,
  });

  final StripStore store;
  final SavedStrip strip;
  final Future<Uint8List> image;

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this strip?'),
        content: const Text(kIsWeb
            ? 'It is removed from the album in this browser.'
            : 'It is removed from the album on this phone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            key: const Key('confirm-delete'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await store.remove(strip.id);
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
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
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Icon(Icons.arrow_back),
                    ),
                    const Spacer(),
                    StampLabel(
                      text:
                          '${strip.date.day.toString().padLeft(2, '0')}.${strip.date.month.toString().padLeft(2, '0')}.${strip.date.year}',
                      angle: -0.05,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      InteractiveViewer(
                        maxScale: 5,
                        child: Center(
                          child: FutureBuilder<Uint8List>(
                            future: image,
                            builder: (context, snapshot) => snapshot.hasData
                                ? Image.memory(
                                    snapshot.data!,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) =>
                                        const SizedBox.expand(),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ),
                      ),
                      const IgnorePointer(child: PhotoCorners(size: 22)),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        strip.place.isEmpty ? 'a night to keep' : strip.place,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: KlippyType.hand,
                          fontSize: 26,
                          height: 1,
                          color: KlippyColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    PaperButton(
                      key: const Key('delete-strip'),
                      onPressed: () => _delete(context),
                      color: KlippyColors.ink,
                      foreground: KlippyColors.cream,
                      minHeight: 44,
                      child: const Text('Delete',
                          style: TextStyle(letterSpacing: 1.2)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
