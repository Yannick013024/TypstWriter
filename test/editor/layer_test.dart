import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only lib/editor uses the editor package', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.readAsStringSync().contains('package:re_editor'))
        .map((file) => file.path.replaceAll(r'\', '/'));
    expect(
      files,
      unorderedEquals([
        'lib/editor/editing.dart',
        'lib/editor/editor.dart',
        'lib/editor/keys.dart',
        'lib/editor/undo_steps.dart',
      ]),
    );
  });
}
