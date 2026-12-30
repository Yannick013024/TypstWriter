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

/// A part of a menu, with a heading above it.
class MenuSection {
  const MenuSection({this.heading, required this.items});

  final String? heading;
  final List<MenuItem> items;
}

/// One line of a menu.
class MenuItem {
  const MenuItem(this.name, this.onChosen, {this.checked = false});

  final String name;
  final VoidCallback onChosen;

  /// Whether this is the choice of this moment.
  final bool checked;
}

/// The button with a gear in the toolbar. It opens a menu below itself.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key, required this.name, required this.menu});

  /// In the tooltip, and for screen readers.
  final String name;
  final List<MenuSection> menu;

  @override
  Widget build(BuildContext context) => M3EIconButton(
    icon: const Icon(M3EIcons.settings),
    variant: M3EIconButtonVariant.standard,
    tooltip: name,
    onPressed: () => _open(context),
  );

  /// The choice only has effect once the menu is closing. The keyboard is then
  /// back in the editor, and can go on to a dialog.
  Future<void> _open(BuildContext context) async {
    final button = context.findRenderObject()! as RenderBox;
    MenuItem? chosen;
    await showM3EMenu<Object>(
      context: context,
      anchor: button.localToGlobal(Offset.zero) & button.size,
      children: [
        for (final section in menu)
          M3EMenuGroup(
            label: section.heading,
            children: [
              for (final item in section.items)
                M3EMenuSelectable(
                  label: item.name,
                  value: item,
                  selected: item.checked,
                  onPressed: () => chosen = item,
                ),
            ],
          ),
      ],
    );
    chosen?.onChosen();
  }
}

/// Shows a message in the middle of the window until the user closes it.
Future<void> showMessage(
  BuildContext context, {
  required String title,
  required String text,
  required String close,
}) => showGeneralDialog<void>(
  // Not M3EDialog.show: for a screen reader, that always calls the area next to
  // the dialog "Dismiss".
  context: context,
  barrierDismissible: true,
  barrierLabel: close,
  pageBuilder: (context, _, _) => Center(
    child: M3EDialog(
      title: title,
      content: Text(text),
      actions: [
        M3EButton(
          style: M3EButtonStyle.text,
          onPressed: () => Navigator.pop(context),
          child: Text(close),
        ),
      ],
    ),
  ),
);
