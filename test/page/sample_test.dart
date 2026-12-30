import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the sample paper is one page with an example of everything', () {
    // The official Typst program counts, in a file around the paper.
    final folder = Directory.systemTemp.createTempSync('typstwriter_sample_');
    addTearDown(() => folder.deleteSync(recursive: true));
    for (final file in Directory('assets/sample').listSync()) {
      (file as File).copySync('${folder.path}/${file.uri.pathSegments.last}');
    }
    File('${folder.path}/count.typ').writeAsStringSync('''
#include "main.typ"
#context [#metadata((
  pages: here().page(),
  headings: query(heading).len(),
  bold: query(strong).len(),
  italic: query(emph).len(),
  lists: query(list).len(),
  formulas: query(math.equation).len(),
  tables: query(table).len(),
  drawings: query(image).len(),
)) <count>]
''');
    final typst = Process.runSync('typst', [
      ...['query', '${folder.path}/count.typ', '<count>'],
      ...['--field', 'value', '--one'],
    ], stdoutEncoding: utf8);
    expect(typst.exitCode, 0, reason: '${typst.stderr}');

    final found = jsonDecode(typst.stdout as String) as Map<String, dynamic>;
    expect(found.remove('pages'), 1);
    expect(found.values, everyElement(greaterThan(0)), reason: '$found');
  });
}
