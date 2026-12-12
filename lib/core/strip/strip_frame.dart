import 'dart:ui';

enum StripFrame { white, black, kraft, pink }

extension StripFrameColors on StripFrame {
  Color get background => switch (this) {
        StripFrame.white => const Color(0xFFFFFFFF),
        StripFrame.black => const Color(0xFF111111),
        StripFrame.kraft => const Color(0xFFC9A97E),
        StripFrame.pink => const Color(0xFFF6C9D4),
      };

  Color get caption => switch (this) {
        StripFrame.white => const Color(0xFF6E6E73),
        StripFrame.black => const Color(0xFFF5F5F7),
        StripFrame.kraft => const Color(0xFF4A3420),
        StripFrame.pink => const Color(0xFF7A2E45),
      };
}
