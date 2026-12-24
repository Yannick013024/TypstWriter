@Tags(['release'])
library;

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
}
