import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'running_program.dart';
import 'watched_program.dart';

void main() {
  test('a connection that opens during a slow look is found (R-016)', () async {
    var connected = false;
    final watched = PolledProgram(
      await RunningProgram.start(Platform.resolvedExecutable, ['--help']),
      (pid) async {
        final seen = {if (connected) '192.0.2.1'};
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return seen;
      },
    );

    connected = true; // The first look has already begun.

    expect(await watched.stop(), {'192.0.2.1'});
  });
}
