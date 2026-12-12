import 'package:material_ui/material_ui.dart';

import '../../core/camera/plugin_camera_service.dart';
import '../../core/prefs/app_prefs.dart';
import '../../core/strip/canvas_strip_composer.dart';
import '../capture/camera_screen.dart';
import 'check_updates_button.dart';

/// The landing screen: one button starts a capture session.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Klippy'),
        actions: const [CheckUpdatesButton()],
      ),
      body: Center(
        child: FilledButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CameraScreen(
                camera: PluginCameraService(),
                composer: const CanvasStripComposer(),
                prefs: AppPrefs(),
              ),
            ),
          ),
          child: const Text('Take a strip'),
        ),
      ),
    );
  }
}
