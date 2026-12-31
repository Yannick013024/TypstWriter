import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/page/paper_view.dart';
import 'package:typst_writer/src/rust/api.dart';

import '../window/window_tester.dart';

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
    expect(picture.at(page), const Color(0xFF1F1F1F));
  });

  testWindow(
    'R-019: a message in the place of a page is readable',
    dark: true,
    (window) async {
      await window.answer();
      const problem = Problem(message: 'Page 1 is too large', hints: []);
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
    for (final dark in const [false, true]) {
      window.typst.drawing.clear();
      await window.click(window.button('Show real colours'));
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
}
