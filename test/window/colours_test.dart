import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'window_tester.dart';

void main() {
  testWindow('R-018: a light window on a light computer', (window) async {
    await window.expectDark(false);
  });

  testWindow('R-018: a dark window on a dark computer', dark: true, (
    window,
  ) async {
    await window.expectDark(true);
    setComputer(window.tester, dark: false);
    await window.expectDark(false);
  });

  testWindow('R-016: the user chooses light or dark in the menu', (
    window,
  ) async {
    const light = 'Light', dark = 'Dark', computer = 'Follow system settings';
    Future<void> choose(String name, {required String before}) async {
      await window.click(window.button('Settings'));
      window.expectCheckedInMenu(['English', before]);
      await window.click(find.text(name));
    }

    await choose(dark, before: computer);
    await window.expectDark(true);
    await choose(light, before: dark);
    await window.expectDark(false);

    // From now on the computer decides nothing, until the user wants that.
    setComputer(window.tester, dark: true);
    await window.expectDark(false);
    await choose(computer, before: light);
    await window.expectDark(true);
  });

  group('R-017: every text has enough contrast in', () {
    for (final dark in const [false, true]) {
      testWindow(dark ? 'dark' : 'light', dark: dark, (window) async {
        await window.answer();
        await window.expectReadableEditor();
        await window.type('a');
        await window.answer(errors: ['an error', '2'], hints: ['try b']);
        await window.wait(milliseconds: 1000);
        expect(find.text('and 1 more'), findsOneWidget);
        await window.expectReadable();
        await window.press(LogicalKeyboardKey.keyA, LogicalKeyboardKey.meta);
        await window.expectReadableEditor();

        await window.click(window.button('Settings'));
        await window.expectReadable();
        await window.click(find.text('About TypstWriter'));
        expect(find.text('Close').hitTestable(), findsOneWidget);
        await window.expectReadable();
      });
    }
  });
}
