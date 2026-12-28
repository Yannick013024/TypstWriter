import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/editor/editor.dart';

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
        expect(e.text, 'een$accent\n twee');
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
        final corner = e.tester.getTopLeft(find.byType(EditorView));
        final place = corner + Offset(e.textLeft + 5.5 * e.fontSize, 10);
        await e.tester.tapAt(place, kind: PointerDeviceKind.mouse);
        await e.tester.pump(const Duration(milliseconds: 50));
        await e.tester.tapAt(place, kind: PointerDeviceKind.mouse);
        await e.tester.pump(const Duration(milliseconds: 500));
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

  edit('undo after deleting the word', (e) async {
    await e.place('een ');
    await e.select('fout');
    await e.keyboard.press(LogicalKeyboardKey.backspace);
    await e.undo();
  }, gives: 'een <fout> woord');

  edit('undo after deleting a part of the word, then redo', (e) async {
    await e.place('een fo');
    await e.select('ut w');
    await e.keyboard.press(LogicalKeyboardKey.backspace);
    expect(e.drawn, 'een <fo>oord');
    await e.undo();
    expect(e.drawn, 'een <fout> woord');
    await e.redo();
  }, gives: 'een <fo>oord');

  testEditor('R-005, D4: undo to before the underline', '', (e) async {
    await e.keyboard.type('fout');
    await e.keyboard.press(LogicalKeyboardKey.enter);
    e.controller.underline(const TextRange(start: 0, end: 4));
    await e.undo();
    expect(e.drawn, '<fout>');
  });

  edit('moving the line up', (e) async {
    await e.place('een ');
    await e.keyboard.press(LogicalKeyboardKey.enter);
    await e.shortcut(LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.alt);
  }, gives: '<fout> woord\neen ');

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

  edit('replacing the end of the word by the same letter', (e) async {
    await e.place('een fo');
    await e.select('ut wo');
    await e.keyboard.type('u');
  }, gives: 'een <fo>uord');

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
}

/// The editor on a simulated Mac, on every system that runs the tests.
void testEditor(
  String name,
  String text,
  Future<void> Function(EditorTester editor) test,
) {
  testWidgets(name, (tester) async {
    final editor = EditorTester(tester, EditorController(text: text));
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        debugShowCheckedModeBanner: false,
        builder: (context, _) => EditorView(controller: editor.controller),
      ),
    );
    await tester.pump();
    await test(editor);

    // The cursor of re_editor keeps blinking until the editor is gone.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    editor.controller.dispose();
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}

class EditorTester {
  EditorTester(this.tester, this.controller) : keyboard = MacKeyboard(tester);

  final WidgetTester tester;
  final EditorController controller;
  final MacKeyboard keyboard;

  String get text => controller.text;

  /// The part of re_editor that draws. Its class is private, but the lines that
  /// it draws are not.
  dynamic get _field => tester.allRenderObjects.firstWhere(
    (object) => object.runtimeType.toString() == '_CodeFieldRender',
  );

  double get fontSize => _field.textStyle.fontSize as double;
  double get textLeft => _field.paddingLeft as double;

  /// The places from left to right that contain the red of an underline.
  Future<List<double>> redColumns() async {
    final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    final area = Offset.zero & tester.view.physicalSize;
    final (width, pixels) = (await tester.runAsync(() async {
      final image = await layer.toImage(area);
      return (image.width, (await image.toByteData())!);
    }))!;
    final columns = <int>{};
    for (var i = 0; i < pixels.lengthInBytes; i += 4) {
      // The letters of the test font cover most of the line, so it is dark red.
      final red = pixels.getUint8(i) - 10;
      if (red > pixels.getUint8(i + 1) && red > pixels.getUint8(i + 2)) {
        columns.add(i ~/ 4 % width);
      }
    }
    final scale = tester.view.devicePixelRatio;
    return [for (final column in columns) column / scale]..sort();
  }

  void underlineWord(String word) {
    final start = text.indexOf(word);
    controller.underline(TextRange(start: start, end: start + word.length));
  }

  /// Pastes [text] from a clipboard that only exists in the test.
  Future<void> paste(String text) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async =>
          call.method == 'Clipboard.getData' ? {'text': text} : null,
    );
    await shortcut(LogicalKeyboardKey.keyV, LogicalKeyboardKey.meta);
    await tester.pump();
  }

  /// The text on the screen, with the underlined parts between < and >.
  String get drawn {
    final lines = <String>[];
    for (final dynamic line in _field.displayParagraphs) {
      final drawn = StringBuffer();
      final span = line.paragraph.span as TextSpan;
      span.visitChildren((piece) {
        final underlined =
            piece.style?.decoration == TextDecoration.underline &&
            piece != span;
        final text = (piece as TextSpan).text ?? '';
        drawn.write(underlined ? '<$text>' : text);
        return true;
      });
      lines.add('$drawn');
    }
    return lines.join('\n');
  }

  /// Puts the cursor behind [before], with the keyboard: to the start of the
  /// text, then to the right. Every letter needs one key press.
  Future<void> place(String before) async {
    await shortcut(LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.meta);
    for (final _ in before.characters) {
      await keyboard.press(LogicalKeyboardKey.arrowRight);
    }
  }

  /// Selects [text], which stands behind the cursor.
  Future<void> select(String text) async {
    for (final _ in text.characters) {
      await shortcut(LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.shift);
    }
  }

  /// Longer than the pause that starts a new undo step. No real waiting.
  Future<void> pause() => tester.pump(const Duration(milliseconds: 1100));

  Future<void> undo() =>
      shortcut(LogicalKeyboardKey.keyZ, LogicalKeyboardKey.meta);

  Future<void> redo() async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shift, platform: 'macos');
    await shortcut(LogicalKeyboardKey.keyZ, LogicalKeyboardKey.meta);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shift, platform: 'macos');
  }

  Future<void> shortcut(
    LogicalKeyboardKey key,
    LogicalKeyboardKey holding, [
    List<MacCall> calls = const [],
  ]) async {
    await tester.sendKeyDownEvent(holding, platform: 'macos');
    await keyboard.press(key, calls);
    await tester.sendKeyUpEvent(holding, platform: 'macos');
  }
}
