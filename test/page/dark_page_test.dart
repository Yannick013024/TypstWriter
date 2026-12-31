import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/page/paper_view.dart';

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
}
