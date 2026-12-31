import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:typst_writer/window/app.dart';

import 'window_tester.dart';

void main() {
  const english = {
    'TypstWriter': [
      'About TypstWriter',
      '-',
      'Settings… ⌘,',
      '-',
      'Hide TypstWriter ⌘H',
      'Hide Others ⌥⌘H',
      'Show All',
      '-',
      'Quit TypstWriter ⌘Q',
    ],
    'Edit': [
      'Undo ⌘Z',
      'Redo ⇧⌘Z',
      '-',
      'Cut ⌘X',
      'Copy ⌘C',
      'Paste ⌘V',
      'Select All ⌘A',
    ],
    'Window': ['Minimise ⌘M', 'Zoom'],
  };
  const dutch = {
    'TypstWriter': [
      'Over TypstWriter',
      '-',
      'Instellingen… ⌘,',
      '-',
      'Verberg TypstWriter ⌘H',
      'Verberg andere ⌥⌘H',
      'Toon alles',
      '-',
      'Stop TypstWriter ⌘Q',
    ],
    'Wijzig': [
      'Herstel ⌘Z',
      'Opnieuw ⇧⌘Z',
      '-',
      'Knip ⌘X',
      'Kopieer ⌘C',
      'Plak ⌘V',
      'Selecteer alles ⌘A',
    ],
    'Venster': ['Minimaliseer ⌘M', 'Zoom'],
  };

  testWindow('R-015: the menu bar of the Mac follows the language', (
    window,
  ) async {
    expect(window.menuBar, english);
    await window.click(window.button('Settings'));
    await window.click(find.text('Nederlands'));
    expect(window.menuBar, dutch);
  });

  testWindow('R-004: the Edit menu works in the editor', (window) async {
    await window.type('ab');
    await window.chooseInMenuBar('Undo');
    expect(window.text, 'start');
    await window.chooseInMenuBar('Redo');
    expect(window.text, 'abstart');

    await window.chooseInMenuBar('Select All');
    await window.chooseInMenuBar('Copy');
    expect(window.clipboard, 'abstart');
    expect(window.text, 'abstart');
    window.clipboard = '';
    await window.chooseInMenuBar('Cut');
    expect(window.clipboard, 'abstart');
    expect(window.text, '');
    await window.chooseInMenuBar('Paste');
    await window.chooseInMenuBar('Paste');
    expect(window.text, 'abstartabstart');

    // An accent that waits for its letter becomes an ordinary quote.
    await window.keyboard.typeOnMac("'");
    await window.chooseInMenuBar('Paste');
    expect(window.text, "abstartabstart'abstart");
  });

  group('R-004: an accent that waits for its letter ends with', () {
    // The text after the command and then an e, which must not become é.
    for (final (name, text) in const [
      ('Cut', 'e'),
      ('Copy', "'estart"),
      ('Paste', "'estart"),
      ('Undo', 'estart'),
      ('Redo', "'estart"),
      ('Select All', 'e'),
    ]) {
      testWindow(name, (window) async {
        await window.type('');
        await window.keyboard.typeOnMac("'");
        await window.chooseInMenuBar(name);
        await window.keyboard.typeOnMac('e');
        expect(window.text, text);
      });
    }
  });

  testWindow('the Edit menu does nothing in the dialog', (window) async {
    await window.type('a');
    await window.click(window.button('Settings'));
    await window.click(find.text('About TypstWriter'));
    for (final name in ['Undo', 'Select All', 'Cut', 'Paste']) {
      await window.chooseInMenuBar(name);
    }
    expect(window.text, 'astart');
  });

  testWindow('macOS does what belongs to the whole app', (window) async {
    for (final name in [
      'Hide TypstWriter',
      'Hide Others',
      'Show All',
      'Minimise',
      'Zoom',
      'Quit TypstWriter',
    ]) {
      await window.chooseInMenuBar(name);
    }
    expect(window.macCommands, [
      'hide:',
      'hideOtherApplications:',
      'unhideAllApplications:',
      'performMiniaturize:',
      'performZoom:',
      'terminate:',
    ]);
  });

  testWindow('the menu bar opens the dialog about the app once', (
    window,
  ) async {
    await window.chooseInMenuBar('About TypstWriter');
    await window.wait(milliseconds: 1000);
    await window.chooseInMenuBar('About TypstWriter');
    await window.wait(milliseconds: 1000);
    expect(find.byType(M3EDialog), findsOneWidget);
  });

  testWindow('the dialog about the app replaces an open menu', (window) async {
    await window.type('a');
    await window.click(window.button('Settings'));
    await window.chooseInMenuBar('About TypstWriter');
    await window.waitFrames(60);
    expect(find.text('Dark'), findsNothing, reason: 'the menu');

    await window.click(find.text('Close'));
    expect(find.byType(M3EDialog), findsNothing);
    await window.keyboard.type('b');
    expect(window.text, 'abstart');
  });

  group('R-014: Settings… in the menu bar', () {
    const command = LogicalKeyboardKey.metaLeft;
    const comma = LogicalKeyboardKey.comma;
    final menu = find.text('Dark');

    testWindow('opens the menu of the gear, and Esc goes back to the text', (
      window,
    ) async {
      await window.type('a');
      await window.chooseInMenuBar('Settings…');
      await window.waitFrames(60);
      expect(menu, findsOneWidget);
      await window.press(LogicalKeyboardKey.escape);
      await window.waitFrames(60);
      expect(menu, findsNothing);
      await window.keyboard.type('b');
      expect(window.text, 'abstart');
    });

    // macOS only gives the keys to the menu bar if the app does not use them.
    testWindow('and its keys open the menu once', (window) async {
      await window.type('a');
      await window.press(comma, command);
      await window.chooseInMenuBar('Settings…');
      await window.waitFrames(60);
      await window.chooseInMenuBar('Settings…');
      await window.press(comma, command);
      await window.waitFrames(60);
      expect(menu, findsOneWidget);
      await window.press(LogicalKeyboardKey.escape);
      await window.waitFrames(60);
      expect(menu, findsNothing);
      expect(window.text, 'astart');
    });

    testWindow('does nothing over the dialog', (window) async {
      await window.chooseInMenuBar('About TypstWriter');
      await window.waitFrames(60);
      await window.chooseInMenuBar('Settings…');
      await window.waitFrames(60);
      expect(menu, findsNothing);
      expect(find.byType(M3EDialog), findsOneWidget);
    });

    testWindow('ends an accent that waits for its letter', (window) async {
      await window.type('');
      await window.keyboard.typeOnMac("'");
      await window.chooseInMenuBar('Settings…');
      await window.waitFrames(60);
      await window.press(LogicalKeyboardKey.escape);
      await window.waitFrames(60);
      await window.keyboard.typeOnMac('e');
      expect(window.text, "'estart");
    });

    testWindow('works with a minimised window', (window) async {
      final view = window.tester.view;
      final normal = view.physicalSize;
      view.physicalSize = Size.zero;
      await window.waitFrames(10);
      await window.chooseInMenuBar('Settings…');
      await window.waitFrames(60);
      view.physicalSize = normal;
      await window.waitFrames(10);
      expect(menu, findsOneWidget);
      await window.click(menu);
      await window.expectDark(true);
    });
  });

  testWindow('R-004: the keys and accents work with the menu bar', (
    window,
  ) async {
    const command = LogicalKeyboardKey.meta;
    await window.type('ab');
    await window.press(LogicalKeyboardKey.keyZ, command);
    expect(window.text, 'start');
    await window.press(LogicalKeyboardKey.keyA, command);
    await window.press(LogicalKeyboardKey.keyC, command);
    expect(window.clipboard, 'start');
    await window.press(LogicalKeyboardKey.keyV, command);
    await window.press(LogicalKeyboardKey.keyV, command);
    expect(window.text, 'startstart');
    await window.keyboard.typeOnMac("'e");
    expect(window.text, 'startstarté');
  });

  testWidgets(
    'no menu bar on Windows and Linux',
    (tester) async {
      final messages = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.menu,
        (call) async {
          messages.add(call);
          return null;
        },
      );
      await tester.pumpWidget(const WindowApp(child: SizedBox()));
      await tester.pump();
      expect(messages, isEmpty);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.windows,
      TargetPlatform.linux,
    }),
  );
}
