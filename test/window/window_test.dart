import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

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
      testWindow('$language', languages: [language], roboto: true, (
        window,
      ) async {
        await window.click(find.byType(M3EIconButton));
        final lines = find.descendant(
          of: find.byWidgetPredicate((widget) => widget is M3EMenuPopup),
          matching: find.byType(RichText),
        );
        expect(lines, findsAtLeast(8));
        expect(lines.hitTestable(), findsExactly(lines.evaluate().length));
        for (final line in window.tester.renderObjectList<RenderParagraph>(
          lines,
        )) {
          final text = line.text.toPlainText();
          expect(line.didExceedMaxLines, false, reason: text);
        }
      });
    }
  });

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
