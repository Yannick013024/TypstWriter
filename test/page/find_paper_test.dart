import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/page/find_paper.dart';
import 'package:typst_writer/src/rust/api.dart';
import 'package:typst_writer/window/english.dart';

void main() {
  late String folder;
  setUp(() {
    folder = Directory.systemTemp.createTempSync('typstwriter_find_').path;
  });
  tearDown(() => Directory(folder).deleteSync(recursive: true));

  void write(List<String> names) {
    for (final name in names) {
      File('$folder/$name').createSync(recursive: true);
    }
  }

  String message(String path) {
    try {
      return 'found ${findPaper(path, const EnglishTexts())}';
    } on Problem catch (problem) {
      return problem.message;
    }
  }

  test('the path of a .typ file', () {
    write(['main.typ', 'sub/scriptie één (1).typ']);
    final paper = findPaper(
      '$folder/sub/scriptie één (1).typ',
      const EnglishTexts(),
    );
    expect(Directory(paper.folder).listSync(), hasLength(1));
    expect(paper.mainFile, 'scriptie één (1).typ');
  });

  test('a relative path', () {
    write(['main.typ']);
    final before = Directory.current;
    Directory.current = folder;
    addTearDown(() => Directory.current = before);
    expect(findPaper('main.typ', const EnglishTexts()), (
      folder: '.',
      mainFile: 'main.typ',
    ));
  });

  test('a path that does not exist', () {
    for (final path in ['$folder/wrong', '$folder/wrong.typ', '']) {
      expect(message(path), 'This file does not exist.\n$path');
    }
  });

  test('a file of another kind, or a hidden file', () {
    write(['paper.pdf', '.x.typ']);
    for (final path in ['$folder/paper.pdf', '$folder/.x.typ']) {
      expect(message(path), 'This is not a .typ file.\n$path');
    }
  });

  test('a folder, also with main.typ in it or .typ in its name', () {
    write(['main.typ', 'old.typ/main.typ']);
    for (final path in [folder, '$folder/', '$folder/old.typ', '.', '/']) {
      expect(message(path), 'This is not a .typ file.\n$path');
    }
  });
}
