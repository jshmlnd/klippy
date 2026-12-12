import 'package:material_ui/material_ui.dart';

/// The Klippy paper palette: ink on cream with a vermilion stamp.
abstract final class KlippyColors {
  static const cream = Color(0xFFFFF6EE);
  static const paper = Color(0xFFFFFDF8);
  static const ink = Color(0xFF241C18);
  static const vermilion = Color(0xFFE4572E);
  static const kraft = Color(0xFFC9A97E);
  static const pink = Color(0xFFF6C9D4);
}

/// The two voices: typewriter for labels, handwriting for the moment.
abstract final class KlippyType {
  static const courier = 'CourierPrime';
  static const hand = 'Caveat';
}

ThemeData klippyTheme() {
  const scheme = ColorScheme.light(
    primary: KlippyColors.vermilion,
    onPrimary: KlippyColors.cream,
    secondary: KlippyColors.kraft,
    onSecondary: KlippyColors.ink,
    tertiary: KlippyColors.pink,
    onTertiary: KlippyColors.ink,
    surface: KlippyColors.cream,
    onSurface: KlippyColors.ink,
    error: Color(0xFF9E2B20),
    onError: KlippyColors.cream,
    outline: Color(0x66241C18),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: KlippyType.courier,
    scaffoldBackgroundColor: KlippyColors.cream,
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 15, height: 1.35),
    ),
  );
}
