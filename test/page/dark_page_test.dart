import 'package:flutter_test/flutter_test.dart';

import '../window/window_tester.dart';

void main() {
  testWindow('R-019: the page is dark on a dark computer', dark: true, (
    window,
  ) async {
    await window.answer();
    expect(window.typst.drawing.single.dark, true);
  });
}
