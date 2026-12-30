import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_tester.dart';
import 'mac_keyboard.dart';

void main() {
  const control = LogicalKeyboardKey.control;

  testEditor('D10: Ctrl+arrow jumps over a word with accents', 'zin één, x', (
    e,
  ) async {
    await e.place('zin ');
    await e.shortcut(LogicalKeyboardKey.arrowRight, control);
    await e.keyboard.type('|');
    expect(e.text, 'zin één|, x');
    await e.undo();
    await e.shortcut(LogicalKeyboardKey.arrowLeft, control);
    await e.keyboard.type('|');
    expect(e.text, 'zin |één, x');
  }, on: windowsAndLinux);

  testEditor('D10: Ctrl+Shift+arrow selects a word', 'zin één, x', (e) async {
    Future<void> select(LogicalKeyboardKey arrow) async {
      await e.tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await e.shortcut(arrow, control);
      await e.tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
    }

    await e.place('zin ');
    await select(LogicalKeyboardKey.arrowRight);
    await e.keyboard.type('|');
    expect(e.text, 'zin |, x');
    await e.undo();
    await e.place('zin één');
    await select(LogicalKeyboardKey.arrowLeft);
    await e.keyboard.type('|');
    expect(e.text, 'zin |, x');
  }, on: windowsAndLinux);

  testEditor('D10: Ctrl+Backspace and Ctrl+Delete', 'een één, x', (e) async {
    await e.place('een één');
    await e.shortcut(LogicalKeyboardKey.backspace, control);
    expect(e.text, 'een , x');
    await e.undo();
    await e.place('een');
    await e.shortcut(LogicalKeyboardKey.delete, control);
    expect(e.text, 'een, x');
  }, on: windowsAndLinux);

  // Not every system puts the accent in the text first, as macOS does. If the
  // system already removed it, Backspace must not remove a letter as well.
  testEditor('D9: the system removes the accent itself', 'een', (e) async {
    await e.place('een');
    await e.keyboard.press(null, [mark("'")]);
    await e.keyboard.press(LogicalKeyboardKey.backspace, [insert('')]);
    expect(e.text, 'een');
  }, on: windowsAndLinux);

  testEditor('D11: the font of the editor', '', (e) async {
    final onWindows = defaultTargetPlatform == TargetPlatform.windows;
    expect(e.font, onWindows ? 'Consolas' : 'DejaVu Sans Mono');
  }, on: windowsAndLinux);
  testEditor("D9: a removed accent in front of the same quote", "x'y", (
    e,
  ) async {
    await e.place('x');
    await e.keyboard.press(null, [mark("'")]);
    await e.keyboard.press(LogicalKeyboardKey.backspace, [insert('')]);
    expect(e.text, "x'y");
  }, on: windowsAndLinux);
  // Linux can end the waiting first, and then insert the accent for good.
  testEditor('D9: an accent that is removed and inserted again', '', (e) async {
    await e.keyboard.press(null, [mark('"')]);
    await e.keyboard.press(LogicalKeyboardKey.enter, [insert(''), insert('"')]);
    expect(e.text, '"\n');
  }, on: windowsAndLinux);
  testEditor('D10: Home and End stay in the line', 'x\n  een\ny', (e) async {
    await e.place('x\n  ee');
    await e.keyboard.press(LogicalKeyboardKey.end);
    await e.keyboard.type('>');
    await e.keyboard.press(LogicalKeyboardKey.home);
    await e.keyboard.type('<');
    expect(e.text, 'x\n  <een>\ny');
  }, on: windowsAndLinux);
  testEditor("D14: Ctrl with foto's", "zie foto's x", (e) async {
    await e.place('zie ');
    await e.shortcut(LogicalKeyboardKey.arrowRight, control);
    await e.shortcut(LogicalKeyboardKey.backspace, control);
    expect(e.text, 'zie  x');
  }, on: windowsAndLinux);
  testEditor('D8: undo after an accent that was removed', '', (e) async {
    await e.keyboard.type('een');
    await e.pause();
    await e.keyboard.press(null, [mark("'")]);
    await e.keyboard.press(LogicalKeyboardKey.backspace, [insert('')]);
    expect(e.text, 'een');
    await e.undo();
    expect(e.text, '');
    await e.keyboard.press(null, [mark("'")]);
    await e.keyboard.press(LogicalKeyboardKey.backspace, [insert('')]);
    await e.keyboard.type('x');
    await e.undo();
    expect(e.text, '');
  }, on: windowsAndLinux);
  for (final (name, go) in <(String, EditorKeys)>[
    ('after a click', (e) => e.click(0, 5)),
    (
      'after a click and End',
      (e) async {
        await e.click(0, 2);
        await e.keyboard.press(LogicalKeyboardKey.end);
      },
    ),
    (
      'after a click and an arrow',
      (e) async {
        await e.click(0, 4);
        await e.keyboard.press(LogicalKeyboardKey.arrowRight);
      },
    ),
  ]) {
    testEditor('D8: undo of a removed accent $name', '', (e) async {
      await e.keyboard.type('een x');
      await e.pause();
      await go(e);
      await e.keyboard.press(null, [mark("'")]);
      await e.keyboard.press(LogicalKeyboardKey.backspace, [insert('')]);
      expect(e.text, 'een x');
      await e.undo();
      expect(e.text, '');
    }, on: windowsAndLinux);
  }
  // Only macOS sends these look-alikes for ^ and ~. Here the text is what the
  // system says.
  for (final (accent, next) in [('ˆ', '2'), ('˜', 'x')]) {
    testEditor('D17, D18: $accent stays $accent', '', (e) async {
      await e.keyboard.press(null, [mark(accent)]);
      await e.keyboard.press(null, [insert('$accent$next')]);
      await e.keyboard.type('y');
      expect(e.text, '$accent${next}y');
    }, on: windowsAndLinux);

    testEditor('D17, D18: $accent, then a click', 'een', (e) async {
      await e.keyboard.press(null, [mark(accent)]);
      await e.click(0, 3);
      expect(e.text, '${accent}een');
    }, on: windowsAndLinux);
  }
}

const windowsAndLinux = {TargetPlatform.windows, TargetPlatform.linux};
