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

/// The bar at the top of the window, with [buttons] at the right.
class Toolbar extends StatelessWidget {
  const Toolbar({super.key, required this.title, required this.buttons});

  final String title;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => M3EToolbar.docked(
    dockEdge: M3EToolbarDockEdge.top,
    titleText: title,
    // With more buttons than this, the package adds an overflow menu that has a
    // fixed English name.
    maxInlineActions: buttons.length,
    actions: [for (final button in buttons) M3EToolbarWidget(child: button)],
  );
}

/// One line of a menu.
class MenuItem {
  const MenuItem(this.name, this.onChosen);

  final String name;
  final VoidCallback onChosen;
}

/// The button with a gear in the toolbar. It opens a menu below itself.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key, required this.name, required this.items});

  /// In the tooltip, and for screen readers.
  final String name;
  final List<MenuItem> items;

  @override
  Widget build(BuildContext context) => M3EIconButton(
    icon: const Icon(M3EIcons.settings),
    variant: M3EIconButtonVariant.standard,
    tooltip: name,
    onPressed: () => _open(context),
  );

  Future<void> _open(BuildContext context) async {
    final button = context.findRenderObject()! as RenderBox;
    final chosen = await showM3EMenu<MenuItem>(
      context: context,
      anchor: button.localToGlobal(Offset.zero) & button.size,
      children: [
        for (final item in items) M3EMenuEntry(label: item.name, value: item),
      ],
    );
    chosen?.onChosen();
  }
}
