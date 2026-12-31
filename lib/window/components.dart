import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    show ColorScheme, DynamicSchemeVariant;

/// The components of the window. The rest of the app only sees this file, never
/// the package behind it, so that the package can be replaced.

/// The app's own main colour. All other colours are made from it.
const ownColour = Color(0xFF00687A);

/// Gives the components in [child] their colours and their [font]. Without a
/// font, they use the one of the computer.
class Design extends StatelessWidget {
  const Design({
    super.key,
    required this.dark,
    required this.mainColour,
    required this.font,
    required this.child,
  });

  final bool dark;
  final Color mainColour;
  final String? font;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isGrey = HSVColor.fromColor(mainColour).saturation < 0.1;
    final scheme = ColorScheme.fromSeed(
      seedColor: mainColour,
      brightness: dark ? Brightness.dark : Brightness.light,
      // tonalSpot is the usual one. It would make grey teal.
      dynamicSchemeVariant: isGrey
          ? DynamicSchemeVariant.neutral
          : DynamicSchemeVariant.tonalSpot,
    );
    final theme = M3EThemeData(
      colorScheme: M3EColorScheme.fromColorScheme(
        scheme.copyWith(
          // The chosen lines of a menu, which are otherwise pink next to blue.
          tertiaryContainer: scheme.secondaryContainer,
          onTertiaryContainer: scheme.onSecondaryContainer,
        ),
      ),
    );
    final texts = theme.typography;
    return M3ETheme(
      data: theme.copyWith(
        typography: M3ETypography(
          baseline: texts.baseline.apply(fontFamily: font),
          emphasized: texts.emphasized.apply(fontFamily: font),
        ),
      ),
      child: child,
    );
  }
}

/// The colours of what is not a component of the package.
class WindowColours {
  WindowColours.of(BuildContext context) : this._(M3ETheme.of(context));

  WindowColours._(M3EThemeData theme)
    : _colours = theme.colorScheme,
      dark = theme.brightness == Brightness.dark;

  final M3EColorScheme _colours;
  final bool dark;

  /// The editor, and the text on every background except [problem].
  Color get background => _colours.surface;
  Color get text => _colours.onSurface;
  Color get cursor => _colours.primary;
  Color get selection => _colours.primaryContainer;
  Color get underline => _colours.error;

  /// Around the page.
  Color get desk => _colours.surfaceContainerHighest;

  /// The package has no yellow.
  Color get notice => Color(dark ? 0xFF4D4000 : 0xFFFFF3C4);

  Color get problem => _colours.errorContainer;
  Color get problemText => _colours.onErrorContainer;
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

/// The day and night button in the toolbar. The icon is what a click gives: a
/// sun when it is off, a moon when it is on.
class ColoursButton extends StatelessWidget {
  const ColoursButton({
    super.key,
    required this.name,
    required this.isOn,
    required this.onPressed,
  });

