@Tags(['release'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'compile_program.dart';
import 'other_computers.dart';
import 'released_app.dart';
import 'systems/desktop_system.dart';

void main() {
  final system = DesktopSystem.current;

  test('a program that connects is found (R-016)', () async {
    final program = await compileProgram(
      'test/release/connecting_program.dart',
    );

    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((_) {});

    final watched = await system.startWatched(program, ['${server.port}']);
    addTearDown(watched.stop);
    await watched.program.waitForLine('connected');

    expect(await watched.stop(), contains('127.0.0.1'));
  });

  test('the released app contacts no other computer (R-016)', () async {
    final watched = await system.startWatched(
      '${system.builtApp}/${system.executable}',
    );
    addTearDown(watched.stop);
    await watched.program.waitForLine(firstFrame);
    await watched.program.keepsWorking(const Duration(seconds: 5));

    expect(otherComputers(await watched.stop()), isEmpty);
  });
}
