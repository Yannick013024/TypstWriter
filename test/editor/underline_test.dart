import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_tester.dart';
import 'mac_keyboard.dart';

/// Underlined words and commands that change more than one place, or another
/// place than the one with the cursor. `fout` is always underlined.
void main() {
  const meta = LogicalKeyboardKey.meta, shift = LogicalKeyboardKey.shift;
  const tab = LogicalKeyboardKey.tab;
  testEditor('Tab with whole lines selected', 'a\nfout b\nc', (e) async {
    e.underlineWord('fout');
    await e.place('');
    await e.select('a\nfout b\nc');
    await e.keyboard.press(tab);
    expect(e.drawn, '  a\n  <fout> b\n  c');
    await e.shortcut(tab, shift);
    expect(e.drawn, 'a\n<fout> b\nc');
  });

  testEditor('Tab with one whole line selected', 'een fout', (e) async {
    e.underlineWord('fout');
    await e.place('');
    await e.select('een fout');
    await e.keyboard.press(tab);
    expect(e.drawn, '  een <fout>');
  });

  testEditor('Shift+Tab with the cursor behind the word', '- een\n  - fout', (
    e,
  ) async {
    e.underlineWord('fout');
    await e.place('- een\n  - fout');
    await e.shortcut(tab, shift);
    expect(e.drawn, '- een\n- <fout>');
  });
  testEditor('Cmd+X without a selection', 'x\n#fout(a)\n#fout(b)', (e) async {
    e.underlineWord('fout');
    await e.place('x\n#fout(a)');
    await e.shortcut(LogicalKeyboardKey.keyX, meta);
    expect(e.drawn, 'x\n#fout(b)');
    await e.undo();
    expect(e.drawn, 'x\n#<fout>(a)\n#fout(b)');
  });
  for (final cursor in ['', 'een f']) {
    testEditor('undo with the cursor behind "$cursor"', '', (e) async {
      await e.keyboard.type('een fout');
      await e.pause();
      await e.keyboard.type(' x');
      e.underlineWord('fout');
      await e.place(cursor);
      await e.undo();
      expect(e.drawn, 'een <fout>');
      await e.redo();
      expect(e.drawn, 'een <fout> x');
    });
  }
  testEditor('moving a line of a longer underline', 'fout een\ntwee\nx', (
    e,
  ) async {
    e.underlineWord('fout een\ntwee');
    await e.place('fout een\n');
    await e.shortcut(LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.alt);
    expect(e.drawn, '<fout een>\nx\n<twee>');
    await e.shortcut(LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.alt);
    await e.shortcut(LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.alt);
    expect(e.drawn, '<twee>\n<fout een>\nx');
  });
  testEditor('two underlines that overlap', 'een fout woord', (e) async {
    e.underlineWord('een fout');
    e.underlineWord('fout woord');
    e.underlineWord('fout');
    await e.tester.pump();
    expect(e.drawn.replaceAll('><', ''), '<een fout woord>');
  });
  testEditor('undo takes typed letters back in the right order', 'a b', (
    e,
  ) async {
    await e.place('a');
    await e.keyboard.type('xy');
    e.underlineWord('y');
    await e.undo();
    expect(e.drawn, 'a b');
  });

  /// [before] shows the underline with < and >, and the cursor with |.
  void ctrlT(String before, String after) {
    final name = before.replaceAll('\n', '⏎');
    final text = before.replaceAll(RegExp('[<>|]'), '');
    testEditor('Ctrl+T: $name', text, (e) async {
      final start = before.replaceAll('|', '').indexOf('<');
      final end = before.replaceAll(RegExp('[<|]'), '').indexOf('>');
      e.controller.underline(TextRange(start: start, end: end));
      await e.place(before.split('|').first.replaceAll(RegExp('[<>]'), ''));
      await e.shortcut(LogicalKeyboardKey.keyT, LogicalKeyboardKey.control);
      expect(e.drawn, after);
      await e.undo();
      expect(e.drawn, before.replaceAll('|', ''));
    });
  }

  ctrlT('<fout>|, x', '<fou>,<t> x');
  ctrlT('een |<fout> x', 'een<f> <out> x');
  ctrlT('<fo|ut>', '<fuot>');
  ctrlT('<fout>|', '<fotu>');
  ctrlT('a\u{1F600}|<b>', 'a<b>\u{1F600}');
  ctrlT('xy\n<a>|', 'xy<a>\n');
  ctrlT('xy\n|<a>b', 'xy<a>\nb');
  ctrlT('x<y>\n|', 'x\n<y>');
  group('same text:', () {
    const down = LogicalKeyboardKey.arrowDown, alt = LogicalKeyboardKey.alt;

    testEditor('moving a line past an equal one', 'fout\nfout\nx', (e) async {
      e.underlineWord('fout');
      await e.place('');
      await e.shortcut(down, alt);
      expect(e.drawn, 'fout\n<fout>\nx');
      await e.shortcut(down, alt);
      expect(e.drawn, 'fout\nx\n<fout>');
      await e.undo();
      expect(e.drawn, 'fout\n<fout>\nx');
      await e.redo();
      expect(e.drawn, 'fout\nx\n<fout>');
    });

    testEditor('pasting a word over itself, then undo and redo', '', (e) async {
      await e.keyboard.type('fout');
      await e.pause();
      await e.place('');
      await e.select('fout');
      await e.paste('fout');
      e.underlineWord('fout');
      await e.undo();
      expect(e.drawn, '');
      await e.redo();
      expect(e.drawn, '<fout>');
    });

    testEditor('typing a word over itself, then undo', 'een fout x', (e) async {
      e.underlineWord('fout');
      await e.doubleClick(0, 5);
      await e.keyboard.type('fout');
      expect(e.drawn, 'een fout x');
      await e.doubleClick(0, 5);
      await e.undo();
      expect(e.drawn, 'een <fout> x');
    });
  });
  testEditor('the system replaces a word in front of the cursor', 'een fout', (
    e,
  ) async {
    e.underlineWord('fout');
    await e.place('een fout');
    await e.keyboard.press(null, [replace(4, 'wit')]);
    expect(e.drawn, 'een wit');
    await e.undo();
    expect(e.drawn, 'een <fout>');
  });
  testEditor(
    'undo moves an underline in a line without a change',
    'fout\nfout\nx',
    (e) async {
      e.underlineWord('fout');
      await e.place('fout\nfout\nx');
      await e.keyboard.type('y');
      await e.place('');
      await e.shortcut(LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.alt);
      expect(e.drawn, 'fout\n<fout>\nxy');
      await e.undo();
      expect(e.drawn, '<fout>\nfout\nx');
      await e.redo();
      expect(e.drawn, 'fout\n<fout>\nxy');
    },
  );
}
