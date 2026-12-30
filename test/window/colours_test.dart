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
}
