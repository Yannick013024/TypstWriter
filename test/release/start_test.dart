@Tags(['release'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'compile_program.dart';
import 'released_app.dart';
import 'running_program.dart';
import 'systems/desktop_system.dart';

void main() {
  final system = DesktopSystem.current;

  /// Matches a start check that fails with [reason].
  Matcher failsWith(Pattern reason) => throwsA(
    isA<ProgramFailure>().having(
      (failure) => failure.message,
      'message',
      contains(reason),
    ),
  );

  test('the released app shows its first frame (R-002)', () async {
    await checkStart('${system.builtApp}/${system.executable}');
  });

  test(
    'an app without its Rust library fails the start check (R-002)',
    () async {
      final copy = await copyReleasedApp();
      await File('$copy/${system.rustLibrary}').delete(recursive: true);

      await expectLater(
        checkStart('$copy/${system.executable}'),
        failsWith(
          RegExp(
            '${errorReport}ArgumentError.*rust_lib_typst_writer',
            dotAll: true,
          ),
        ),
      );
    },
  );

  test('an app that quits after its first frame fails the start check '
      '(R-002)', () async {
    final app = await compileProgram('test/release/faulty_program.dart');

    await expectLater(
      checkStart(app, ['quit']),
      failsWith('stopped by itself with exit code 1'),
    );
  });

  test('an app that reports an error after its first frame fails the start '
      'check (R-002)', () async {
    final app = await compileProgram('test/release/faulty_program.dart');

    await expectLater(
      checkStart(app, ['report an error']),
      failsWith('something went wrong'),
    );
  });
}
