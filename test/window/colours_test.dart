import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:typst_writer/editor/editor.dart';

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
      window.expectCheckedInMenu([
        'English',
        before,
        "Computer's accent colour",
      ]);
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

  for (final dark in const [false, true]) {
    testWindow(
      'R-017: the editor is readable after a switch to '
      '${dark ? 'dark' : 'light'}',
      dark: !dark,
      (window) async {
        await window.expectReadableEditor();
        setComputer(window.tester, dark: dark);
        await window.wait(milliseconds: 1000);
        await window.expectReadableEditor();
      },
    );
  }

  testWindow(
    'the text stays in its place at a switch',
    // Lines that do not fit, so that re_editor cannot calculate their place.
    text: '${'word ' * 40}\n' * 300,
    (window) async {
      final editor = find.byType(EditorView);
      final scroll = window.tester
          .stateList<ScrollableState>(
            find.descendant(of: editor, matching: find.byType(Scrollable)),
          )
          .first
          .position;
      for (var i = 0; i < 40; i++) {
        scroll.jumpTo(scroll.pixels + 200);
        await window.tester.pump();
      }
      final before = scroll.pixels;
      expect(before, greaterThan(1000));
      setComputer(window.tester, dark: true);
      await window.wait(milliseconds: 1000);
      await window.wait(milliseconds: 1000);
      expect(scroll.pixels, before);
    },
  );

  const green = Color(0xFF34C759);
  bool isGreen(Color colour) =>
      HSVColor.fromColor(colour).hue > 85 &&
      HSVColor.fromColor(colour).hue < 165 &&
      HSVColor.fromColor(colour).saturation > 0.1;

  for (final dark in const [false, true]) {
    testWindow(
      'R-128: green buttons on a ${dark ? 'dark' : 'light'}, green computer',
      dark: dark,
      accent: green,
      (window) async {
        final gear = window.button('Settings');
        await window.wait(milliseconds: 1000);
        expect(await window.colourOf(gear), predicate(isGreen));
        await window.click(gear);
        await window.click(find.text('About TypstWriter'));
        final close = find.byType(M3EButton);
        expect(await window.colourOf(close), predicate(isGreen));
      },
    );
  }

  for (final dark in const [false, true]) {
    testWindow(
      'R-128: grey buttons on a ${dark ? 'dark' : 'light'} computer with '
      'graphite',
      dark: dark,
      accent: const Color(0xFF989898),
      (window) async {
        final isGrey = predicate(
          (Color colour) => HSVColor.fromColor(colour).saturation < 0.2,
          'is grey',
        );
        final gear = window.button('Settings');
        await window.wait(milliseconds: 1000);
        expect(await window.colourOf(gear), isGrey);
        await window.click(gear);
        await window.click(find.text('About TypstWriter'));
        expect(await window.colourOf(find.byType(M3EButton)), isGrey);
      },
    );
  }

  testWindow("R-128: the app's own colour instead of the accent colour", (
    window,
  ) async {
    const name = "Computer's accent colour";
    final gear = window.button('Settings');
    final own = await window.colourOf(gear);
    expect(own, isNot(predicate(isGreen)));

    // The user chooses green in the settings of the computer.
    setComputer(window.tester, dark: false, accent: green);
    await window.leaveAndComeBack();
    expect(await window.colourOf(gear), predicate(isGreen));

    await window.click(gear);
    window.expectCheckedInMenu(['English', 'Follow system settings', name]);
    await window.click(find.text(name));
    expect(await window.colourOf(gear), own);
    await window.leaveAndComeBack();
    expect(await window.colourOf(gear), own);

    await window.click(gear);
    window.expectCheckedInMenu(['English', 'Follow system settings']);
    await window.click(find.text(name));
    expect(await window.colourOf(gear), predicate(isGreen));
  });

  group('R-017: every text has enough contrast in', () {
    // The accent colours that macOS offers.
    const accents = {
      'our own colour': null,
      'blue': Color(0xFF007AFF),
      'purple': Color(0xFFA550A7),
      'pink': Color(0xFFF74F9E),
      'red': Color(0xFFFF5257),
      'orange': Color(0xFFF7821B),
      'yellow': Color(0xFFFFC600),
      'green': Color(0xFF62BA46),
      'graphite': Color(0xFF989898),
    };
    for (final MapEntry(key: name, value: accent) in accents.entries) {
      for (final dark in const [false, true]) {
        final mode = dark ? 'dark' : 'light';
        testWindow('$name, $mode', dark: dark, accent: accent, (window) async {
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
    }
  });
}
