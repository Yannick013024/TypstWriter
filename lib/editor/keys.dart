import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:re_editor/re_editor.dart' as re;

/// The keys of re_editor. Only on Windows and Linux, Ctrl with an arrow goes
/// one word further, as in every other program there. Home and End still go to
/// the start and the end of the line.
class EditorShortcuts extends re.DefaultCodeShortcutsActivatorsBuilder {
  const EditorShortcuts();

  @override
  List<ShortcutActivator>? build(re.CodeShortcutType type) {
    final onMac = defaultTargetPlatform == TargetPlatform.macOS;
    return (onMac ? null : _elsewhere[type]) ?? super.build(type);
  }

  /// Whether one of these shortcuts takes this key. Then it is a command, and
  /// never gives text.
  bool take(KeyEvent key) => re.CodeShortcutType.values.any(
    (type) =>
        build(type)?.any(
          (shortcut) => shortcut.accepts(key, HardwareKeyboard.instance),
        ) ??
        false,
  );

  static const _elsewhere = {
    re.CodeShortcutType.cursorMoveLineStart: [
      SingleActivator(LogicalKeyboardKey.home),
    ],
    re.CodeShortcutType.cursorMoveLineEnd: [
      SingleActivator(LogicalKeyboardKey.end),
    ],
    re.CodeShortcutType.cursorMoveWordBoundaryBackward: [
      SingleActivator(LogicalKeyboardKey.arrowLeft, control: true),
      SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true),
    ],
    re.CodeShortcutType.cursorMoveWordBoundaryForward: [
      SingleActivator(LogicalKeyboardKey.arrowRight, control: true),
      SingleActivator(LogicalKeyboardKey.arrowRight, alt: true),
    ],
    // re_editor swapped these two names: Forward selects to the left.
    re.CodeShortcutType.selectionExtendWordBoundaryForward: [
      SingleActivator(LogicalKeyboardKey.arrowLeft, control: true, shift: true),
      SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true, shift: true),
    ],
    re.CodeShortcutType.selectionExtendWordBoundaryBackward: [
      SingleActivator(
        LogicalKeyboardKey.arrowRight,
        control: true,
        shift: true,
      ),
      SingleActivator(LogicalKeyboardKey.arrowRight, alt: true, shift: true),
    ],
  };
}
