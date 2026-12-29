import 'dart:math';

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
  for (final (arrow, moved) in [
    (LogicalKeyboardKey.arrowUp, 'een\nfout x\nb'),
    (LogicalKeyboardKey.arrowDown, 'fout x\nb\neen'),
  ]) {
    testEditor('undo of ${arrow.keyLabel} with a later underline', '', (
      e,
    ) async {
      await e.paste('fout x\neen\nb');
      await e.pause();
      await e.place('fout x\n');
      await e.shortcut(arrow, LogicalKeyboardKey.alt);
      expect(e.text, moved);
      e.underlineWord('fout');
      await e.undo();
      expect(e.drawn, '<fout> x\neen\nb');
      await e.redo();
      expect(e.drawn, moved.replaceFirst('fout', '<fout>'));
    });
  }

  testEditor('Cmd+X on the last line of a longer underline', 'een\ntwee', (
    e,
  ) async {
    e.underlineWord('een\ntwee');
    await e.place('een\n');
    await e.shortcut(LogicalKeyboardKey.keyX, meta);
    await e.place('een');
    await e.keyboard.type('x');
    expect(e.drawn, '<een>x');
  });

  testEditor('typing between two letters that changed places', 'fout', (
    e,
  ) async {
    e.underlineWord('fout');
    await e.place('fo');
    await e.shortcut(LogicalKeyboardKey.keyT, LogicalKeyboardKey.control);
    await e.keyboard.press(LogicalKeyboardKey.arrowLeft);
    await e.keyboard.type('x');
    expect(e.drawn, '<fuxot>');
  });

  // No letter occurs twice, so it is always clear which ones must be red.
  group('every command that changes text:', () {
    const text = '  ab\nc\n\n  d(e)f';
    const alt = LogicalKeyboardKey.alt, control = LogicalKeyboardKey.control;
    final commands = <String, EditorKeys>{
      for (final (key, holding) in [
        (LogicalKeyboardKey.backspace, null),
        (LogicalKeyboardKey.backspace, alt),
        (LogicalKeyboardKey.backspace, meta),
        (LogicalKeyboardKey.delete, null),
        (LogicalKeyboardKey.delete, alt),
        (LogicalKeyboardKey.delete, meta),
        (LogicalKeyboardKey.enter, null),
        (LogicalKeyboardKey.tab, null),
        (LogicalKeyboardKey.tab, shift),
        (LogicalKeyboardKey.keyT, control),
        (LogicalKeyboardKey.keyX, meta),
        (LogicalKeyboardKey.keyD, meta),
        (LogicalKeyboardKey.arrowUp, alt),
        (LogicalKeyboardKey.arrowDown, alt),
      ])
        '${holding == null ? '' : '${holding.keyLabel}+'}${key.keyLabel}': (
          e,
        ) => holding == null ? e.keyboard.press(key) : e.shortcut(key, holding),
      'typing': (e) => e.keyboard.type('x'),
      'paste': (e) => e.paste('x\nx'),
      'accent': (e) async {
        await e.keyboard.press(null, [mark("'")]);
        await e.keyboard.press(null, [insert('é')]);
      },
    };
    commands.forEach((name, press) {
      testEditor(name, text, (e) async {
        for (final letter in 'bcdf'.split('')) {
          e.underlineWord(letter);
        }
        void check(String when) {
          final expected = e.text.replaceAllMapped(
            RegExp('[bcdf]'),
            (letter) => '<${letter[0]}>',
          );
          expect(e.drawn, expected, reason: when);
        }

        for (var from = 0; from <= text.length; from++) {
          for (final length in [0, 1, 3, 6]) {
            final to = min(from + length, text.length);
            await e.place(text.substring(0, from));
            await e.select(text.substring(from, to));
            final where = 'selected from $from to $to';
            await press(e);
            check(where);
            final changed = e.text;
            if (changed == text) continue;
            await e.undo();
            expect(e.text, text, reason: where);
            check('undo, $where');
            await e.redo();
            expect(e.text, changed, reason: where);
            check('redo, $where');
            await e.undo();
          }
        }
      });
    });
  });
  testEditor('two underlined lines that change places stay one part', '', (
    e,
  ) async {
    await e.paste('een\ntwee');
    e.underlineWord('een\ntwee');
    await e.shortcut(LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.alt);
    await e.place('twee\n');
    await e.keyboard.type('x');
    expect(e.drawn, '<twee>\n<xeen>');
  });

  testEditor('pasting an underlined word over itself', 'een fout', (e) async {
    e.underlineWord('fout');
    await e.place('een ');
    await e.select('fout');
    await e.paste('fout');
    expect(e.drawn, 'een <fout>');
  });

  testEditor('an underline added between undo and redo', 'een\nfout', (
    e,
  ) async {
    await e.place('een\nfout');
    await e.shortcut(LogicalKeyboardKey.keyX, meta);
    await e.undo();
    e.underlineWord('fout');
    await e.redo();
    expect(e.drawn, 'een');
    await e.undo();
    expect(e.drawn, 'een\n<fout>');
  });
  for (final more in [1, 2, 4]) {
    testEditor('an underline added while deleting, $more more', 'een foutt x', (
      e,
    ) async {
      Future<void> delete(int times) async {
        for (var i = 0; i < times; i++) {
          await e.keyboard.press(LogicalKeyboardKey.backspace);
        }
      }

      await e.place('een foutt');
      await delete(1);
      e.underlineWord('fout');
      await delete(more);
      final deleted = e.drawn;
      await e.undo();
      expect(e.drawn, 'een <fout>t x');
      await e.redo();
      expect(e.drawn, deleted);
      await e.undo();
      expect(e.drawn, 'een <fout>t x');
    });
  }
  group('parts that touch again:', () {
    const alt = LogicalKeyboardKey.alt;
    const down = LogicalKeyboardKey.arrowDown, up = LogicalKeyboardKey.arrowUp;
    const left = LogicalKeyboardKey.arrowLeft;
    Future<void> ctrlT(EditorTester e) =>
        e.shortcut(LogicalKeyboardKey.keyT, LogicalKeyboardKey.control);

    testEditor('the letter in between is deleted', 'fout, x', (e) async {
      e.underlineWord('fout');
      await e.place('fout');
      await ctrlT(e);
      await e.keyboard.press(left);
      await e.keyboard.press(LogicalKeyboardKey.backspace);
      await e.keyboard.type('Z');
      expect(e.drawn, '<fouZt> x');
    });

    testEditor('Ctrl+T twice', 'fout, x', (e) async {
      e.underlineWord('fout');
      await e.place('fout');
      await ctrlT(e);
      await e.keyboard.press(left);
      await ctrlT(e);
      expect(e.drawn, '<fout>, x');
    });

    testEditor('a line moves away and back', 'een\ntwee\nx', (e) async {
      e.underlineWord('een\ntwee');
      await e.place('een\n');
      await e.shortcut(down, alt);
      await e.shortcut(up, alt);
      await e.place('een\n');
      await e.keyboard.type('Z');
      expect(e.drawn, '<een>\n<Ztwee>\nx');
    });

    testEditor('the line in between is deleted', 'een\ntwee\nx', (e) async {
      e.underlineWord('een\ntwee');
      await e.place('een\ntwee\n');
      await e.shortcut(up, alt);
      expect(e.drawn, '<een>\nx\n<twee>');
      await e.shortcut(LogicalKeyboardKey.keyD, meta);
      await e.place('een\n');
      await e.keyboard.type('Z');
      expect(e.drawn, '<een>\n<Ztwee>');
    });

    testEditor('two underlines that touch stay two', 'een.fout', (e) async {
      e.underlineWord('een');
      e.underlineWord('fout');
      await e.place('een.');
      await e.keyboard.press(LogicalKeyboardKey.backspace);
      expect(e.drawn, '<een><fout>');
      await e.keyboard.type('Z');
      expect(e.drawn, '<een>Z<fout>');
    });
  });
  testEditor('typing é over an underlined é, then undo', 'x é y', (e) async {
    e.underlineWord('é');
    await e.place('x ');
    await e.select('é');
    await e.keyboard.press(null, [mark("'")]);
    await e.keyboard.press(null, [insert('é')]);
    expect(e.drawn, 'x é y');
    await e.undo();
    expect(e.drawn, 'x <é> y');
  });
}
