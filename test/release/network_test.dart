@Tags(['release'])
library;

import 'package:flutter_test/flutter_test.dart';

import 'compile_program.dart';
import 'released_app.dart';
import 'systems/desktop_system.dart';

void main() {
  final system = DesktopSystem.current;

  test('a program that connects is found (R-016)', () async {
    final program = await compileProgram(
      'test/release/connecting_program.dart',
    );

    final watched = await system.startWatched(program);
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
    await watched.program.keepsWorking(const Duration(seconds: 5));

    expect(await watched.stop(), isEmpty);
  });
}
