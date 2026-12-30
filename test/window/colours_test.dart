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

  testWindow('R-016: the user chooses light or dark in the menu', (
    window,
  ) async {
    const light = 'Light', dark = 'Dark', computer = 'Follow system settings';
    Future<void> choose(String name, {required String before}) async {
      await window.click(window.button('Settings'));
      window.expectCheckedInMenu(['English', before]);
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
}
