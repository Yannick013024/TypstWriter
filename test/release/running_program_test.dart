import 'package:flutter_test/flutter_test.dart';

import 'running_program.dart';

void main() {
  test('a started program cannot find the project in its search path '
      '(R-002)', () {
    // On Windows, `flutter test` puts its own build of the Rust library first
    // in the search path. An app without the library would then still work.
    const path =
        r'D:\a\TypstWriter\build\native_assets\windows\;'
        r'C:\Windows\system32;C:\flutter\bin';

    expect(
      searchPathOutside(r'D:\a\TypstWriter', path, separator: ';'),
      r'C:\Windows\system32;C:\flutter\bin',
    );
  });
}
