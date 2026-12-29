import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_tester.dart';
import 'mac_keyboard.dart';

/// R-006: the page follows the text, so the editor tells when it changes.
void main() {
  const alt = LogicalKeyboardKey.alt, meta = LogicalKeyboardKey.meta;
  const up = LogicalKeyboardKey.arrowUp, down = LogicalKeyboardKey.arrowDown;
  const tab = LogicalKeyboardKey.tab;

  // The cursor is behind `twee` when each of these starts.
  <String, EditorKeys>{
    'a letter': (e) => e.keyboard.type('x'),
    'a waiting accent': (e) => e.keyboard.press(null, [mark("'")]),
    'Enter': (e) => e.keyboard.press(LogicalKeyboardKey.enter),
    'Backspace': (e) => e.keyboard.press(LogicalKeyboardKey.backspace),
    'pasting lines': (e) => e.paste('a\nb'),
    'cutting a line': (e) => e.shortcut(LogicalKeyboardKey.keyX, meta),
    'moving a line up': (e) => e.shortcut(up, alt),
    'moving a line down': (e) => e.shortcut(down, alt),
    'Tab': (e) => e.keyboard.press(tab),
    'Shift+Tab': (e) => e.shortcut(tab, LogicalKeyboardKey.shift),
    'swapping two letters': (e) =>
        e.shortcut(LogicalKeyboardKey.keyT, LogicalKeyboardKey.control),
  }.forEach((name, keys) {
    testEditor('one signal for $name, undo and redo', '  een\n  twee\ndrie', (
      e,
    ) async {
      await e.place('  een\n  twee');
      final heard = <String>[];
      e.controller.addListener(() => heard.add(e.text));
      final before = e.text;

      await keys(e);
      final after = e.text;
      expect(after, isNot(before));
      expect(heard, [after]);

      await e.undo();
      await e.redo();
      expect(heard, [after, before, after]);
    });
  });

  testEditor('no signal if the text stays the same', 'een\ntwee', (e) async {
    var signals = 0;
    e.controller.addListener(() => signals++);

    await e.place('een');
    await e.click(1, 2);
    await e.shortcut(LogicalKeyboardKey.keyA, meta);
    await e.paste('een\ntwee');
    e.underlineWord('een');
    await e.undo();

    expect(e.text, 'een\ntwee');
    expect(signals, 0);
  });
}
