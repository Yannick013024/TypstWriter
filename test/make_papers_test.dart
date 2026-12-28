import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'make_papers.dart';

void main() {
  late Directory paper;
  setUpAll(() => paper = makeLongPaper());
  tearDownAll(() => paper.deleteSync(recursive: true));

  test('R-003: the long paper has about 200 pages', () {
    // The official Typst program counts, in a file around the paper.
    final count = File('${paper.path}/count.typ')
      ..writeAsStringSync('''
#include "main.typ"
#context [#metadata((
  pages: here().page(),
  pictures: query(image).len(),
  footnotes: query(footnote).len(),
  formulas: query(math.equation).len(),
)) <count>]
''');
    final typst = Process.runSync('typst', [
      ...['query', count.path, '<count>', '--field', 'value', '--one'],
    ], stdoutEncoding: utf8);
    count.deleteSync();
    expect(typst.exitCode, 0, reason: '${typst.stderr}');

    final found = jsonDecode(typst.stdout as String) as Map<String, dynamic>;
    expect(found['pages'], inInclusiveRange(195, 205));
    expect(found['pictures'], 40);
    expect(found['footnotes'], greaterThan(300));
    expect(found['formulas'], greaterThan(100));
  });

  test('R-003: the same command gives the same paper', () {
    final again = makeLongPaper();
    addTearDown(() => again.deleteSync(recursive: true));

    final files = paper.listSync(recursive: true).whereType<File>();
    expect(files, hasLength(41));
    for (final file in files) {
      final other = File(again.path + file.path.substring(paper.path.length));
      expect(listEquals(file.readAsBytesSync(), other.readAsBytesSync()), true);
    }
  });
}
