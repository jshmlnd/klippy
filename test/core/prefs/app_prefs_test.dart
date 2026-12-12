import 'package:flutter_test/flutter_test.dart';
import 'package:photobooth_app/core/prefs/app_prefs.dart';
import 'package:photobooth_app/core/strip/strip_frame.dart';
import 'package:photobooth_app/core/strip/strip_preset.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('defaults to a 10 second delay and the white frame', () async {
    SharedPreferences.setMockInitialValues({});

    final prefs = AppPrefs();

    expect(await prefs.getDelaySeconds(), 10);
    expect(await prefs.getFrame(), StripFrame.white);
  });

  test('remembers the delay and the frame', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = AppPrefs();

    await prefs.setDelaySeconds(15);
    await prefs.setFrame(StripFrame.kraft);

    expect(await prefs.getDelaySeconds(), 15);
    expect(await prefs.getFrame(), StripFrame.kraft);
  });

  test('falls back to 10 seconds for an unknown stored delay', () async {
    SharedPreferences.setMockInitialValues({'delay_seconds': 7});

    expect(await AppPrefs().getDelaySeconds(), 10);
  });

  test('defaults to the 2x6 4-photo layout and remembers a change', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = AppPrefs();

    expect(await prefs.getPreset(), StripPreset.twoBySixFour);
    await prefs.setPreset(StripPreset.fourBySixPortrait);
    expect(await prefs.getPreset(), StripPreset.fourBySixPortrait);
  });

  test('falls back to the default layout for an unknown stored value',
      () async {
    SharedPreferences.setMockInitialValues({'strip_preset': 'nope'});

    expect(await AppPrefs().getPreset(), StripPreset.twoBySixFour);
  });
}
