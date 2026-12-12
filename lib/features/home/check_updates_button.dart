import 'package:material_ui/material_ui.dart';

import '../../core/updates/update_check.dart';

/// App-bar action that checks the latest GitHub release and reports it.
class CheckUpdatesButton extends StatefulWidget {
  const CheckUpdatesButton({
    super.key,
    this.latestTag = fetchLatestTag,
    this.currentVersion = appVersion,
  });

  final Future<String?> Function() latestTag;
  final String currentVersion;

  @override
  State<CheckUpdatesButton> createState() => _CheckUpdatesButtonState();
}

class _CheckUpdatesButtonState extends State<CheckUpdatesButton> {
  bool _checking = false;

  Future<void> _check() async {
    setState(() => _checking = true);
    String message;
    try {
      final tag = await widget.latestTag();
      if (tag == null) {
        message = "Couldn't check for updates. Try again later.";
      } else if (isNewer(tag, widget.currentVersion)) {
        message = 'Klippy $tag is available (you have v${widget.currentVersion}).\n'
            'Get it at github.com/$releasesRepo/releases';
      } else {
        message = "You're up to date (v${widget.currentVersion}).";
      }
    } catch (_) {
      message = "Couldn't check for updates. Check your connection and try again.";
    }
    if (!mounted) return;
    setState(() => _checking = false);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Updates'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('check-updates'),
      tooltip: 'Check for updates',
      onPressed: _checking ? null : _check,
      icon: _checking
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.system_update_alt),
    );
  }
}
