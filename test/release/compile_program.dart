import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Turns one Dart file into a program that a test can start. The program is
/// deleted after the test. Returns its location.
Future<String> compileProgram(String source) async {
  final folder = await Directory.systemTemp.createTemp('typst_writer');
  addTearDown(() => folder.delete(recursive: true));
  // Compiled outside the project, because Dart refuses to compile a single
  // file of a project that also builds Rust.
  await File(source).copy('${folder.path}/program.dart');
  final compiled = await Process.run(
    'dart',
    ['compile', 'exe', 'program.dart', '--output', 'program.exe'],
    workingDirectory: folder.path,
    runInShell: true,
  );
  expect(compiled.exitCode, 0, reason: '${compiled.stdout}${compiled.stderr}');
  return '${folder.path}/program.exe';
}
