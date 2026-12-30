import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_tester.dart';
import 'mac_keyboard.dart';

void main() {
  testEditor('R-004: a typed letter appears in the text', '', (editor) async {
    await editor.keyboard.type('a');
    expect(editor.text, 'a');
  });

  testEditor('R-004: a bracket is not closed automatically', '', (e) async {
    await e.keyboard.type('#text(red)[');
    expect(e.text, '#text(red)[');
  });

  // The accent is marked first, and the letter replaces it. For the U.S. layout
  // these calls were recorded on macOS 27.2. For the Dutch layout the accents
  // come from the layout file of macOS.
  group('R-004, D1: an accent with a dead key,', () {
    const usInternational = {
      "'e": ("'", 'é'),
      '"e': ('"', 'ë'),
      "'c": ("'", 'ç'),
      '`a': ('`', 'à'),
    };
    const dutch = {
      'Option-e e': ('´', 'é'),
      'Option-u e': ('¨', 'ë'),
      'Option-` a': ('`', 'à'),
    };
    ({...usInternational, ...dutch}).forEach((keys, calls) {
      final (accent, letter) = calls;
      testEditor('$keys gives $letter', 'caf bar', (e) async {
        await e.place('caf');
        await e.keyboard.press(null, [mark(accent)]);
        expect(e.text, 'caf$accent bar');
        await e.keyboard.press(null, [insert(letter)]);
        expect(e.text, 'caf$letter bar');
        await e.keyboard.type('x');
        expect(e.text, 'caf${letter}x bar');
      });
    });
  });

  group('R-004,', () {
    testEditor("D2: an apostrophe stays one apostrophe", '', (e) async {
      await e.keyboard.type("foto's 's avonds don't");
      expect(e.text, "foto's 's avonds don't");
    });

    // macOS sends both letters after one key press here.
    testEditor("D3: ' then s gives 's", 'x', (e) async {
      await e.keyboard.press(null, [mark("'")]);
      await e.keyboard.press(null, [insert("'"), insert('s')]);
      await e.keyboard.type('a');
      expect(e.text, "'sax");
    });

    testEditor('D3: " then space gives "', 'x', (e) async {
      await e.keyboard.press(null, [mark('"')]);
      await e.keyboard.press(LogicalKeyboardKey.space, [insert('"')]);
      await e.keyboard.type('a');
      expect(e.text, '"ax');
    });

    testEditor('D3: " then " then ) gives "")', 'x', (e) async {
      await e.keyboard.press(null, [mark('"')]);
      await e.keyboard.press(null, [insert('"'), mark('"')]);
      await e.keyboard.press(null, [insert('"'), insert(')')]);
      expect(e.text, '"")x');
    });
  });

  // What macOS inserts comes from its layout file. With U.S. International and
  // with U.S. it is `ˆ`, another character than the `^` of Typst.
  group('R-004, D17: Shift+6 becomes the ^ of Typst,', () {
    for (final next in ['2', '(', 'x']) {
      testEditor('then $next, in one message', r'$x$', (e) async {
        await e.place(r'$x');
        await e.keyboard.press(null, [mark('ˆ')]);
        await e.keyboard.press(null, [insert('ˆ$next')]);
        expect(e.text, '\$x^$next\$');
        expect(e.keyboard.line, e.text);
      });

      // The second message leaves before the first answer of the app arrives.
      testEditor('then $next, in two messages', r'$x$', (e) async {
        await e.place(r'$x');
        await e.keyboard.press(null, [mark('ˆ')]);
        await e.keyboard.press(null, [insert('ˆ'), insert(next)]);
        expect(e.text, '\$x^$next\$');
        expect(e.keyboard.line, e.text);
      });
    }

    testEditor('then a click', 'een\ntwee', (e) async {
      await e.place('een');
      await e.keyboard.press(null, [mark('ˆ')]);
      await e.click(1, 2);
      expect(e.text, 'een^\ntwee');
      await e.keyboard.type('x');
      expect(e.text, 'een^\ntwxee');
      expect(e.keyboard.line, 'twxee');
    });

    // The ˆ was pasted, or was in the file. It is in the same column.
    testEditor('but not another ˆ', 'eenˆ\neen\neenˆ', (e) async {
      await e.place('eenˆ\neen');
      await e.keyboard.press(null, [mark('ˆ')]);
      await e.keyboard.press(LogicalKeyboardKey.arrowUp, [
        insert('ˆ'),
        command('moveUp:'),
      ]);
      await e.keyboard.insertWithoutKey('x');
      expect(e.text, 'eenˆx\neen^\neenˆ');
      await e.click(2, 4);
      expect(e.text, 'eenˆx\neen^\neenˆ');
    });

    testEditor('then another window', '', (e) async {
      await e.keyboard.press(null, [mark('ˆ')]);
      FocusManager.instance.primaryFocus!.unfocus();
      await e.tester.pump();
      expect(e.text, '^');
    });

    testEditor('then a click, without scrolling back', 'een\n' * 200, (
      e,
    ) async {
      await e.keyboard.press(null, [mark('ˆ')]);
      e.scroll.jumpTo(1000);
      await e.tester.pump();
      await e.click(1, 2);
      expect(e.text, startsWith('^een\n'));
      expect(e.scroll.pixels, closeTo(1000, 20));
    });
  });

  // The ~ of Typst is a space where the line never breaks.
  group('R-004, D18: Shift+` becomes the ~ of Typst,', () {
    testEditor('then x, in one message', '', (e) async {
      await e.keyboard.press(null, [mark('˜')]);
      await e.keyboard.press(null, [insert('˜x')]);
      expect(e.text, '~x');
    });

    testEditor('then x, in two messages', '', (e) async {
      await e.keyboard.press(null, [mark('˜')]);
      await e.keyboard.press(null, [insert('˜'), insert('x')]);
      expect(e.text, '~x');
    });

    testEditor('then a click', 'een', (e) async {
      await e.keyboard.press(null, [mark('˜')]);
      await e.click(0, 3);
      expect(e.text, '~een');
    });
  });

  // U+02C6 and U+02DC, which look almost like ^ and ~.
  ({'ˆ': ('^', 'ê'), '˜': ('~', 'ñ')}).forEach((accent, result) {
    final (sign, letter) = result;
    group('R-004, D17, D18: $sign,', () {
      testEditor('$letter stays $letter', '', (e) async {
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(null, [insert(letter)]);
        await e.keyboard.type('x');
        expect(e.text, '${letter}x');
      });

      // Input methods for other languages can add letters to waiting text.
      testEditor('waiting text that grows', '', (e) async {
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(null, [mark('${accent}a')]);
        expect(e.text, '${accent}a');
        await e.keyboard.press(null, [insert('â')]);
        expect(e.text, 'â');
      });

      testEditor('then a space', 'ab', (e) async {
        await e.place('a');
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(LogicalKeyboardKey.space, [insert(accent)]);
        await e.keyboard.type('x');
        expect(e.text, 'a${sign}xb');
      });

      // The first one becomes loose, and the second one waits.
      testEditor('twice, then a letter', 'ab', (e) async {
        await e.place('a');
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(null, [insert(accent), mark(accent)]);
        expect(e.text, 'a$accent${accent}b'); // One still waits.
        expect(e.keyboard.line, e.text);
        await e.keyboard.press(null, [insert(letter)]);
        expect(e.text, 'a$sign${letter}b');
      });

      testEditor('twice, then 2', 'ab', (e) async {
        await e.place('a');
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(null, [insert(accent), mark(accent)]);
        await e.keyboard.press(null, [insert(accent), insert('2')]);
        expect(e.text, 'a$sign${sign}2b');
        expect(e.keyboard.line, e.text);
      });

      testEditor('over a selection in two lines', 'een\ntwee', (e) async {
        await e.place('ee');
        await e.select('n\ntw');
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(null, [insert('${accent}2')]);
        await e.keyboard.type('x');
        expect(e.text, 'ee${sign}2xee');
      });

      testEditor('pasted text stays the same', 'a${accent}b', (e) async {
        await e.paste('$accent$accent');
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(null, [insert('${accent}2')]);
        await e.keyboard.type('x');
        expect(e.text, '$accent$accent${sign}2xa${accent}b');
      });

      testEditor('replaced by a chosen $accent', '', (e) async {
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(null, [insert(accent), insert('2')]);
        await e.place('');
        await e.select(sign);
        await e.keyboard.insertWithoutKey(accent);
        expect(e.text, '${accent}2');
      });

      testEditor('undo and redo', 'een', (e) async {
        await e.place('een');
        await e.keyboard.type('x');
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(null, [insert(accent), insert('2')]);
        await e.pause();
        await e.keyboard.press(null, [mark(accent)]);
        await e.click(0, 0);
        expect(e.text, 'eenx${sign}2$sign');
        await e.undo();
        expect(e.text, 'eenx${sign}2');
        await e.undo();
        expect(e.text, 'een');
        await e.redo();
        await e.redo();
        expect(e.text, 'eenx${sign}2$sign');
      });

      testEditor('an underline stays where it was', 'een fout', (e) async {
        e.underlineWord('fout');
        await e.place('een ');
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(null, [insert('${accent}2')]);
        await e.place('een ${sign}2fo');
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(null, [insert(accent), insert('2')]);
        await e.place('een ${sign}2fo${sign}2ut');
        await e.keyboard.press(null, [mark(accent)]);
        await e.click(0, 0);
        expect(e.drawn, 'een ${sign}2<fo${sign}2ut>$sign');
      });
    });
  });

  // The programmer saw on a real keyboard that the m removed the quote.
  group('R-004, D17, D18: an accent right after ^ or ~,', () {
    // What the user types, and what it gives if that is something else.
    const cases = {
      'x^"m': null,
      'x^"max" b': 'x^"max"b', // A space after an accent only ends it.
      "x^'b": null,
      '^^2': null,
      '~~b': null,
      '~"b': null,
      '~~~x': null,
      '~^x': null,
      "~'e": '~é',
      '~"e': '~ë',
      '^^e': '^ê',
      '~~n': '~ñ',
      '~~~n~"x^^^"e2': '~~ñ~"x^^^ë2',
    };
    cases.forEach((keys, result) {
      for (final oneMessage in [false, true]) {
        final messages = oneMessage ? 'one message' : 'two messages';
        testEditor('$keys, $messages', 'een  acht', (e) async {
          await e.place('een ');
          for (final key in keys.characters) {
            await e.keyboard.typeOnMac(key, oneMessage: oneMessage);
            expect(e.keyboard.line, e.text);
          }
          expect(e.text, 'een ${result ?? keys} acht');
        });
      }

      // The next key goes down before the one in front of it is up.
      testEditor('$keys, fast', '', (e) async {
        await e.keyboard.typeOnMac(keys, fast: true);
        expect(e.text, result ?? keys);
        expect(e.keyboard.line, e.text);
      });
    });

    // Seen on macOS 27.2: also a key of the number pad sends two messages.
    for (final keys in ['x^12', 'x~2', 'x^+1', 'x^-1', 'x^^2', 'x^"2']) {
      for (final fast in [false, true]) {
        testEditor('$keys on the number pad, fast: $fast', '', (e) async {
          await e.keyboard.typeOnMac(keys, fast: fast, numberPad: true);
          expect(e.text, keys);
          await e.keyboard.press(LogicalKeyboardKey.arrowRight);
          await e.keyboard.typeOnMac('y');
          expect(e.text, '${keys}y');
          expect(e.keyboard.line, e.text);
        });
      }
    }

    testEditor('the app draws between two messages of a key', '', (e) async {
      await e.keyboard.typeOnMac('^');
      const key = LogicalKeyboardKey.quote;
      await e.tester.sendKeyDownEvent(key, platform: 'macos');
      await e.keyboard.call([insert('ˆ'), mark('"')], frames: true);
      await e.tester.sendKeyUpEvent(key, platform: 'macos');
      await e.keyboard.typeOnMac('m');
      expect(e.text, '^"m');
    });

    testEditor('holding a key after ^', '', (e) async {
      await e.keyboard.typeOnMac('^');
      const two = LogicalKeyboardKey.numpad2;
      await e.keyboard.pressDown(two, [insert('ˆ'), insert('2')]);
      for (var i = 0; i < 3; i++) {
        await e.tester.pump(const Duration(milliseconds: 400));
        await e.tester.sendKeyRepeatEvent(two, platform: 'macos');
        await e.keyboard.insertWithoutKey('2');
      }
      await e.tester.sendKeyUpEvent(two, platform: 'macos');
      await e.tester.pump();
      expect(e.text, '^2222');
      expect(e.keyboard.line, '^2222');
      await e.undo();
      expect(e.text, '');
    });

    // Keys that never give text. macOS only ends the waiting accent.
    <LogicalKeyboardKey, String>{
      LogicalKeyboardKey.enter: 'x^\n|y',
      LogicalKeyboardKey.numpadEnter: 'x^\n|y',
      LogicalKeyboardKey.tab: 'x^  |y',
      LogicalKeyboardKey.backspace: 'x|y',
      LogicalKeyboardKey.delete: 'x^|',
      LogicalKeyboardKey.home: '|x^y',
      LogicalKeyboardKey.end: 'x^y|',
      LogicalKeyboardKey.arrowRight: 'x^y|',
      LogicalKeyboardKey.escape: 'x^|y',
      LogicalKeyboardKey.f5: 'x^|y',
      LogicalKeyboardKey.pageDown: 'x^|y',
      LogicalKeyboardKey.audioVolumeUp: 'x^|y',
    }.forEach((key, result) {
      testEditor('then ${key.debugName}', 'xy', (e) async {
        await e.place('x');
        await e.keyboard.typeOnMac('^');
        await e.keyboard.press(key, [insert('ˆ')]);
        await e.keyboard.typeOnMac('|');
        expect(e.text, result);
        expect(e.text.split('\n'), contains(e.keyboard.line));
      });
    });

    const enter = LogicalKeyboardKey.enter, left = LogicalKeyboardKey.arrowLeft;
    const backspace = LogicalKeyboardKey.backspace;
    <String, (EditorKeys, String)>{
      'a click': ((e) => e.click(0, 0), '|x^"'),
      'Enter': ((e) => e.keyboard.press(enter, [insert('"')]), 'x^"\n|'),
      'Backspace': ((e) => e.keyboard.press(backspace, [insert('"')]), 'x^|'),
      'an arrow': ((e) => e.keyboard.press(left, [insert('"')]), 'x^|"'),
      'Cmd+arrow': (
        (e) => e.shortcut(left, LogicalKeyboardKey.meta, [insert('"')]),
        '|x^"',
      ),
    }.forEach((name, end) {
      final (keys, result) = end;
      testEditor('then $name', '', (e) async {
        await e.keyboard.typeOnMac('x^"');
        await keys(e);
        await e.keyboard.typeOnMac('|');
        expect(e.text, result);
        expect(result.split('\n'), contains(e.keyboard.line));
      });
    });

    testEditor('then another window', '', (e) async {
      await e.keyboard.typeOnMac('x^"');
      FocusManager.instance.primaryFocus!.unfocus();
      await e.tester.pump();
      expect(e.text, 'x^"');
    });

    testEditor('then Ctrl+T', 'abcd', (e) async {
      await e.place('abc');
      await e.keyboard.typeOnMac('^');
      const control = LogicalKeyboardKey.control;
      await e.shortcut(LogicalKeyboardKey.keyT, control, [insert('ˆ')]);
      expect(e.text, 'abcd^');
    });

    testEditor('then undo and redo', 'een', (e) async {
      await e.place('een');
      await e.keyboard.typeOnMac('x^"');
      const z = LogicalKeyboardKey.keyZ, meta = LogicalKeyboardKey.meta;
      await e.shortcut(z, meta, [insert('"')]);
      expect(e.text, 'een');
      await e.redo();
      expect(e.text, 'eenx^"');
    });
  });

  // In a list, _ is a pause of more than a second. That normally ends a step.
  group('D17, D18: undo and redo never show the accent of macOS,', () {
    for (final (keys, result) in const [
      ('^_2', '^2'),
      ('~_x', '~x'),
      ('^_^_2', '^^2'),
      ('^_"_m', '^"m'),
      ('^_"_e', '^ë'),
      ('^_e', 'ê'),
      ('~_n', 'ñ'),
      ('^2_^_2', '^2^2'),
      ('x_^_^_~_~_x_x', 'x^^~~xx'),
    ]) {
      for (final (oneMessage, numberPad) in [
        (true, false),
        (false, false),
        (false, true),
      ]) {
        final how =
            '${oneMessage ? 'one message' : 'two messages'}'
            '${numberPad ? ', number pad' : ''}';
        testEditor('$keys, $how', 'x', (e) async {
          await e.place('x');
          for (final key in keys.characters) {
            await (key == '_'
                ? e.pause()
                : e.keyboard.typeOnMac(
                    key,
                    oneMessage: oneMessage,
                    numberPad: numberPad,
                  ));
          }
          await e.pause();
          expect(e.text, 'x$result');
          for (var i = 0; i < 9; i++) {
            await e.undo();
            expect(e.text, isNot(matches('[ˆ˜]')), reason: 'undo $i');
          }
          expect(e.text, 'x');
          for (var i = 0; i < 9; i++) {
            await e.redo();
            expect(e.text, isNot(matches('[ˆ˜]')), reason: 'redo $i');
          }
          expect(e.text, 'x$result');
        });
      }
    }

    // The accent and the next key are one step, however long it waited.
    testEditor('one undo takes ^2 back', '', (e) async {
      await e.keyboard.typeOnMac('x');
      await e.pause();
      await e.keyboard.typeOnMac('^');
      await e.pause();
      await e.keyboard.typeOnMac('2');
      await e.undo();
      expect(e.text, 'x');
    });
  });

  // The sign changes when the key goes up. Undo may not give the ˆ back.
  testEditor('D17: undo after holding a key', 'een', (e) async {
    await e.place('een');
    await e.keyboard.press(null, [mark('ˆ')]);
    const two = LogicalKeyboardKey.digit2;
    await e.keyboard.pressDown(two, [insert('ˆ2')]);
    await e.pause();
    await e.tester.sendKeyUpEvent(two, platform: 'macos');
    await e.tester.pump();
    expect(e.text, 'een^2');
    await e.undo();
    expect(e.text, 'een');
    await e.redo();
    expect(e.text, 'een^2');
  });

  // Recorded on macOS 27.2: such a key first inserts the waiting accent, and
  // then gives its own command.
  group('R-004, D9: a key right after a waiting accent,', () {
    testEditor('" then Enter', 'een', (e) async {
      await e.place('een');
      await e.keyboard.press(null, [mark('"')]);
      await e.keyboard.press(LogicalKeyboardKey.enter, [
        insert('"'),
        command('insertNewline:'),
      ]);
      expect(e.text, 'een"\n');
    });

    // Only the accent goes, and not both quotes as in D12.
    for (final quote in ['"', "'", '`']) {
      testEditor('$quote then Backspace, in front of a $quote', 'x${quote}y', (
        e,
      ) async {
        await e.place('x');
        await e.keyboard.press(null, [mark(quote)]);
        await e.keyboard.press(LogicalKeyboardKey.backspace, [
          insert(quote),
          command('deleteBackward:'),
        ]);
        expect(e.text, 'x${quote}y');
        await e.keyboard.type('z');
        expect(e.text, 'xz${quote}y');
      });
    }

    // The first five are from U.S. International, the last two from Dutch.
    for (final accent in ["'", '"', '`', 'ˆ', '˜', '´', '¨']) {
      testEditor('$accent then Backspace or Enter', 'een twee', (e) async {
        await e.place('een');
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(LogicalKeyboardKey.backspace, [
          insert(accent),
          command('deleteBackward:'),
        ]);
        expect(e.text, 'een twee');
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(LogicalKeyboardKey.enter, [
          insert(accent),
          command('insertNewline:'),
        ]);
        final sign = {'ˆ': '^', '˜': '~'}[accent] ?? accent; // D17, D18
        expect(e.text, 'een$sign\n twee');
      });
    }

    /// The x shows where the cursor is afterwards.
    void key(
      LogicalKeyboardKey key,
      String? name, {
      LogicalKeyboardKey? holding,
      required String gives,
    }) {
      final keys = [?holding?.keyLabel, key.keyLabel].join(' + ');
      testEditor("' then $keys", 'nul\neen twee', (e) async {
        await e.place('nul\neen');
        await e.keyboard.press(null, [mark("'")]);
        final calls = [insert("'"), if (name != null) command(name)];
        await (holding == null
            ? e.keyboard.press(key, calls)
            : e.shortcut(key, holding, calls));
        await e.keyboard.type('x');
        expect(e.text, gives);
      });
    }

    const shift = LogicalKeyboardKey.shift, alt = LogicalKeyboardKey.alt;
    const meta = LogicalKeyboardKey.meta;
    key(.tab, 'insertTab:', gives: "nul\neen'  x twee");
    key(.arrowLeft, 'moveLeft:', gives: "nul\neenx' twee");
    key(.arrowRight, 'moveRight:', gives: "nul\neen' xtwee");
    key(.arrowUp, 'moveUp:', gives: "nulx\neen' twee");
    key(.arrowDown, 'moveDown:', gives: "nul\neen' tweex");
    key(.delete, 'deleteForward:', gives: "nul\neen'xtwee");
    key(.arrowLeft, holding: alt, 'moveWordLeft:', gives: "nul\neenx' twee");
    key(
      .arrowLeft,
      holding: shift,
      'moveLeftAndModifySelection:',
      gives: 'nul\neenx twee',
    );
    key(.arrowLeft, holding: meta, null, gives: "nul\nxeen' twee");
    key(.keyZ, holding: meta, null, gives: 'nul\neenx twee');

    // A Japanese keyboard also keeps text waiting, but Enter confirms it there.
    testEditor('Enter that only confirms a word', '', (e) async {
      await e.keyboard.press(null, [mark('か')]);
      await e.keyboard.press(LogicalKeyboardKey.enter, [insert('か')]);
      expect(e.text, 'か');
    });
  });

  group('D10: whole words with accents,', () {
    const loose = 'e\u0301e\u0301n'; // Each accent is a character of its own.
    for (final word in ['één', loose]) {
      final name = word == loose ? 'loose accents' : word;

      testEditor('Option+Backspace, $name', 'zin $word', (e) async {
        await e.place('zin $word');
        await e.shortcut(LogicalKeyboardKey.backspace, LogicalKeyboardKey.alt);
        expect(e.text, 'zin ');
      });

      testEditor('Option+arrow, $name', 'zin $word, x', (e) async {
        await e.place('zin ');
        await e.shortcut(LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.alt);
        await e.keyboard.type('|');
        expect(e.text, 'zin $word|, x');
        await e.keyboard.press(LogicalKeyboardKey.backspace);
        await e.shortcut(LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.alt);
        await e.keyboard.type('|');
        expect(e.text, 'zin |$word, x');
      });

      testEditor('Option+Delete, $name', 'zin $word, x', (e) async {
        await e.place('zin');
        await e.shortcut(LogicalKeyboardKey.delete, LogicalKeyboardKey.alt);
        expect(e.text, 'zin, x');
      });

      testEditor('double click, $name', 'zin $word, x', (e) async {
        await e.doubleClick(0, 5);
        await e.keyboard.type('|');
        expect(e.text, 'zin |, x');
      });

      testEditor('Shift+Option+arrow, $name', 'zin $word, x', (e) async {
        Future<void> extend(LogicalKeyboardKey arrow) async {
          const shift = LogicalKeyboardKey.shift;
          await e.tester.sendKeyDownEvent(shift, platform: 'macos');
          await e.shortcut(arrow, LogicalKeyboardKey.alt);
          await e.tester.sendKeyUpEvent(shift, platform: 'macos');
        }

        await e.place('zin ');
        await extend(LogicalKeyboardKey.arrowRight);
        await e.keyboard.type('|');
        expect(e.text, 'zin |, x');
        await e.undo();
        await e.place('zin $word');
        await extend(LogicalKeyboardKey.arrowLeft);
        await e.keyboard.type('|');
        expect(e.text, 'zin |, x');
      });
    }

    // Three spaces at the end of the first line, and an emoji of five units.
    const lines = 'één   \nx \u{1F469}\u200D\u{1F393} één';
    testEditor('from line to line, past an emoji', lines, (e) async {
      Future<String> press(LogicalKeyboardKey arrow) async {
        await e.shortcut(arrow, LogicalKeyboardKey.alt);
        await e.keyboard.type('|');
        final text = e.text;
        await e.undo();
        return text;
      }

      await e.place('');
      for (final stop in [
        'één|',
        'één   |',
        'x|',
        '\u{1F393} |',
        '\u{1F393} één|',
      ]) {
        expect(await press(LogicalKeyboardKey.arrowRight), contains(stop));
      }
      for (final stop in ['|één', 'x| ', '|x', '|één   ', '|één   ']) {
        expect(await press(LogicalKeyboardKey.arrowLeft), contains(stop));
      }
    });
  });

  testEditor('D12: Delete in front of two spaces', 'x  y', (e) async {
    await e.place('x');
    await e.keyboard.press(LogicalKeyboardKey.delete);
    expect(e.text, 'xy');
  });

  // The rules of re_editor: it removes an empty pair, or an indent of 2 spaces.
  group('D12: Backspace,', () {
    // The | is the cursor.
    const cases = {
      'x(|)y': 'xy',
      'x"|"y': 'xy',
      'x(| )y': 'x )y',
      'x(|a)y': 'xa)y',
      'x"| "y': 'x "y',
      'x[|]y': 'xy',
      'x{|}y': 'xy',
      "x'|'y": 'xy',
      'x`|`y': 'xy',
      'x(|\n)y': 'x\n)y',
      '    |y': '  y',
    };
    cases.forEach((before, after) {
      final name = before.replaceAll('\n', '⏎');
      testEditor(name, before.replaceFirst('|', ''), (e) async {
        await e.place(before.split('|').first);
        await e.keyboard.press(LogicalKeyboardKey.backspace);
        expect(e.text, after);
      });
    });
  });

  testEditor('D11: the font of the editor', '', (e) async {
    expect(e.font, 'Menlo');
  });

  testEditor('R-005: one word is underlined', 'een fout woord', (e) async {
    e.controller.underline(const TextRange(start: 4, end: 8));
    await e.tester.pump();
    expect(e.drawn, 'een <fout> woord');
  });

  testEditor('R-005: the line is really on the screen', 'een fout woord', (
    e,
  ) async {
    expect(await e.redColumns(), isEmpty);
    e.underlineWord('fout');
    await e.tester.pump();
    final red = await e.redColumns();
    // Every letter of the test font is exactly as wide as it is high.
    final size = e.fontSize;
    expect(red.last - red.first, closeTo('fout'.length * size, 1));
    expect(red.first, closeTo('een '.length * size + e.textLeft, 1));
  });

  testEditor('R-005: two words in one line', 'een fout woord', (e) async {
    e.controller.underline(const TextRange(start: 9, end: 14));
    e.controller.underline(const TextRange(start: 0, end: 3));
    await e.tester.pump();
    expect(e.drawn, '<een> fout <woord>');
  });

  /// D4: every edit starts with `fout` underlined in `een fout woord`.
  void edit(
    String what,
    Future<void> Function(EditorTester e) keys, {
    required String gives,
  }) {
    testEditor('R-005, D4: $what', 'een fout woord', (e) async {
      e.controller.underline(const TextRange(start: 4, end: 8));
      await keys(e);
      expect(e.drawn, gives);
    });
  }

  edit('typing in front of the word', (e) async {
    await e.place('een');
    await e.keyboard.type(' x');
  }, gives: 'een x <fout> woord');

  edit('typing the first letter of the word again', (e) async {
    await e.place('een ');
    await e.keyboard.type('f');
  }, gives: 'een f<fout> woord');

  edit('typing inside the word', (e) async {
    await e.place('een fo');
    await e.keyboard.type('xy');
  }, gives: 'een <foxyut> woord');

  edit('typing the last letter of the word again', (e) async {
    await e.place('een fout');
    await e.keyboard.type('t');
  }, gives: 'een <fout>t woord');

  edit('typing behind the word', (e) async {
    await e.place('een fout');
    await e.keyboard.type('en');
  }, gives: 'een <fout>en woord');

  edit('Enter in front of the word', (e) async {
    await e.place('een ');
    await e.keyboard.press(LogicalKeyboardKey.enter);
  }, gives: 'een \n<fout> woord');

  edit('Backspace joins two lines again', (e) async {
    await e.place('een ');
    await e.keyboard.press(LogicalKeyboardKey.enter);
    await e.keyboard.press(LogicalKeyboardKey.backspace);
  }, gives: 'een <fout> woord');

  edit('Enter inside the word', (e) async {
    await e.place('een fo');
    await e.keyboard.press(LogicalKeyboardKey.enter);
    await e.keyboard.type('x');
  }, gives: 'een <fo>\n<xut> woord');

  edit('an accent at the start and the end of the word', (e) async {
    await e.place('een ');
    await e.keyboard.press(null, [mark("'")]);
    await e.keyboard.press(null, [insert('é')]);
    await e.place('een éfout');
    await e.keyboard.press(null, [mark("'")]);
    await e.keyboard.press(null, [insert('é')]);
  }, gives: 'een é<fout>é woord');

  edit('an accent inside the word', (e) async {
    await e.place('een fo');
    await e.keyboard.press(null, [mark("'")]);
    await e.keyboard.press(null, [insert('é')]);
  }, gives: 'een <foéut> woord');

  edit('deleting the word', (e) async {
    await e.place('een fout');
    for (var i = 0; i < 4; i++) {
      await e.keyboard.press(LogicalKeyboardKey.backspace);
    }
    await e.keyboard.type('nieuw');
  }, gives: 'een nieuw woord');

  testEditor('R-005, D4: undo to before the underline', '', (e) async {
    await e.keyboard.type('fout');
    await e.keyboard.press(LogicalKeyboardKey.enter);
    e.controller.underline(const TextRange(start: 0, end: 4));
    await e.undo();
    expect(e.drawn, '<fout>');
  });

  edit('typing over the word', (e) async {
    await e.place('een ');
    await e.select('fout');
    await e.keyboard.type('g');
  }, gives: 'een g woord');

  edit('replacing the end of the word and what follows', (e) async {
    await e.place('een fo');
    await e.select('ut wo');
    await e.keyboard.type('x');
  }, gives: 'een <fo>xord');

  edit('replacing the first and the last letter of the word', (e) async {
    await e.place('een ');
    await e.select('f');
    await e.keyboard.type('b');
    await e.place('een bou');
    await e.select('t');
    await e.keyboard.type('w');
  }, gives: 'een b<ou>w woord');

  edit('replacing the start of the word and what is before it', (e) async {
    await e.place('ee');
    await e.select('n fo');
    await e.keyboard.type('x');
  }, gives: 'eex<ut> woord');

  group('D8: undo per pause,', () {
    testEditor('also after moving the cursor', '', (e) async {
      await e.keyboard.type('een');
      await e.pause();
      await e.keyboard.type(' twee');
      await e.undo();
      expect(e.text, 'een');
      await e.keyboard.press(LogicalKeyboardKey.arrowLeft);
      await e.redo();
      expect(e.text, 'een twee');
    });

    testEditor('a short pause does not count', '', (e) async {
      await e.keyboard.type('een');
      await e.tester.pump(const Duration(milliseconds: 900));
      await e.keyboard.type(' twee');
      await e.tester.pump(const Duration(milliseconds: 900));
      await e.keyboard.type(' drie');
      await e.undo();
      expect(e.text, '');
    });

    testEditor('a short pause around an accent does not count', '', (e) async {
      const short = Duration(milliseconds: 900);
      await e.keyboard.type('caf');
      await e.tester.pump(short);
      await e.keyboard.press(null, [mark("'")]);
      await e.tester.pump(short);
      await e.keyboard.press(null, [insert('é')]);
      expect(e.text, 'café');
      await e.undo();
      expect(e.text, '');
    });

    testEditor('typing elsewhere is a step of its own', 'a b', (e) async {
      await e.place('a');
      await e.keyboard.type('x');
      await e.keyboard.press(LogicalKeyboardKey.arrowRight);
      await e.keyboard.type('y');
      await e.undo();
      expect(e.text, 'ax b');
    });

    testEditor('a pause between an accent and its letter', '', (e) async {
      await e.keyboard.press(null, [mark("'")]);
      await e.pause();
      await e.keyboard.press(null, [insert('é')]);
      await e.undo();
      expect(e.text, '');
    });

    // The accent joins the lines, so for re_editor its letter is in another line.
    for (final (accent, calls, result) in <(String, List<MacCall>, String)>[
      ("'", [insert('é')], 'eeéee'),
      ('ˆ', [insert('ˆ'), insert('2')], 'ee^2ee'),
    ]) {
      testEditor('$result over a selection in two lines', 'een\ntwee', (
        e,
      ) async {
        await e.place('ee');
        await e.select('n\ntw');
        await e.keyboard.press(null, [mark(accent)]);
        await e.keyboard.press(null, calls);
        expect(e.text, result);
        await e.undo();
        expect(e.text, 'een\ntwee');
        await e.redo();
        expect(e.text, result);
      });
    }

    // macOS shows a list of letters while the user holds the s, and does not
    // repeat the key. A choice with the mouse comes without a key.
    testEditor('a letter chosen from a list, long after ^', '', (e) async {
      await e.keyboard.press(null, [mark('ˆ')]);
      const key = LogicalKeyboardKey.keyS;
      await e.keyboard.pressDown(key, [insert('ˆ'), insert('s')]);
      await e.pause();
      await e.keyboard.call([replace(1, 'ß')]);
      await e.tester.sendKeyUpEvent(key, platform: 'macos');
      await e.tester.pump();
      expect(e.text, '^ß');
      await e.undo();
      expect(e.text, '');
    });

    testEditor('typing right after redo', '', (e) async {
      await e.keyboard.type('a');
      await e.undo();
      await e.redo();
      await e.keyboard.type('b');
      await e.undo();
      expect(e.text, 'a');
    });

    testEditor('typing, pasting, typing', '', (e) async {
      await e.keyboard.type('a');
      await e.paste('een');
      await e.keyboard.type('x');
      await e.undo();
      expect(e.text, 'aeen');
    });

    testEditor('undo, click, undo', '', (e) async {
      await e.keyboard.type('een');
      await e.pause();
      await e.keyboard.type(' twee');
      await e.undo();
      await e.click(0, 1);
      await e.undo();
      expect(e.text, '');
    });

    testEditor('a restored quote does not wait for a letter', '', (e) async {
      await e.keyboard.press(null, [mark('"')]);
      await e.keyboard.press(LogicalKeyboardKey.space, [insert('"')]);
      await e.keyboard.press(LogicalKeyboardKey.enter);
      await e.undo();
      await e.undo();
      await e.redo();
      await e.keyboard.type('a');
      expect(e.text, '"a');
    });

    testEditor('holding Backspace is one step', 'een twee', (e) async {
      await e.place('een twee');
      for (var i = 0; i < 4; i++) {
        await e.keyboard.press(LogicalKeyboardKey.backspace);
      }
      await e.keyboard.type('x');
      await e.undo();
      expect(e.text, 'een ');
      await e.undo();
      expect(e.text, 'een twee');
    });

    testEditor('holding Delete is one step', 'een twee', (e) async {
      await e.place('een');
      await e.keyboard.type('x');
      for (var i = 0; i < 4; i++) {
        await e.keyboard.press(LogicalKeyboardKey.delete);
      }
      expect(e.text, 'eenxe');
      await e.undo();
      expect(e.text, 'eenx twee');
    });

    testEditor('every other edit is one step', 'een twee', (e) async {
      final texts = [e.text];
      Future<void> step(Future<void> edit) async {
        await edit;
        texts.add(e.text);
      }

      await e.place('een');
      await step(e.keyboard.type(' x'));
      await step(e.keyboard.press(LogicalKeyboardKey.enter));
      await step(e.paste('drie\nvier'));
      await step(
        e.shortcut(LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.alt),
      );
      await step(e.keyboard.press(LogicalKeyboardKey.enter));
      await e.select(' t');
      await step(e.keyboard.press(LogicalKeyboardKey.backspace));
      await step(e.keyboard.type('yz'));
      expect(texts.toSet(), hasLength(8));

      for (final text in texts.reversed.skip(1)) {
        await e.undo();
        expect(e.text, text);
      }
      await e.undo();
      expect(e.text, texts.first);
      for (final text in texts.skip(1)) {
        await e.redo();
        expect(e.text, text);
      }
      await e.redo();
      expect(e.text, texts.last);
    });

    testEditor('typing after undo drops redo', '', (e) async {
      await e.keyboard.type('a');
      await e.undo();
      await e.keyboard.type('b');
      await e.redo();
      expect(e.text, 'b');
      await e.undo();
      expect(e.text, '');
    });

    testEditor('redo puts the cursor behind the change', 'een', (e) async {
      await e.place('een');
      await e.keyboard.type('x');
      await e.undo();
      await e.place('');
      await e.redo();
      await e.keyboard.type('y');
      expect(e.text, 'eenxy');
    });

    // The user selects and types on within a second of the last letter.
    const shift = LogicalKeyboardKey.shift, meta = LogicalKeyboardKey.meta;
    const left = LogicalKeyboardKey.arrowLeft;
    for (final (name, holding, kept) in [
      ('a selected word', LogicalKeyboardKey.alt, 'zes '),
      ('a selected line', meta, ''),
    ]) {
      for (final (typed, calls) in [
        ('nuttig', [for (final letter in 'nuttig'.split('')) insert(letter)]),
        ('é', [mark("'"), insert('é')]),
      ]) {
        testEditor('$typed over $name', '', (e) async {
          await e.keyboard.type('zes vissers');
          await e.tester.sendKeyDownEvent(shift, platform: 'macos');
          await e.shortcut(left, holding);
          await e.tester.sendKeyUpEvent(shift, platform: 'macos');
          for (final call in calls) {
            await e.keyboard.press(null, [call]);
          }
          expect(e.text, '$kept$typed');
          await e.undo();
          expect(e.text, 'zes vissers');
          await e.undo();
          expect(e.text, '');
        });
      }
    }

    testEditor('typing over everything', '', (e) async {
      await e.keyboard.type('zes');
      await e.shortcut(LogicalKeyboardKey.keyA, meta);
      await e.keyboard.type('x');
      await e.undo();
      expect(e.text, 'zes');
    });

    testEditor('typing over two lines is one step', 'een\ntwee', (e) async {
      await e.place('ee');
      await e.select('n\ntw');
      await e.keyboard.type('xyz');
      expect(e.text, 'eexyzee');
      await e.undo();
      expect(e.text, 'een\ntwee');
    });

    testEditor('Backspace at the start, then pasting', 'a', (e) async {
      await e.place('a');
      await e.keyboard.press(LogicalKeyboardKey.backspace);
      await e.keyboard.press(LogicalKeyboardKey.backspace); // Nothing left.
      await e.paste('x');
      await e.undo();
      expect(e.text, '');
      await e.undo();
      expect(e.text, 'a');
    });

    testEditor('pasting the same text keeps redo', 'een', (e) async {
      await e.place('een');
      await e.keyboard.type('x');
      await e.undo();
      await e.shortcut(LogicalKeyboardKey.keyA, meta);
      await e.paste('een');
      await e.redo();
      expect(e.text, 'eenx');
    });
  });

  testEditor('R-005, D4: moving text that replaced the word', 'fout', (
    e,
  ) async {
    e.underlineWord('fout');
    await e.place('');
    await e.select('fout');
    await e.paste('a\nb');
    await e.shortcut(LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.alt);
    expect(e.drawn, 'b\na');
  });

  group('R-005,', () {
    const student = '\u{1F469}\u200D\u{1F393}'; // One emoji of five units.

    testEditor('D5: emoji in front', 'x $student café #fout y', (e) async {
      e.underlineWord('fout');
      expect(e.drawn, 'x $student café #<fout> y');
      await e.place('x $student');
      await e.keyboard.type('é');
      expect(e.drawn, 'x $student\u00E9 café #<fout> y');
      await e.place('x $student');
      await e.keyboard.press(LogicalKeyboardKey.backspace);
      expect(e.drawn, 'x é café #<fout> y');
    });

    testEditor('D5: emoji in an earlier line', '$student\nfout', (e) async {
      e.underlineWord('fout');
      await e.place('');
      await e.keyboard.type('é');
      expect(e.drawn, 'é$student\n<fout>');
    });

    // The accent is a character of its own here, behind the e.
    testEditor('D6: Backspace removes a letter with its accent', '', (e) async {
      await e.paste('cafe\u0301');
      expect(e.text, 'cafe\u0301');
      await e.keyboard.press(LogicalKeyboardKey.backspace);
      expect(e.text, 'caf');
    });

    testEditor('D6: an accent is pasted behind the word', 'cafe x', (e) async {
      e.underlineWord('cafe');
      await e.place('cafe');
      await e.paste('\u0301');
      expect(e.drawn, '<cafe\u0301> x');
    });

    const unusual = 'een\u000Btwee\u2028drie\r\nvier\n#fout';
    const returned = 'een\u000Btwee\u2028drie\nvier\n#fout';

    testEditor('D7: unusual line breaks in a file', unusual, (e) async {
      e.underlineWord('fout');
      expect(e.drawn, returned.replaceFirst('fout', '<fout>'));
      expect(e.text, returned);
    });

    testEditor('D7: unusual line breaks are pasted', 'een fout', (e) async {
      e.underlineWord('fout');
      await e.place('een ');
      await e.paste('$unusual ');
      expect(e.drawn, 'een $returned <fout>');
    });
  });
  group('the cursor never stands inside a letter,', () {
    const loose = 'e\u0301';
    for (final letter in ['\u{1F600}', loose]) {
      final name = letter == loose ? 'loose accent' : 'emoji';

      for (final key in [LogicalKeyboardKey.keyX, LogicalKeyboardKey.keyD]) {
        testEditor('Cmd+${key.keyLabel}, $name', 'abc\nab${letter}x', (
          e,
        ) async {
          await e.place('abc');
          await e.shortcut(key, LogicalKeyboardKey.meta);
          await e.keyboard.type('Z');
          expect(e.text, 'ab${letter}Zx');
          await e.keyboard.press(LogicalKeyboardKey.backspace);
          await e.keyboard.press(LogicalKeyboardKey.backspace);
          expect(e.text, 'abx');
        });
      }

      // The line below moves up, and the cursor lands in the middle of a letter.
      for (final key in [LogicalKeyboardKey.keyX, LogicalKeyboardKey.keyD]) {
        testEditor(
          'undo, Cmd+${key.keyLabel}, undo, $name',
          'koffie\ncaf$letter x',
          (e) async {
            await e.place('koff');
            await e.keyboard.type('x');
            await e.undo();
            await e.shortcut(key, LogicalKeyboardKey.meta);
            expect(e.text, 'caf$letter x');
            await e.undo();
            expect(e.text, 'koffie\ncaf$letter x');
            await e.redo();
            expect(e.text, 'caf$letter x');
          },
        );
      }

      const up = LogicalKeyboardKey.arrowUp;
      const down = LogicalKeyboardKey.arrowDown;
      const alt = LogicalKeyboardKey.alt, tab = LogicalKeyboardKey.tab;

      // The cursor stands behind the letter, and has to stay there.
      final commands = <String, EditorKeys>{
        'moving the line up': (e) => e.shortcut(up, alt),
        'moving the line down': (e) => e.shortcut(down, alt),
        'Tab at the start and undo': (e) async {
          await e.keyboard.press(tab);
          await e.undo();
        },
        'Shift+Tab': (e) => e.shortcut(tab, LogicalKeyboardKey.shift),
        'Backspace and undo': (e) async {
          await e.keyboard.press(LogicalKeyboardKey.backspace);
          await e.undo();
        },
      };
      commands.forEach((command, press) {
        testEditor('$command, $name', 'abc\n  a${letter}x\nabc', (e) async {
          await e.place('abc\n  a$letter');
          await press(e);
          await e.keyboard.type('|');
          expect(e.text, contains('a$letter|x'));
        });
      });

      for (final (key, front) in [(up, 'ab${letter}x\n'), (down, '')]) {
        final text = '${front}abcdef${key == down ? '\nab${letter}x' : ''}';
        testEditor('${key.keyLabel}, $name', text, (e) async {
          for (var column = 0; column <= 6; column++) {
            await e.place('${front}abcdef'.substring(0, front.length + column));
            await e.keyboard.press(key);
            await e.keyboard.type('|');
            expect(e.text, contains(letter), reason: 'from column $column');
            await e.undo();
            expect(e.text, text);
          }
        });
      }
    }
  });
  testEditor('D16: a click while an accent waits', 'een\ntwee', (e) async {
    await e.place('een');
    await e.keyboard.press(null, [mark('"')]);
    await e.click(1, 2);
    expect(e.text, 'een"\ntwee');
    await e.keyboard.type('x');
    expect(e.text, 'een"\ntwxee');
  });
  testEditor('D8: a step that changes no text', 'a\n\n\nb', (e) async {
    await e.place('a\n\n');
    await e.shortcut(LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.alt);
    await e.keyboard.press(LogicalKeyboardKey.arrowRight);
    await e.keyboard.type('x');
    final typed = e.text;
    await e.undo();
    await e.undo();
    expect(e.text, 'a\n\n\nb');
    await e.keyboard.press(LogicalKeyboardKey.arrowLeft);
    await e.redo();
    await e.redo();
    expect(e.text, typed);
  });
  group('at the edge of a line or the text,', () {
    const backspace = LogicalKeyboardKey.backspace;
    const delete = LogicalKeyboardKey.delete, alt = LogicalKeyboardKey.alt;

    /// The | is the cursor.
    void key(String name, String before, String after, EditorKeys press) {
      testEditor(name, before.replaceFirst('|', ''), (e) async {
        await e.place(before.split('|').first);
        await press(e);
        await e.keyboard.type('|');
        expect(e.text, after);
      });
    }

    key('Delete joins two lines', 'a|\nb', 'a|b', (e) async {
      await e.keyboard.press(delete);
    });
    key('Option+Backspace joins two lines', 'a\n|één', 'a|één', (e) async {
      await e.shortcut(backspace, alt);
    });
    key('Option+Delete joins two lines', 'één|\nb', 'één|b', (e) async {
      await e.shortcut(delete, alt);
    });
    key('nothing left to delete', '|', '|', (e) async {
      await e.shortcut(delete, alt);
      await e.shortcut(backspace, alt);
      await e.keyboard.press(delete);
      await e.keyboard.press(backspace);
    });
    key('Option+arrow at both ends', 'één|', '|één', (e) async {
      await e.shortcut(LogicalKeyboardKey.arrowRight, alt);
      await e.shortcut(LogicalKeyboardKey.arrowLeft, alt);
      await e.shortcut(LogicalKeyboardKey.arrowLeft, alt);
    });
    for (final (name, holding) in [('', null), ('Option+', alt)]) {
      for (final erase in [backspace, delete]) {
        key('$name${erase.keyLabel} with a selection', 'x|yz één', 'x| één', (
          e,
        ) async {
          await e.select('yz');
          await (holding == null
              ? e.keyboard.press(erase)
              : e.shortcut(erase, holding));
        });
      }
    }
  });

  group('D16: the mouse while an accent waits,', () {
    testEditor('dragging selects', 'een\ntwee', (e) async {
      await e.place('een');
      await e.keyboard.press(null, [mark("'")]);
      final mouse = await e.tester.startGesture(
        e.at(1, 1),
        kind: PointerDeviceKind.mouse,
      );
      await mouse.moveTo(e.at(1, 2));
      await mouse.moveTo(e.at(1, 3));
      await mouse.up();
      await e.tester.pump(const Duration(milliseconds: 500));
      await e.keyboard.type('x');
      expect(e.text, "een'\ntxe");
    });

    testEditor('Shift+click selects', 'een\ntwee', (e) async {
      await e.place('een\n');
      await e.keyboard.press(null, [mark("'")]);
      const shift = LogicalKeyboardKey.shift;
      await e.tester.sendKeyDownEvent(shift, platform: 'macos');
      await e.click(1, 3);
      await e.tester.sendKeyUpEvent(shift, platform: 'macos');
      await e.keyboard.type('x');
      expect(e.text, "een\n'xee");
    });
  });
  testEditor('D8: swapping equal lines is no step of undo', '\n\n', (e) async {
    await e.place('\n\n');
    await e.keyboard.type('x');
    await e.place('\n');
    await e.shortcut(LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.alt);
    await e.undo();
    expect(e.text, '\n\n');
  });
  group('D13: Backspace between two quotes,', () {
    const cases = {
      '"a"|"b"': '"ab"',
      '"a" ""|"b"': '"a" "b"',
      '"a" "|"': '"a" ',
      '""|""': '""',
      '"a\n"|"': '"a\n',
    };
    cases.forEach((before, after) {
      final name = before.replaceAll('\n', '⏎');
      testEditor(name, before.replaceFirst('|', ''), (e) async {
        await e.place(before.split('|').first);
        await e.keyboard.press(LogicalKeyboardKey.backspace);
        expect(e.text, after);
      });
    });
  });
  // The same as macOS 27.2 does in its own text fields.
  group('D14: an apostrophe in a word,', () {
    const alt = LogicalKeyboardKey.alt;

    /// The first | is the cursor. Then where it stops: to the right, and back.
    void stops(String text, List<String> right, List<String> left) {
      testEditor(text, text.replaceFirst('|', ''), (e) async {
        await e.place(text.split('|').first);
        Future<void> check(LogicalKeyboardKey arrow, String stop) async {
          await e.shortcut(arrow, alt);
          await e.keyboard.type('|');
          expect(e.text, stop);
          await e.undo();
        }

        for (final stop in right) {
          await check(LogicalKeyboardKey.arrowRight, stop);
        }
        for (final stop in left) {
          await check(LogicalKeyboardKey.arrowLeft, stop);
        }
      });
    }

    stops("|foto's x", ["foto's| x"], ["|foto's x"]);
    stops('|foto’s x', ['foto’s| x'], ['|foto’s x']);
    stops("fo|to's x", ["foto's| x"], ["|foto's x"]);
    stops("foto|'s x", ["foto's| x"], ["|foto's x"]);
    stops("|rock'n'roll", ["rock'n'roll|"], ["|rock'n'roll"]);
    stops("'s avonds|", [], ["'s |avonds", "'|s avonds"]);
    stops("'|tekst' x", ["'tekst|' x"], ["'|tekst' x"]);
    stops("a''b|", [], ["a''|b", "a|''b"]);

    for (final (key, before, after) in [
      (LogicalKeyboardKey.backspace, "zie foto's|", 'zie '),
      (LogicalKeyboardKey.backspace, "zie 's|", "zie '"),
      (LogicalKeyboardKey.delete, 'zie| foto’s x', 'zie x'),
    ]) {
      testEditor(
        'Option+${key.keyLabel}: $before',
        before.replaceFirst('|', ''),
        (e) async {
          await e.place(before.split('|').first);
          await e.shortcut(key, alt);
          expect(e.text, after);
        },
      );
    }

    for (final (before, after) in [
      ("zie foto's x", 'zie | x'),
      ('zie foto’s x', 'zie | x'),
      ("de 'tekst' x", "de '|' x"),
      ('de ‘tekst’ x', 'de ‘|’ x'),
      ("om 's avonds", "om '| avonds"),
    ]) {
      testEditor('double click: $before', before, (e) async {
        await e.doubleClick(0, before.startsWith('om') ? 4 : 5);
        await e.keyboard.type('|');
        expect(e.text, after);
      });
    }
  });
  group('D15: undo and redo', () {
    final text = [for (var i = 0; i < 200; i++) 'line $i'].join('\n');

    testEditor('scroll to a change out of sight', text, (e) async {
      await e.place('line 0');
      await e.keyboard.type('x');
      e.scroll.jumpTo(e.scroll.maxScrollExtent);
      await e.tester.pump();
      expect(e.drawn, isNot(contains('line 0')));
      await e.undo();
      await e.tester.pumpAndSettle();
      expect(e.drawn, contains('line 0\n'));
      e.scroll.jumpTo(e.scroll.maxScrollExtent);
      await e.tester.pump();
      await e.redo();
      await e.tester.pumpAndSettle();
      expect(e.drawn, contains('line 0x\n'));
    });

    testEditor('scroll back after a click far away', text, (e) async {
      Future<void> clickAtEnd() async {
        e.scroll.jumpTo(e.scroll.maxScrollExtent);
        await e.tester.pump();
        await e.tester.tapAt(const Offset(200, 300));
        await e.pause();
        expect(e.drawn, isNot(contains('line 0')));
      }

      await e.place('line 0');
      await e.keyboard.type('x');
      await clickAtEnd();
      await e.undo();
      await e.tester.pumpAndSettle();
      expect(e.drawn, contains('line 0\n'));
      await clickAtEnd();
      await e.redo();
      await e.tester.pumpAndSettle();
      expect(e.drawn, contains('line 0x\n'));
      await e.keyboard.type('y');
      expect(e.text, startsWith('line 0xy\n'));
    });

    for (final edited in [false, true]) {
      testEditor('do nothing if nothing is left, edited: $edited', text, (
        e,
      ) async {
        if (edited) {
          await e.keyboard.type('x');
          await e.undo();
        }
        e.scroll.jumpTo(e.scroll.maxScrollExtent);
        await e.tester.pump();
        await e.tester.tapAt(const Offset(200, 300));
        await e.pause();
        final before = e.scroll.pixels;
        await e.undo();
        await e.tester.pumpAndSettle();
        expect(e.scroll.pixels, before);
        if (!edited) await e.redo();
        await e.keyboard.type('|');
        expect(e.text.indexOf('|'), greaterThan(text.length ~/ 2));
      });
    }

    testEditor('do not move the text if the change is visible', text, (
      e,
    ) async {
      await e.place('line 0\nline 1\nline 2');
      await e.keyboard.type('x');
      e.scroll.jumpTo(e.fontSize);
      await e.tester.pump();
      final before = e.scroll.pixels;
      await e.undo();
      await e.tester.pumpAndSettle();
      expect(e.scroll.pixels, before);
      await e.redo();
      await e.tester.pumpAndSettle();
      expect(e.scroll.pixels, before);
    });
  });
}
