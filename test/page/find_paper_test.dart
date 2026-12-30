import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/page/find_paper.dart';
import 'package:typst_writer/src/rust/api.dart';
import 'package:typst_writer/window/texts.dart';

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

  test('a folder with main.typ', () {
    write(['main.typ', 'a.typ']);
    expect(findPaper(folder, const EnglishTexts()), (
      folder: folder,
      mainFile: 'main.typ',
    ));
  });

  test('a folder with one other .typ file', () {
    write(['notes.txt', 'scriptie één (1).typ', 'chapters/one.typ', '.x.typ']);
    Directory('$folder/old.typ').createSync();
    expect(
      findPaper(folder, const EnglishTexts()).mainFile,
      'scriptie één (1).typ',
    );
  });

  test('the path of a .typ file', () {
    write(['main.typ', 'sub/een é.typ']);
    final paper = findPaper('$folder/sub/een é.typ', const EnglishTexts());
    expect(Directory(paper.folder).listSync(), hasLength(1));
    expect(paper.mainFile, 'een é.typ');
  });

  test('a folder with several .typ files', () {
    // The computer gives them in any order.
    write(['c.typ', 'e.typ', 'b.typ', 'd.typ', 'a.typ']);
    expect(
      message(folder),
      'This folder has no main.typ, but several other .typ files: a.typ, '
      'b.typ, c.typ, d.typ, e.typ. Start TypstWriter with the path of one of them.\n$folder',
    );
  });

  test('a folder without a .typ file', () {
    write(['notes.txt']);
    expect(message(folder), 'This folder has no .typ file.\n$folder');
  });

  test('a path that does not exist', () {
    expect(
      message('$folder/wrong'),
      'This folder or file does not exist.\n$folder/wrong',
    );
  });

  test('a file of another kind', () {
    write(['paper.pdf']);
    expect(
      message('$folder/paper.pdf'),
      'This is not a folder or a .typ file.\n$folder/paper.pdf',
    );
  });

  test('a relative path', () {
    write(['main.typ']);
    final before = Directory.current;
    Directory.current = folder;
    addTearDown(() => Directory.current = before);
    expect(findPaper('.', const EnglishTexts()).mainFile, 'main.typ');
    expect(
      Directory(findPaper('main.typ', const EnglishTexts()).folder)
          .existsSync(),
      true,
    );
  });

  test('a folder that may not be read', () {
    final closed = Directory('$folder/closed')..createSync();
    Process.runSync('chmod', ['000', closed.path]);
    addTearDown(() => Process.runSync('chmod', ['700', closed.path]));
    expect(message(closed.path), 'This folder cannot be read.\n${closed.path}');
  }, skip: Platform.isWindows ? 'chmod does not exist' : false);
}
