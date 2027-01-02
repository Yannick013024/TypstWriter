import 'dart:ui' show Tristate;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart' show M3EIcons;
import 'package:typst_writer/page/paper_view.dart';
import 'package:typst_writer/window/components.dart';

import '../window/window_tester.dart';
import 'fake_paper.dart';

void main() {
  testWindow('R-019: the page is dark on a dark computer', dark: true, (
    window,
  ) async {
    await window.answer();
    expect(window.typst.drawing.single.dark, true);
  });

  testWindow('R-019: every page on the screen follows a switch', (
    window,
  ) async {
    await window.answer(pages: 3);
    final pages = window.typst.drawn;
    await window.answerDrawings();
    for (final dark in const [true, false]) {
      window.typst.drawing.clear();
      setComputer(window.tester, dark: dark);
      await window.wait(milliseconds: 1000);
      expect(window.typst.drawn, pages);
      expect(window.typst.drawing.map((call) => call.dark), everyElement(dark));
      await window.answerDrawings();
    }
  });

  // Otherwise a white page flashes at every page that comes into sight.
  testWindow('R-019: a page that is not drawn yet is dark too', dark: true, (
    window,
  ) async {
    await window.answer();
    final page = window.tester.getCenter(find.byType(PaperView));
    final picture = await takePicture(window.tester);
    expect(picture.at(page), const Color(0xFF000000));
  });

  testWindow(
    'R-019: a message in the place of a page is readable',
    dark: true,
    (window) async {
      await window.answer();
      final problem = typstSays('Page 1 is too large');
      window.typst.drawing.single.answer.completeError(problem);
      await window.wait(milliseconds: 0);
      await window.wait(milliseconds: 0);
      final message = window.tester.getRect(find.text(problem.message));
      final picture = await takePicture(window.tester);
      expect(picture.contrast(message), greaterThanOrEqualTo(4.5));
    },
  );

  testWindow('R-020: one button shows the real colours and back', dark: true, (
    window,
  ) async {
    await window.answer(pages: 3);
    final pages = window.typst.drawn;
    await window.answerDrawings();
    for (final (button, dark) in const [
      ('Show real colours', false),
      ('Show in dark mode', true),
    ]) {
      window.typst.drawing.clear();
      await window.click(window.button(button));
      expect(window.typst.drawn, pages);
      expect(window.typst.drawing.map((call) => call.dark), everyElement(dark));
      await window.answerDrawings();
    }
  });

  testWindow('R-020: the button is only there in dark mode', (window) async {
    final button = window.button('Show real colours');
    expect(button, findsNothing);
    setComputer(window.tester, dark: true);
    await window.wait(milliseconds: 1000);
    expect(button, findsOneWidget);
    setComputer(window.tester, dark: false);
    await window.wait(milliseconds: 1000);
    expect(button, findsNothing);
  });

  testWindow('R-020: a sun on the dark page, a moon with the real colours', (
    window,
  ) async {
    final sun = find.byIcon(M3EIcons.light_mode);
    final moon = find.byIcon(M3EIcons.dark_mode);
    await window.answer();
    setComputer(window.tester, dark: true);
    await window.wait(milliseconds: 1000);
    for (final (now, next) in [(sun, moon), (moon, sun)]) {
      expect(now, findsOneWidget);
      expect(next, findsNothing);
      await window.click(now);
      await window.wait(milliseconds: 1000);
      expect(now, findsNothing);
      expect(next, findsOneWidget);
    }
  });

  testWindow('R-020: the button looks the same as the settings button', (
    window,
  ) async {
    await window.answer();
    setComputer(window.tester, dark: true);
    await window.wait(milliseconds: 1000);
    // Every icon is a square in this test, so every pixel must be the same.
    for (final name in ['Show real colours', 'Show in dark mode']) {
      final picture = await takePicture(window.tester);
      final [button, settings] = [
        for (final button in [name, 'Settings'])
          picture.within(window.tester.getRect(window.button(button))),
      ];
      expect(button.toSet().length, greaterThan(2), reason: 'an icon');
      expect(_different(button, settings), 0, reason: name);
      await window.click(window.button(name));
      // Under the mouse, every button is a bit lighter. So to an empty place.
      await window.clickAt(const Offset(500, 30));
    }
  });

  testWindow('R-020, A10: real colours, then scroll and type', dark: true, (
    window,
  ) async {
    await window.answer(pages: 9);
    await window.answerDrawings();
    await window.click(window.button('Show real colours'));
    await window.answerDrawings();

    window.typst.drawing.clear();
    final view = find.byType(PaperView);
    await window.tester.drag(view, const Offset(0, -3000));
    await window.wait(milliseconds: 1000);
    expect(window.typst.drawn, contains(greaterThan(3)), reason: 'new pages');
    await window.answerDrawings();
    final before = window.typst.drawing.length;
    await window.type('a');
    await window.answer(pages: 9);
    expect(window.typst.drawing.length, greaterThan(before));
    expect(window.typst.drawing.map((call) => call.dark), everyElement(false));
  });

  testWindow('R-020: a click while a page is being drawn', dark: true, (
    window,
  ) async {
    await window.answer();
    await window.click(window.button('Show real colours'));
    expect(window.typst.drawn, [0], reason: 'one drawing at a time');
    await window.answerDrawings();
    expect(window.typst.drawing.map((call) => call.dark), [true, false]);
  });

  testWindow('R-020: the real colours stay on until the next click', (
    window,
  ) async {
    Future<void> expectPage({required bool dark}) async {
      await window.wait(milliseconds: 1000);
      await window.answerDrawings();
      expect(window.typst.drawing.last.dark, dark);
    }

    await window.answer();
    setComputer(window.tester, dark: true);
    await expectPage(dark: true);
    await window.click(window.button('Show real colours'));
    await expectPage(dark: false);
    setComputer(window.tester, dark: false);
    await expectPage(dark: false);
    // In light mode, the button would do nothing.
    expect(find.byType(ColoursButton), findsNothing);
    setComputer(window.tester, dark: true);
    await expectPage(dark: false);
    await window.click(window.button('Show in dark mode'));
    await expectPage(dark: true);
  });

  for (final (language, sun, moon) in const [
    ('en', 'Show real colours', 'Show in dark mode'),
    ('nl', 'Toon echte kleuren', 'Toon in donkere modus'),
  ]) {
    testWindow(
      'R-015, R-020: the button says what a click gives in $language',
      dark: true,
      languages: [Locale(language)],
      (window) async {
        final screenReader = window.tester.ensureSemantics();
        for (final (now, next) in [(sun, moon), (moon, sun)]) {
          expect(window.allTexts, contains(now));
          expect(window.allTexts, isNot(contains(next)));
          expect(window.button(now), findsOneWidget, reason: 'the tooltip');
          final button = window.tester
              .getSemantics(find.bySemanticsLabel(now).first)
              .getSemanticsData()
              .flagsCollection;
          expect(button.isButton, true);
          expect(button.isSelected, Tristate.none);
          await window.click(window.button(now));
        }
        screenReader.dispose();
      },
    );
  }
}

/// How many pixels of these two parts of the window differ.
int _different(List<Color> one, List<Color> other) {
  expect(one.length, other.length);
  return [
    for (var i = 0; i < one.length; i++)
      if (one[i] != other[i]) i,
  ].length;
}
