import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'settings.dart';

/// The menu bar at the top of the screen of a Mac. Windows and Linux have none.
class MacMenuBar extends StatelessWidget {
  const MacMenuBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.macOS) return child;
    final texts = WindowSettings.of(context).texts;
    return PlatformMenuBar(
      menus: [
        PlatformMenu(
          label: 'TypstWriter',
          menus: [
            PlatformMenuItem(label: texts.about),
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: texts.hideApp,
                  shortcut: _command(LogicalKeyboardKey.keyH),
                ),
                PlatformMenuItem(
                  label: texts.hideOthers,
                  shortcut: _command(LogicalKeyboardKey.keyH, alt: true),
                ),
                PlatformMenuItem(label: texts.showAll),
              ],
            ),
            PlatformMenuItem(
              label: texts.quit,
              shortcut: _command(LogicalKeyboardKey.keyQ),
            ),
          ],
        ),
        PlatformMenu(
          label: texts.edit,
          menus: [
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: texts.undo,
                  shortcut: _command(LogicalKeyboardKey.keyZ),
                ),
                PlatformMenuItem(
                  label: texts.redo,
                  shortcut: _command(LogicalKeyboardKey.keyZ, shift: true),
                ),
              ],
            ),
            PlatformMenuItem(
              label: texts.cut,
              shortcut: _command(LogicalKeyboardKey.keyX),
            ),
            PlatformMenuItem(
              label: texts.copy,
              shortcut: _command(LogicalKeyboardKey.keyC),
            ),
            PlatformMenuItem(
              label: texts.paste,
              shortcut: _command(LogicalKeyboardKey.keyV),
            ),
            PlatformMenuItem(
              label: texts.selectAll,
              shortcut: _command(LogicalKeyboardKey.keyA),
            ),
          ],
        ),
        PlatformMenu(
          label: texts.window,
          menus: [
            PlatformMenuItem(
              label: texts.minimise,
              shortcut: _command(LogicalKeyboardKey.keyM),
            ),
            PlatformMenuItem(label: texts.zoom),
          ],
        ),
      ],
      child: child,
    );
  }

  static SingleActivator _command(
    LogicalKeyboardKey key, {
    bool shift = false,
    bool alt = false,
  }) => SingleActivator(key, meta: true, shift: shift, alt: alt);
}
