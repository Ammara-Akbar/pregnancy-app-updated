import 'package:flutter/material.dart';

/// Jumps every vertical [Scrollable] under [context] back to the top.
/// Used when returning to a kept-alive bottom tab without remounting it.
void jumpVerticalScrollablesToTop(BuildContext? context) {
  if (context == null || !context.mounted) return;

  final positions = <ScrollPosition>[];

  void visit(Element element) {
    if (element is StatefulElement && element.state is ScrollableState) {
      final state = element.state as ScrollableState;
      final position = state.position;
      if (position.axis == Axis.vertical &&
          position.hasPixels &&
          position.pixels != 0.0) {
        positions.add(position);
      }
    }
    element.visitChildren(visit);
  }

  context.visitChildElements(visit);

  for (final position in positions) {
    if (position.hasPixels) position.jumpTo(0);
  }
}

/// After a full-screen route is popped, scroll the revealed route to top.
/// Skips sheets/dialogs ([PopupRoute]).
class ScrollToTopOnPopObserver extends NavigatorObserver {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is! PageRoute) return;

    final ctx = previousRoute is ModalRoute<dynamic>
        ? previousRoute.subtreeContext
        : null;
    if (ctx == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      jumpVerticalScrollablesToTop(ctx);
    });
  }
}
