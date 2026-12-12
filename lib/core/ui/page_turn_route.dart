import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A route that turns in like a page of the album: the new page swings open
/// from the spine on the left, its shadow lifting as it lands.
class PageTurnRoute<T> extends PageRouteBuilder<T> {
  PageTurnRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 520),
          reverseTransitionDuration: const Duration(milliseconds: 380),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: _turn,
        );

  static Widget _turn(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final turn = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return AnimatedBuilder(
      animation: turn,
      child: child,
      builder: (context, child) {
        final t = turn.value;
        final angle = (1 - t) * math.pi / 2;
        return Transform(
          alignment: Alignment.centerLeft,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0014)
            ..rotateY(angle),
          child: Stack(
            fit: StackFit.expand,
            children: [
              child!,
              IgnorePointer(
                child: Opacity(
                  opacity: (1 - t) * 0.45,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [Color(0x88000000), Color(0x00000000)],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
