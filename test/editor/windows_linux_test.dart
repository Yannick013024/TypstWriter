import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_tester.dart';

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
}

const windowsAndLinux = {TargetPlatform.windows, TargetPlatform.linux};
