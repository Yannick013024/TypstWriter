import 'package:flutter/widgets.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

/// The components of the window. The rest of the app only sees this file, never
/// the package behind it, so that the package can be replaced.

/// Gives the components in [child] their colours.
class Design extends StatelessWidget {
  const Design({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      M3ETheme(data: M3EThemeData.light(), child: child);
}

/// The bar at the top of the window.
class Toolbar extends StatelessWidget {
  const Toolbar({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => M3EToolbar.docked(
    dockEdge: M3EToolbarDockEdge.top,
    titleText: title,
    actions: const [],
  );
}
