import 'package:material_ui/material_ui.dart';

import '../../core/theme/klippy_theme.dart';
import '../../core/ui/paper.dart';
import '../../core/updates/update_check.dart';

/// App-bar action that checks the latest GitHub release and can install it.
class CheckUpdatesButton extends StatefulWidget {
  const CheckUpdatesButton({
    super.key,
    this.latestRelease = fetchLatestRelease,
    this.install = downloadAndInstall,
    this.currentVersion = appVersion,
  });

  final Future<ReleaseInfo?> Function() latestRelease;
  final Future<void> Function(ReleaseInfo release) install;
  final String currentVersion;

  @override
  State<CheckUpdatesButton> createState() => _CheckUpdatesButtonState();
}

class _CheckUpdatesButtonState extends State<CheckUpdatesButton> {
  bool _busy = false;

  Future<void> _showMessage(String message) {
    return showDialog<void>(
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

  Future<void> _check() async {
    setState(() => _busy = true);
    ReleaseInfo? release;
    String? message;
    try {
      release = await widget.latestRelease();
      if (release == null) {
        message = "Couldn't check for updates. Try again later.";
      }
    } catch (_) {
      message = "Couldn't check for updates. Check your connection and try again.";
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (message != null) return _showMessage(message);
    if (!isNewer(release!.tag, widget.currentVersion)) {
      return _showMessage("You're up to date (v${widget.currentVersion}).");
    }

    final update = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Update available'),
        content: Text('Klippy ${release!.tag} is available '
            '(you have v${widget.currentVersion}).'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Later'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (update != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await widget.install(release);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      await _showMessage("Couldn't install the update. Try again.");
      return;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return PaperIconButton(
      key: const Key('check-updates'),
      tooltip: 'Check for updates',
      onPressed: _busy ? null : _check,
      child: _busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: KlippyColors.ink,
              ),
            )
          : const Icon(Icons.system_update_alt),
    );
  }
}
