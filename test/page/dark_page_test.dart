import 'package:flutter_test/flutter_test.dart';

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
}
