import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/klippy_theme.dart';

/// A page of paper: flat ground with a faint, deterministic grain.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key, required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ground = color ?? KlippyColors.cream;
    return ColoredBox(
      color: ground,
      child: CustomPaint(
        painter: PaperGrainPainter(
          color: ground == KlippyColors.ink
              ? KlippyColors.cream
              : KlippyColors.ink,
        ),
        child: child,
      ),
    );
  }
}

/// Speckle, not noise: the same dots every repaint, so nothing shimmers.
class PaperGrainPainter extends CustomPainter {
  const PaperGrainPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.05);
    for (var i = 0; i < 240; i++) {
      final x = (i * 97.31) % size.width;
      final y = (i * 53.77) % size.height;
      canvas.drawCircle(Offset(x, y), (i % 3) + 0.5, paint);
    }
  }

  @override
  bool shouldRepaint(PaperGrainPainter oldDelegate) => oldDelegate.color != color;
}

/// A piece of pasted paper with a soft lifted shadow.
class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = KlippyColors.paper,
    this.angle = 0,
    this.borderRadius = 3,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final double angle;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: [
            BoxShadow(
              color: KlippyColors.ink.withValues(alpha: 0.16),
              offset: const Offset(2, 4),
              blurRadius: 9,
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

/// A translucent strip of tape holding something to the page.
class TapeStrip extends StatelessWidget {
  const TapeStrip({
    super.key,
    this.width = 52,
    this.height = 18,
    this.angle = -0.06,
    this.color = KlippyColors.kraft,
  });

  final double width;
  final double height;
  final double angle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: width,
        height: height,
        color: color.withValues(alpha: 0.55),
      ),
    );
  }
}

/// Four paper corners that hold a photo to the page. Fills its parent.
class PhotoCorners extends StatelessWidget {
  const PhotoCorners({
    super.key,
    this.color = KlippyColors.kraft,
    this.size = 18,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PhotoCornersPainter(color: color, size: size),
    );
  }
}

class _PhotoCornersPainter extends CustomPainter {
  const _PhotoCornersPainter({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final w = canvasSize.width;
    final h = canvasSize.height;
    final s = math.min(size, math.min(w, h) / 3);
    final fill = Paint()..color = color;
    final fold = Paint()
      ..color = KlippyColors.ink.withValues(alpha: 0.25)
      ..strokeWidth = 1;

    void corner(Offset origin, double sx, double sy) {
      final path = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(origin.dx + sx * s, origin.dy)
        ..lineTo(origin.dx, origin.dy + sy * s)
        ..close();
      canvas.drawPath(path, fill);
      canvas.drawLine(
        Offset(origin.dx + sx * s * 0.45, origin.dy),
        Offset(origin.dx, origin.dy + sy * s * 0.45),
        fold,
      );
    }

    corner(Offset.zero, 1, 1);
    corner(Offset(w, 0), -1, 1);
    corner(Offset(0, h), 1, -1);
    corner(Offset(w, h), -1, -1);
  }

  @override
  bool shouldRepaint(_PhotoCornersPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.size != size;
}

/// Uppercase typewriter type inside a stamped rule.
class StampLabel extends StatelessWidget {
  const StampLabel({
    super.key,
    required this.text,
    this.color = KlippyColors.ink,
    this.fontSize = 12,
    this.angle = 0,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  });

  final String text;
  final Color color;
  final double fontSize;
  final double angle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 1.6),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontFamily: KlippyType.courier,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.6,
            color: color,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}

/// A paper button: presses in with a spring, no stock Material chrome.
class PaperButton extends StatefulWidget {
  const PaperButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.filled = true,
    this.color = KlippyColors.vermilion,
    this.foreground = KlippyColors.ink,
    this.minHeight = 52,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final bool filled;
  final Color color;
  final Color foreground;
  final double minHeight;

  @override
  State<PaperButton> createState() => _PaperButtonState();
}

class _PaperButtonState extends State<PaperButton> {
  bool _down = false;

  void _setDown(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final foreground = enabled
        ? widget.foreground
        : KlippyColors.ink.withValues(alpha: 0.45);
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _setDown(true) : null,
        onTapCancel: enabled ? () => _setDown(false) : null,
        onTapUp: enabled
            ? (_) {
                _setDown(false);
                widget.onPressed!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? 0.96 : 1,
          duration: const Duration(milliseconds: 110),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            constraints: BoxConstraints(minHeight: widget.minHeight),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: !enabled
                  ? KlippyColors.ink.withValues(alpha: 0.08)
                  : widget.filled
                      ? widget.color
                      : KlippyColors.paper,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: enabled
                    ? KlippyColors.ink.withValues(alpha: 0.85)
                    : KlippyColors.ink.withValues(alpha: 0.25),
                width: 1.5,
              ),
              boxShadow: _down || !enabled
                  ? const []
                  : [
                      BoxShadow(
                        color: KlippyColors.ink.withValues(alpha: 0.18),
                        offset: const Offset(1, 3),
                        blurRadius: 6,
                      ),
                    ],
            ),
            child: Center(
              widthFactor: 1,
              child: DefaultTextStyle(
                style: TextStyle(
                  fontFamily: KlippyType.courier,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: foreground,
                ),
                textAlign: TextAlign.center,
                child: IconTheme(
                  data: IconThemeData(color: foreground, size: 20),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round paper chip for a lone icon action.
class PaperIconButton extends StatelessWidget {
  const PaperIconButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.tooltip,
    this.size = 44,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final button = GestureDetector(
      onTap: onPressed,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: KlippyColors.paper,
          border: Border.all(color: KlippyColors.ink.withValues(alpha: 0.7)),
          boxShadow: [
            BoxShadow(
              color: KlippyColors.ink.withValues(alpha: 0.2),
              offset: const Offset(1, 2),
              blurRadius: 4,
            ),
          ],
        ),
        child: IconTheme(
          data: const IconThemeData(color: KlippyColors.ink, size: 22),
          child: Center(child: child),
        ),
      ),
    );
    final tip = tooltip;
    return tip == null ? button : Tooltip(message: tip, child: button);
  }
}

/// A dashed rule, for the capture guide on the dark booth screen.
class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter({
    required this.color,
    this.dash = 10,
    this.gap = 8,
    this.strokeWidth = 2,
  });

  final Color color;
  final double dash;
  final double gap;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(10),
        ),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + gap;
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.dash != dash ||
      oldDelegate.gap != gap ||
      oldDelegate.strokeWidth != strokeWidth;
}
