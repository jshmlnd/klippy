import 'package:shared_preferences/shared_preferences.dart';

import '../../features/capture/capture_controller.dart';
import '../strip/strip_frame.dart';

/// Small persisted settings the capture flow reads and writes.
class AppPrefs {
  static const _delayKey = 'delay_seconds';
  static const _frameKey = 'frame';

  Future<int> getDelaySeconds() async {
    final stored = (await SharedPreferences.getInstance()).getInt(_delayKey);
    if (stored == null || !CaptureController.delayChoices.contains(stored)) {
      return 10;
    }
    return stored;
  }

  Future<void> setDelaySeconds(int seconds) async {
    await (await SharedPreferences.getInstance()).setInt(_delayKey, seconds);
  }

  Future<StripFrame> getFrame() async {
    final name = (await SharedPreferences.getInstance()).getString(_frameKey);
    for (final frame in StripFrame.values) {
      if (frame.name == name) return frame;
    }
    return StripFrame.white;
  }

  Future<void> setFrame(StripFrame frame) async {
    await (await SharedPreferences.getInstance())
        .setString(_frameKey, frame.name);
  }
}
