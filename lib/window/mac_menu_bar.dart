import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'components.dart';
import 'mac.dart';
import 'settings.dart';
import 'settings_menu.dart';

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
            PlatformMenuItem(
              label: texts.about,
              onSelected: () {
                closeMenu(context);
                // Not if the dialog is already open.
                if (ModalRoute.of(context)!.isCurrent) showAbout(context);
              },
            ),
            // The app itself gets these keys first, and then macOS does not use them
            // for the menu bar. So the menu opens once.
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: '${texts.settings}…',
                  shortcut: _command(_Key.comma),
                  onSelected: SettingsButton.open,
                ),
              ],
            ),
            PlatformMenuItemGroup(
              members: [
                _forMacOS(texts.hideApp, 'hide:', _command(_Key.keyH)),
                _forMacOS(
                  texts.hideOthers,
                  'hideOtherApplications:',
                  _command(_Key.keyH, alt: true),
                ),
                _forMacOS(texts.showAll, 'unhideAllApplications:'),
              ],
            ),
            _forMacOS(texts.quit, 'terminate:', _command(_Key.keyQ)),
          ],
        ),
        PlatformMenu(
          label: texts.edit,
          menus: [
            PlatformMenuItemGroup(
              members: [
                _forEditor(texts.undo, _undo, _command(_Key.keyZ)),
                _forEditor(texts.redo, _redo, _command(_Key.keyZ, shift: true)),
              ],
            ),
            _forEditor(texts.cut, _cut, _command(_Key.keyX)),
            _forEditor(
              texts.copy,
              CopySelectionTextIntent.copy,
              _command(_Key.keyC),
            ),
            _forEditor(texts.paste, _paste, _command(_Key.keyV)),
            _forEditor(texts.selectAll, _selectAll, _command(_Key.keyA)),
          ],
        ),
        PlatformMenu(
          label: texts.window,
          menus: [
            _forMacOS(
              texts.minimise,
              'performMiniaturize:',
              _command(_Key.keyM),
            ),
            _forMacOS(texts.zoom, 'performZoom:'),
          ],
        ),
      ],
      child: child,
    );
  }

  static const _byMenu = SelectionChangedCause.toolbar;
  static const _undo = UndoTextIntent(_byMenu);
  static const _redo = RedoTextIntent(_byMenu);
  static const _cut = CopySelectionTextIntent.cut(_byMenu);
  static const _paste = PasteTextIntent(_byMenu);
  static const _selectAll = SelectAllTextIntent(_byMenu);

  static SingleActivator _command(
    LogicalKeyboardKey key, {
    bool shift = false,
    bool alt = false,
  }) => SingleActivator(key, meta: true, shift: shift, alt: alt);

  /// A line for what has the keyboard: the editor, or nothing in a dialog.
  static PlatformMenuItem _forEditor(
    String name,
    Intent command,
    SingleActivator keys,
  ) => PlatformMenuItem(
    label: name,
    shortcut: keys,
    onSelected: () {
      final place = FocusManager.instance.primaryFocus?.context;
      if (place != null) Actions.maybeInvoke(place, command);
    },
  );

  /// A line for macOS itself.
  static PlatformMenuItem _forMacOS(
    String name,
    String command, [
    SingleActivator? keys,
  ]) => PlatformMenuItem(
    label: name,
    shortcut: keys,
    onSelected: () => askMacOS(command),
  );
}

typedef _Key = LogicalKeyboardKey;
