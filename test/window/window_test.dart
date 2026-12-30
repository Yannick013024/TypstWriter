import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:typst_writer/editor/editor.dart';

import 'window_tester.dart';

void main() {
  testWindow('R-014: a toolbar over the whole width, at the top', (
    window,
  ) async {
    final toolbar = find.byType(M3EToolbar);
    final place = window.tester.getRect(toolbar);
    expect(place.topLeft, Offset.zero);
    expect(place.width, 1000);
    expect(
      find.descendant(of: toolbar, matching: find.text('TypstWriter')),
      findsOneWidget,
    );
    final notice = window.tester.getRect(find.textContaining('Nothing is'));
    expect(notice.top, greaterThan(place.bottom));
  });

  testWindow('R-014: the button at the right opens a menu', (window) async {
    expect(find.text('About TypstWriter'), findsNothing);
    await window.click(window.button('Settings'));
    expect(find.text('About TypstWriter'), findsOneWidget);

    final button = window.tester.getRect(window.button('Settings'));
    final item = window.tester.getRect(find.text('About TypstWriter'));
    expect(button.right, inInclusiveRange(950, 1000));
    expect(item.top, greaterThan(button.bottom));
    expect(item.right, lessThan(1000));

    // A click next to the menu closes it, and does nothing else.
    await window.clickAt(const Offset(20, 300));
    expect(find.text('About TypstWriter'), findsNothing);
  });

  group('R-014: the whole menu is visible, without a text cut off, in', () {
    for (final language in const [Locale('en'), Locale('nl')]) {
      // The size of the text in the settings of the computer.
      for (final textSize in const [1.0, 1.3, 1.5, 2.0]) {
        testWindow(
          '$language, texts x $textSize',
          languages: [language],
          roboto: true,
          (window) async {
            final computer = window.tester.platformDispatcher;
            computer.textScaleFactorTestValue = textSize;
            addTearDown(computer.clearTextScaleFactorTestValue);
            window.tester.view.physicalSize = const Size(1280, 900);
            await window.wait(milliseconds: 100);

            await window.click(find.byType(M3EIconButton));
            final lines = find.descendant(
              of: find.byWidgetPredicate((widget) => widget is M3EMenuPopup),
              matching: find.byType(RichText),
            );
            expect(lines, findsAtLeast(8));
            expect(lines.hitTestable(), findsExactly(lines.evaluate().length));
            for (final line in lines.evaluate()) {
              final text = line.renderObject! as RenderParagraph;
              final reason = text.text.toPlainText();
              expect(text.didExceedMaxLines, false, reason: reason);
              // All of the text has its own place, also the lower part of a g.
              expect(
                text.size.height,
                greaterThanOrEqualTo(
                  text.getMaxIntrinsicHeight(text.size.width),
                ),
                reason: reason,
              );
            }
          },
        );
      }
    }
  });

  for (final textSize in const [1.0, 2.0]) {
    testWindow(
      'texts x $textSize: the menu fits in the smallest window',
      roboto: true,
      (window) async {
        final computer = window.tester.platformDispatcher;
        computer.textScaleFactorTestValue = textSize;
        addTearDown(computer.clearTextScaleFactorTestValue);
        window.tester.view.physicalSize = const Size(400, 300);
        await window.wait(milliseconds: 100);

        await window.click(window.button('Settings'));
        final last = find.text('About TypstWriter');
        await window.tester.ensureVisible(last);
        await window.wait(milliseconds: 1000);
        final place = window.tester.getRect(last);
        expect(place.left, greaterThan(0));
        expect(place.right, lessThan(400));
        expect(place.bottom, lessThan(300));
        await window.click(last);
        expect(find.byType(M3EDialog), findsOneWidget);
      },
    );
  }

  group('R-014: the dialog about the app closes with', () {
    <String, Future<void> Function(WindowTester)>{
      'its button': (window) => window.tester.tap(find.text('Close')),
      'Esc': (window) => window.keyboard.press(LogicalKeyboardKey.escape),
      'a click next to it': (window) =>
          window.tester.tapAt(const Offset(20, 300)),
    }.forEach((name, close) {
      testWindow(name, (window) async {
        await window.type('a');
        await window.click(window.button('Settings'));
        await window.click(find.text('About TypstWriter'));
        final dialog = find.byType(M3EDialog);
        for (final text in [
          'About TypstWriter',
          'A Typst editor for papers. '
              'Free software under the Apache 2.0 licence.',
        ]) {
          expect(
            find.descendant(of: dialog, matching: find.text(text)),
            findsOneWidget,
          );
        }
        expect(window.tester.getCenter(dialog), const Offset(500, 300));

        // Typing works at once, also while the dialog still fades away.
        await close(window);
        await window.tester.pump();
        await window.type('b');
        expect(window.text, 'abstart');
        await window.wait(milliseconds: 1000);
        expect(dialog, findsNothing);
      });
    });
  });

  group('the keyboard is back in the editor at once after', () {
    <String, Future<void> Function(WindowTester)>{
      'a click next to the menu': (window) =>
          window.tester.tapAt(const Offset(20, 300)),
      'Esc': (window) => window.keyboard.press(LogicalKeyboardKey.escape),
    }.forEach((name, close) {
      testWindow(name, (window) async {
        await window.type('a');
        await window.click(window.button('Settings'));
        await window.type('x');
        expect(window.text, 'astart', reason: 'the menu has the keyboard');

        // Without waiting until the menu has faded away.
        await close(window);
        await window.tester.pump();
        await window.type('b');
        expect(window.text, 'abstart');
        await window.wait(milliseconds: 1000);
        await window.type('c');
        expect(window.text, 'abcstart');

        // An accent that waits for its letter becomes an ordinary quote.
        await window.keyboard.typeOnMac("'");
        await window.click(window.button('Settings'));
        await close(window);
        await window.tester.pump();
        await window.keyboard.typeOnMac('e');
        expect(window.text, "abc'estart");
      });
    });
  });

  for (final (platform, held) in const [
    (TargetPlatform.macOS, LogicalKeyboardKey.metaLeft),
    (TargetPlatform.windows, LogicalKeyboardKey.controlLeft),
    (TargetPlatform.linux, LogicalKeyboardKey.controlLeft),
  ]) {
    group('R-014: the menu with only the keyboard,', () {
      const comma = LogicalKeyboardKey.comma;
      final menu = find.text('Dark');

      testWindow('from the editor and back', platform: platform, (
        window,
      ) async {
        final editor = window.tester.getTopLeft(find.byType(EditorView));
        await window.tester.tapAt(editor + const Offset(2, 12));
        await window.tester.pump();
        await window.press(comma, held);
        await window.waitFrames(60);
        expect(menu, findsOneWidget);

        // From English over Nederlands and Light to Dark.
        for (var i = 0; i < 3; i++) {
          await window.press(LogicalKeyboardKey.arrowDown);
        }
        await window.press(LogicalKeyboardKey.enter);
        await window.waitFrames(60);
        expect(menu, findsNothing);
        await window.expectDark(true);

        // The same keys again do nothing while the menu is open.
        await window.press(comma, held);
        await window.press(comma, held);
        await window.waitFrames(60);
        expect(menu, findsOneWidget);
        await window.press(LogicalKeyboardKey.escape);
        await window.waitFrames(60);
        expect(menu, findsNothing);
        expect(window.text, 'start');

        // The editor has the keyboard again, and Tab still indents there.
        await window.press(LogicalKeyboardKey.tab);
        expect(window.text, '  start');
      });

      testWindow('before a click in the window', platform: platform, (
        window,
      ) async {
        await window.press(comma, held);
        await window.waitFrames(60);
        expect(menu, findsOneWidget);
      });

      testWindow('not over the dialog', platform: platform, (window) async {
        await window.click(window.button('Settings'));
        await window.click(find.text('About TypstWriter'));
        await window.press(comma, held);
        await window.waitFrames(60);
        expect(menu, findsNothing);
        expect(find.byType(M3EDialog), findsOneWidget);
      });

      testWindow('Enter closes the dialog', platform: platform, (window) async {
        await window.click(window.button('Settings'));
        await window.click(find.text('About TypstWriter'));
        await window.press(LogicalKeyboardKey.enter);
        await window.waitFrames(60);
        expect(find.byType(M3EDialog), findsNothing);
        expect(window.text, 'start');
      });
    });
  }

  // Two clicks can come before the app draws again.
  group('a quick second click leaves no invisible menu, after', () {
    for (final frames in const [0, 1, 2, 3, 12]) {
      testWindow('$frames frames on the button', (window) async {
        await window.type('a');
        final button = window.tester.getCenter(window.button('Settings'));
        await window.tester.tapAt(button);
        await window.waitFrames(frames);
        await window.tester.tapAt(button);
        await window.waitFrames(60);

        // At 0 frames the menu is still open.
        await window.tester.tapAt(const Offset(20, 300));
        await window.waitFrames(60);
        expect(find.text('About TypstWriter'), findsNothing);
        await window.keyboard.type('b');
        expect(window.text, contains('b'));
      });

      testWindow('$frames frames next to the menu', (window) async {
        await window.type('a');
        await window.tester.tap(window.button('Settings'));
        await window.waitFrames(frames);
        await window.tester.tapAt(const Offset(700, 580));
        await window.waitFrames(60);

        await window.tester.tapAt(const Offset(700, 580));
        await window.waitFrames(60);
        expect(find.text('About TypstWriter'), findsNothing);
        await window.keyboard.type('b');
        expect(window.text, 'abstart');
      });

      testWindow('$frames frames on a line of the menu', (window) async {
        await window.type('a');
        await window.click(window.button('Settings'));
        final line = window.tester.getCenter(find.text('Dark'));
        await window.tester.tapAt(line);
        await window.waitFrames(frames);
        await window.tester.tapAt(line);
        await window.waitFrames(60);

        await window.expectDark(true);
        await window.keyboard.type('b');
        expect(window.text, 'abstart');
      });
    }
  });

  // The second one must not close the window itself, with all the text in it.
  group('two commands before the app draws again: in the menu,', () {
    Finder dark() => find.text('Dark');
    final esc = LogicalKeyboardKey.escape;
    <String, Future<void> Function(WindowTester)>{
      'a screen reader twice': (window) async {
        window.pressByScreenReader(dark());
        window.pressByScreenReader(dark());
      },
      'a click and a screen reader': (window) async {
        final line = window.tester.getCenter(dark());
        await window.tester.tapAt(line);
        window.pressByScreenReader(dark());
      },
      'Esc and a screen reader': (window) async {
        await window.tester.sendKeyEvent(esc, platform: 'macos');
        window.pressByScreenReader(dark());
      },
      'a screen reader and Esc': (window) async {
        window.pressByScreenReader(dark());
        await window.tester.sendKeyEvent(esc, platform: 'macos');
      },
      'a click next to it and a screen reader': (window) async {
        await window.tester.tapAt(const Offset(20, 300));
        window.pressByScreenReader(dark());
      },
    }.forEach((name, commands) {
      testWindow(name, (window) async {
        await window.type('a');
        await window.click(window.button('Settings'));
        await commands(window);
        await window.waitFrames(60);
        await _expectSameEditor(window);
      });
    });
  });

  group('two commands before the app draws again: in the dialog,', () {
    Finder close() => find.text('Close');
    final esc = LogicalKeyboardKey.escape;
    <String, Future<void> Function(WindowTester)>{
      'a screen reader twice': (window) async {
        window.pressByScreenReader(close());
        window.pressByScreenReader(close());
      },
      'Esc and a screen reader': (window) async {
        await window.tester.sendKeyEvent(esc, platform: 'macos');
        window.pressByScreenReader(close());
      },
      'a screen reader and Esc': (window) async {
        window.pressByScreenReader(close());
        await window.tester.sendKeyEvent(esc, platform: 'macos');
      },
      'a click next to it and a screen reader': (window) async {
        await window.tester.tapAt(const Offset(20, 300));
        window.pressByScreenReader(close());
      },
    }.forEach((name, commands) {
      testWindow(name, (window) async {
        await window.type('a');
        await window.click(window.button('Settings'));
        await window.click(find.text('About TypstWriter'));
        await commands(window);
        await window.waitFrames(60);
        await _expectSameEditor(window);
      });
    });
  });

  testWindow('a screen reader twice on the gear opens one menu', (
    window,
  ) async {
    await window.type('a');
    final gear = find.byIcon(M3EIcons.settings);
    window.pressByScreenReader(gear);
    window.pressByScreenReader(gear);
    await window.waitFrames(60);
    expect(find.text('Dark'), findsOneWidget);
    await window.keyboard.press(LogicalKeyboardKey.escape);
    await window.waitFrames(60);
    await _expectSameEditor(window);
  });

  // A second press is for the editor, as a line break.
  for (final opened in const ['menu', 'dialog']) {
    for (final frames in const [0, 1, 5]) {
      testWindow('Enter twice and a held Enter in the $opened, $frames frames '
          'apart, close only that', (window) async {
        const enter = LogicalKeyboardKey.enter;
        await window.type('a');
        for (final held in const [false, true]) {
          await window.click(window.button('Settings'));
          if (opened == 'dialog') {
            await window.click(find.text('About TypstWriter'));
          }
          await window.tester.sendKeyDownEvent(enter, platform: 'macos');
          for (var i = 0; i < 10 && held; i++) {
            await window.waitFrames(frames);
            await window.tester.sendKeyRepeatEvent(enter, platform: 'macos');
          }
          await window.tester.sendKeyUpEvent(enter, platform: 'macos');
          await window.waitFrames(frames);
          if (!held) await window.tester.sendKeyEvent(enter, platform: 'macos');
          await window.waitFrames(60);
          expect(find.byType(EditorView), findsOneWidget);
          expect(find.text('Dark'), findsNothing);
          expect(find.byType(M3EDialog), findsNothing);
          // From the first round, without held.
          expect(window.text, 'a\nstart');
        }
      });
    }
  }

  group('R-014: a key that closed something does nothing more while held:', () {
    const keys = {
      'Enter': LogicalKeyboardKey.enter,
      'the numeric Enter': LogicalKeyboardKey.numpadEnter,
      'Space': LogicalKeyboardKey.space,
    };
    for (final MapEntry(key: name, value: key) in keys.entries) {
      for (final part in const ['the menu', 'the dialog', 'About']) {
        testWindow('$name in $part', (window) async {
          await window.type('a');
          await window.click(window.button('Settings'));
          if (part == 'the dialog') {
            await window.click(find.text('About TypstWriter'));
          }
          // About is the last line. From there, up goes to it.
          if (part == 'About') await window.press(LogicalKeyboardKey.arrowUp);

          await window.tester.sendKeyDownEvent(key, platform: 'macos');
          for (var i = 0; i < 20; i++) {
            // Handled: macOS does not make text from it either.
            expect(
              await window.tester.sendKeyRepeatEvent(key, platform: 'macos'),
              true,
            );
            await window.waitFrames(5);
          }
          await window.tester.sendKeyUpEvent(key, platform: 'macos');
          await window.waitFrames(60);
          expect(window.text, 'astart');
          expect(find.text('Dark'), findsNothing);
          expect(
            find.byType(M3EDialog),
            part == 'About' ? findsOneWidget : findsNothing,
          );
          if (part == 'About') await window.press(LogicalKeyboardKey.enter);
          await window.waitFrames(60);

          // The next press is a normal one, also if it is held.
          const enter = LogicalKeyboardKey.enter;
          await window.tester.sendKeyDownEvent(enter, platform: 'macos');
          await window.tester.sendKeyRepeatEvent(enter, platform: 'macos');
          await window.tester.sendKeyUpEvent(enter, platform: 'macos');
          expect(window.text, 'a\n\nstart');
        });
      }
    }

    testWindow('until the app comes back', platform: TargetPlatform.linux, (
      window,
    ) async {
      const enter = LogicalKeyboardKey.enter;
      await window.type('a');
      await window.click(window.button('Settings'));
      await window.tester.sendKeyDownEvent(enter, platform: 'linux');
      await window.waitFrames(60);
      // The release goes to the other program. Linux then calls the next press a
      // repeat.
      await window.leaveAndComeBack();
      await window.tester.sendKeyRepeatEvent(enter, platform: 'linux');
      expect(window.text, 'a\nstart');
      await window.tester.sendKeyUpEvent(enter, platform: 'linux');
    });
  });

  testWindow('an open menu survives a minimised window', (window) async {
    await window.type('a');
    await window.click(window.button('Settings'));
    final view = window.tester.view;
    final normal = view.physicalSize;
    view.physicalSize = Size.zero;
    await window.waitFrames(10);
    view.physicalSize = normal;
    await window.waitFrames(10);

    expect(find.text('About TypstWriter'), findsOneWidget);
    await window.keyboard.press(LogicalKeyboardKey.escape);
    await window.waitFrames(60);
    expect(find.text('About TypstWriter'), findsNothing);
    await window.keyboard.type('b');
    expect(window.text, 'abstart');
  });

  // Windows says 0 x 0 when the user minimises the window.
  for (final size in const [Size.zero, Size(120, 80), Size(30, 600)]) {
    testWindow(
      'the window survives ${size.width.round()} x ${size.height.round()}',
      text: 'line\n' * 200,
      (window) async {
        await window.type('a');
        window.scroll.jumpTo(500);
        await window.wait(milliseconds: 100);

        final view = window.tester.view;
        final normal = view.physicalSize;
        view.physicalSize = size * view.devicePixelRatio;
        await window.wait(milliseconds: 100);
        view.physicalSize = normal;
        await window.wait(milliseconds: 100);
        expect(window.scroll.pixels, 500, reason: 'the place in the text');
        await window.type('b');
        expect(window.text, startsWith('abline'));
      },
    );
  }
}

/// After typing an a: no menu or dialog is open, and the text, the cursor and the
/// undo history are still there.
Future<void> _expectSameEditor(WindowTester window) async {
  expect(
    find.byType(EditorView),
    findsOneWidget,
    reason: 'the window is empty',
  );
  expect(find.text('Dark'), findsNothing);
  expect(find.byType(M3EDialog), findsNothing);
  await window.keyboard.type('b');
  expect(window.text, 'abstart');
  for (var i = 0; i < 2; i++) {
    await window.press(LogicalKeyboardKey.keyZ, LogicalKeyboardKey.metaLeft);
  }
  expect(window.text, 'start');
}
