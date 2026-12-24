@Tags(['release'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'start_test.dart' show firstFrame;
import 'systems/desktop_system.dart';

void main() {
  final system = DesktopSystem.current;

  test('a program that connects is found (R-016)', () async {
    final folder = await Directory.systemTemp.createTemp('typst_writer');
    addTearDown(() => folder.delete(recursive: true));
    // Compiled outside the project, because Dart refuses to compile a single
    // file of a project that also builds Rust.
    await File('test/release/connecting_program.dart')
        .copy('${folder.path}/connecting.dart');
    final compiled = await Process.run(
      'dart',
      ['compile', 'exe', 'connecting.dart', '--output', 'connecting.exe'],
      workingDirectory: folder.path,
      runInShell: true,
    );
    expect(
      compiled.exitCode,
      0,
      reason: '${compiled.stdout}${compiled.stderr}',
    );

    final watched = await system.startWatched('${folder.path}/connecting.exe');
    addTearDown(watched.stop);
    await watched.program.waitForLine('connecting');
    await Future<void>.delayed(const Duration(seconds: 2));

    expect(await watched.stop(), contains('192.0.2.1'));
  });

  test('the released app contacts no other computer (R-016)', () async {
    final watched = await system.startWatched(
      '${system.builtApp}/${system.executable}',
    );
    addTearDown(watched.stop);
    await watched.program.waitForLine(firstFrame);
    await Future<void>.delayed(const Duration(seconds: 5));

    expect(await watched.stop(), isEmpty);
  });
}
