import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('R-014: only components.dart uses the package with the components', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.readAsStringSync().contains('material_3_exp'))
        .map((file) => file.path.replaceAll(r'\', '/'));
    expect(files, ['lib/window/components.dart']);
  });
}