  /// In the tooltip, and for screen readers.
  final String name;
  final bool isOn;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => M3EIconButton(
    icon: const Icon(M3EIcons.light_mode),
    selectedIcon: const Icon(M3EIcons.dark_mode),
    variant: M3EIconButtonVariant.tonal,
    tooltip: name,
    isSelected: isOn,
    onPressed: onPressed,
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

/// The button with a gear in the toolbar. It opens a menu below itself, also with
/// Cmd+, on a Mac and Ctrl+, on Windows and Linux.
class SettingsButton extends StatefulWidget {
  SettingsButton({required this.name, required this.menu})
    : super(key: _button);

  /// There is one such button, in the toolbar.
  static final _button = GlobalKey<_SettingsButtonState>();

  /// Does the same as a click on the button.
  static void open() => _button.currentState?._open();

  /// In the tooltip, and for screen readers.
  final String name;
  final List<MenuSection> menu;

  @override
  State<SettingsButton> createState() => _SettingsButtonState();
}

class _SettingsButtonState extends State<SettingsButton> {
  // Before the editor or anything else gets the key.
  @override
  void initState() {
    super.initState();
    FocusManager.instance.addEarlyKeyEventHandler(_onKey);
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_onKey);
    super.dispose();
  }

  KeyEventResult _onKey(KeyEvent key) {
    final onMac = defaultTargetPlatform == TargetPlatform.macOS;
    final keys = SingleActivator(
      LogicalKeyboardKey.comma,
      meta: onMac,
      control: !onMac,
      includeRepeats: false,
    );
    if (!keys.accepts(key, HardwareKeyboard.instance)) {
      return KeyEventResult.ignored;
    }
    _open();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => M3EIconButton(
    icon: const Icon(M3EIcons.settings),
    variant: M3EIconButtonVariant.tonal,
    tooltip: widget.name,
    onPressed: _open,
  );

  /// The menu lies in its own layer, as a dialog does. Not showM3EMenu: after a
  /// quick second click, that leaves an invisible menu that takes every click.
  Future<void> _open() async {
    // Not over an open menu or dialog. A screen reader can also press the button
    // again before the app has drawn the open menu.
    if (!ModalRoute.of(context)!.isCurrent) return;
    // The computer can make texts larger. 260 is for the longest name, 40 for the
    // check mark and the edges, and 32 for a heading. The menu itself stays 12
    // away from both sides of the window, so with texts x 2 a window narrower than
    // 584 cuts off the long names.
    final texts = MediaQuery.textScalerOf(context);
    final window = MediaQuery.sizeOf(context);
    final width = min(texts.scale(260) + 40, window.width - 24);
    final button = context.findRenderObject()! as RenderBox;
    final place = button.localToGlobal(Offset.zero) & button.size;
    final chosen = await Navigator.push(
      context,
      PageRouteBuilder<MenuItem>(
        opaque: false,
        // The package moves the menu itself. This is the time to disappear.
        transitionDuration: Duration.zero,
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, _, _) => M3EMenuPopup<Object>(
          anchor: place,
          // By default a menu is so small that it scrolls and cuts off names.
          themeOverride: M3EMenuTheme(
            maxHeight: 800,
            maxWidth: width,
            groupLabelHeight: texts.scale(32),
          ),
          preferredWidth: width,
          onSelected: (item) => _close(context, item),
          onDismiss: () => _close(context),
          onRemove: () {},
          children: [
            for (final section in widget.menu)
              M3EMenuGroup(
                label: section.heading,
                children: [
                  for (final item in section.items)
                    M3EMenuSelectable(
                      label: item.name,
                      value: item,
                      selected: item.checked,
                      // The same check mark as without this line, but now a
                      // screen reader also hears that the line is chosen.
                      leading: item.checked ? _checkMark : null,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
    // The keyboard is back in the editor, and can go on to a dialog.
    chosen?.onChosen();
  }
}

final _checkMark = Semantics(
  selected: true,
  child: const Icon(M3EIcons.check_rounded, size: 18),
);

/// Closes the menu or dialog of [context], with the line that the user chose. A
/// second command can come before the app draws again, for example from a screen
/// reader. Without the check, that would close the window itself.
void _close(BuildContext context, [Object? chosen]) {
  if (ModalRoute.of(context)!.isCurrent) Navigator.pop(context, chosen);
}

/// Closes the menu of a [SettingsButton] if it is open. A dialog stays open.
void closeMenu(BuildContext context) => Navigator.popUntil(
  context,
  (route) => route.isFirst || route is PopupRoute,
);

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
  pageBuilder: (context, _, _) => Focus(
    canRequestFocus: false,
    // The key that opened the dialog can still be down. It must not close it.
    onKeyEvent: (_, key) => key is KeyRepeatEvent ? .handled : .ignored,
    child: Center(
      child: M3EDialog(
        title: title,
        content: Text(text),
        actions: [
          M3EButton(
            style: M3EButtonStyle.filled,
            autofocus: true, // For Enter.
            onPressed: () => _close(context),
            child: Text(close),
          ),
        ],
      ),
    ),
  ),
);
