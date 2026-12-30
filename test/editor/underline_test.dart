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
  testEditor('Cmd+X without a selection', 'x\n#fout(a)\n#goed(b)', (e) async {
    e.underlineWord('fout');
    await e.place('x\n#fout(a)');
    await e.shortcut(LogicalKeyboardKey.keyX, meta);
    expect(e.drawn, 'x\n#goed(b)');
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

  testEditor('the system replaces a word in front of the cursor', 'een fout', (
    e,
  ) async {
    e.underlineWord('fout');
    await e.place('een fout');
    await e.keyboard.press(null, [replace(4, 'wis')]);
    expect(e.drawn, 'een wis');
  });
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
    // D4 allows that these lose the underline.
    const moving = {
      'Tab',
      'Shift+Tab',
      'Control+T',
      'Alt+Arrow Up',
      'Alt+Arrow Down',
    };
    commands.forEach((name, press) {
      testEditor(name, text, (e) async {
        void check(String when) {
          final expected = e.text.replaceAllMapped(
            RegExp('[bcdf]'),
            (letter) => '<${letter[0]}>',
          );
          expect(e.drawn, expected, reason: when);
        }

        // The line may be missing here, but not under another letter.
        void checkEstimate(String when) {
          for (final part in RegExp('<([^>]*)>').allMatches(e.drawn)) {
            expect('bcdf'.split(''), contains(part[1]), reason: when);
          }
        }

        for (var from = 0; from <= text.length; from++) {
          for (final length in [0, 1, 3, 6]) {
            final to = min(from + length, text.length);
            for (final letter in 'bcdf'.split('')) {
              e.underlineWord(letter);
            }
            await e.place(text.substring(0, from));
            await e.select(text.substring(from, to));
            final where = 'selected from $from to $to';
            await press(e);
            moving.contains(name) ? checkEstimate(where) : check(where);
            final changed = e.text;
            if (changed == text) continue;
            await e.undo();
            expect(e.text, text, reason: where);
            checkEstimate('undo, $where');
            await e.redo();
            expect(e.text, changed, reason: where);
            checkEstimate('redo, $where');
            await e.undo();
          }
        }
      });
    });
  });
  testEditor('pasting an underlined word over itself', 'een fout', (e) async {
    e.underlineWord('fout');
    await e.place('een ');
    await e.select('fout');
    await e.paste('fout');
    expect(e.drawn, 'een <fout>');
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
}
