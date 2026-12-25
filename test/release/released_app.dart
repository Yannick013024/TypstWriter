import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'running_program.dart';
import 'systems/desktop_system.dart';

/// What the app prints once its first frame is drawn.
const firstFrame = 'TypstWriter: first frame shown';

/// Starts the app at [path]. Fails if it shows no first frame, or breaks within
/// the three seconds after that.
Future<void> checkStart(
  String path, [
  List<String> arguments = const [],
]) async {
  final app = await RunningProgram.start(path, arguments);
  addTearDown(app.stop);
  await app.waitForLine(firstFrame);
  await app.keepsWorking(const Duration(seconds: 3));
}

/// Copies the released app, so that a test can damage it. The copy is deleted
/// after the test. Returns its location.
Future<String> copyReleasedApp() async {
  final app = DesktopSystem.current.builtApp;
  final folder = await Directory.systemTemp.createTemp('typst_writer');
  addTearDown(() => folder.delete(recursive: true));
  final copy = '${folder.path}/${app.split('/').last}';
  final copied = await Process.run('cp', ['-R', app, copy]);
  expect(copied.exitCode, 0, reason: '${copied.stderr}');
  return copy;
}
