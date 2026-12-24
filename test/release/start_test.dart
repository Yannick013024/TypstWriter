@Tags(['release'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'running_program.dart';
import 'systems/desktop_system.dart';

const firstFrame = 'TypstWriter: first frame shown';

void main() {
  final system = DesktopSystem.current;

  test('the released app shows its first frame (R-002)', () async {
    final app = await RunningProgram.start(
      '${system.builtApp}/${system.executable}',
    );
    addTearDown(app.stop);

    await app.waitForLine(firstFrame);
  });

  test(
    'an app without its Rust library fails the start check (R-002)',
    () async {
      final folder = await Directory.systemTemp.createTemp('typst_writer');
      addTearDown(() => folder.delete(recursive: true));
      final copy = '${folder.path}/${system.builtApp.split('/').last}';
      final copied = await Process.run('cp', ['-R', system.builtApp, copy]);
      expect(copied.exitCode, 0, reason: '${copied.stderr}');
      await File('$copy/${system.rustLibrary}').delete(recursive: true);

      final app = await RunningProgram.start('$copy/${system.executable}');
      addTearDown(app.stop);

      await expectLater(
        app.waitForLine(firstFrame),
        throwsA(
          isA<ProgramFailure>().having(
            (failure) => failure.message,
            'message',
            contains('rust_lib_typst_writer'),
          ),
        ),
      );
    },
  );
}
