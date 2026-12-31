import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('R-014: each package for the window is used in only one file', () {
    const fileOf = {
      'material_3_expressive': 'lib/window/components.dart',
      'material_ui': 'lib/window/components.dart',
      'dynamic_color': 'lib/window/app.dart',
    };
    final sources = {
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File)
          file.path.replaceAll(r'\', '/'): file.readAsStringSync(),
    };
    fileOf.forEach((package, file) {
      final users = [
        for (final MapEntry(key: path, value: source) in sources.entries)
          if (source.contains('package:$package/')) path,
      ];
      expect(users, [file], reason: package);
    });
  });
}
