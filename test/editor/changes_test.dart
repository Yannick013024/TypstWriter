import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_tester.dart';
import 'mac_keyboard.dart';

/// R-006: the page follows the text, so the editor tells when it changes.
void main() {
  const alt = LogicalKeyboardKey.alt, meta = LogicalKeyboardKey.meta;
  const up = LogicalKeyboardKey.arrowUp, down = LogicalKeyboardKey.arrowDown;
  const tab = LogicalKeyboardKey.tab;

  // The cursor is behind `acht` when each of these starts.
  <String, EditorKeys>{
    'a letter': (e) => e.keyboard.type('x'),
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
    testEditor('one signal for $name, undo and redo', '  een\n  acht\ndrie', (
      e,
    ) async {
      await e.place('  een\n  acht');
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

  testEditor('one signal for a waiting accent, one for its letter', 'caf', (
    e,
  ) async {
    await e.place('caf');
    final heard = <String>[];
    e.controller.addListener(() => heard.add(e.text));
    await e.keyboard.press(null, [mark("'")]);
    await e.keyboard.press(null, [insert('é')]);
    expect(heard, ["caf'", 'café']);
  });

  for (final (accent, letter) in [('ˆ', 'ê'), ('"', 'ë')]) {
    testEditor('one signal for undo and redo of a late $letter', 'x', (
      e,
    ) async {
      await e.place('x');
      await e.keyboard.press(null, [mark(accent)]);
      await e.pause();
      await e.keyboard.press(null, [insert(letter)]);
      final heard = <String>[];
      e.controller.addListener(() => heard.add(e.text));
      await e.undo();
      expect(heard, ['x']);
      await e.redo();
      expect(heard, ['x', 'x$letter']);
    });
  }

  testEditor('D17: one signal for x^2, and never with the wrong sign', 'x', (
    e,
  ) async {
    await e.place('x');
    final heard = <String>[];
    e.controller.addListener(() => heard.add(e.text));
    await e.keyboard.press(null, [mark('ˆ')]);
    expect(heard, ['xˆ']);
    await e.keyboard.press(null, [insert('ˆ2')]);
    expect(heard, ['xˆ', 'x^2']);

    await e.keyboard.press(null, [mark('ˆ')]);
    heard.clear();
    await e.click(0, 0);
    expect(heard, ['x^2^']);
  });

  // The list of symbols of macOS, dictation, or another keyboard layout. No key
  // follows, so the sign and the signal cannot wait for one.
  for (final (name, calls, result) in <(String, List<MacCall>, String)>[
    ('a symbol after ^', [insert('ˆ\u{1F600}')], '^\u{1F600}'),
    ('a symbol after ^, two messages', [insert('ˆ'), insert('é')], '^é'),
    ('another layout after ^', [insert('ˆ')], '^'),
  ]) {
    testEditor('D17: $name, without a key', '', (e) async {
      final heard = <String>[];
      await e.keyboard.typeOnMac('^');
      e.controller.addListener(() => heard.add(e.text));
      await e.keyboard.call(calls);
      await e.tester.pump();
      expect(e.text, result);
      expect(heard.last, result);
      expect(heard.join(), isNot(contains('ˆ')));
      expect(e.keyboard.line, e.text);
    });
  }

  testEditor('D17: a symbol after ^", without a key', '', (e) async {
    final heard = <String>[];
    await e.keyboard.typeOnMac('^"');
    e.controller.addListener(() => heard.add(e.text));
    // It takes the place of the quote that waits.
    await e.keyboard.insertWithoutKey('\u{1F600}');
    await e.tester.pump();
    expect(e.text, '^\u{1F600}');
    expect(heard, ['^\u{1F600}']);
    await e.pause();
    await e.undo();
    expect(e.text, '');
  });

  testEditor('D17: no signal with a loose ˆ', '', (e) async {
    final heard = <String>[];
    e.controller.addListener(() => heard.add(e.text));
    await e.keyboard.typeOnMac('^2^"m');
    // The accents that wait are still in the text, as before.
    expect(heard, ['ˆ', '^2', '^2ˆ', '^2^"m']);
  });

  testEditor('a signal for the very first letter', 'een', (e) async {
    var signals = 0;
    e.controller.addListener(() => signals++);
    await e.click(0, 0);
    await e.keyboard.type('x');
    expect(signals, 1);
  });

  testEditor('no signal if the text stays the same', 'een\nacht', (e) async {
    var signals = 0;
    e.controller.addListener(() => signals++);

    await e.place('een');
    await e.click(1, 2);
    await e.shortcut(LogicalKeyboardKey.keyA, meta);
    await e.paste('een\nacht');
    e.underlineWord('een');
    await e.undo();

    expect(e.text, 'een\nacht');
    expect(signals, 0);
  });
}
