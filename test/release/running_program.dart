import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// A program started by a test, together with everything it prints.
class RunningProgram {
  RunningProgram(this._process) {
    for (final stream in [_process.stdout, _process.stderr]) {
      stream
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .listen(_addLine);
    }
    _process.exitCode.then((code) => _addLine('$_exitLine $code'));
  }

  /// Starts [executable] outside the project folder and without that folder in
  /// its search path, so that it cannot find parts there which are missing from
  /// the app itself. On Windows, `flutter test` adds its own build of the Rust
  /// library to the search path.
  static Future<RunningProgram> start(
    String executable, [
    List<String> arguments = const [],
  ]) async => RunningProgram(
    await Process.start(
      File(executable).absolute.path,
      arguments,
      workingDirectory: Directory.systemTemp.path,
      environment: {
        'PATH': searchPathOutside(
          Directory.current.path,
          Platform.environment['PATH'] ?? '',
          separator: Platform.isWindows ? ';' : ':',
        ),
      },
    ),
  );

  static const _exitLine = 'The program stopped by itself with exit code';

  final Process _process;
  final _lines = <String>[];
  final _changes = StreamController<void>.broadcast();

  int get pid => _process.pid;

  Future<void> get exited => _process.exitCode;

  void _addLine(String line) {
    _lines.add(line);
    _changes.add(null);
  }

  /// Waits until the program prints a line with [text]. Fails when that takes
  /// longer than [limit], and at once when the program crashes or stops.
  Future<void> waitForLine(
    String text, {
    Duration limit = const Duration(seconds: 30),
  }) async {
    final clock = Stopwatch()..start();
    while (!_lines.any((line) => line.contains(text))) {
      final failed = _lines.any(
        (line) =>
            line.contains('Unhandled Exception') || line.contains(_exitLine),
      );
      if (failed || clock.elapsed >= limit) {
        throw ProgramFailure(
          'No "$text" after ${clock.elapsed.inSeconds} seconds. '
          'The program printed:\n${_lines.join('\n')}',
        );
      }
      await _changes.stream.first.timeout(
        limit - clock.elapsed,
        onTimeout: () {},
      );
    }
  }

  Future<void> stop() async {
    _process.kill();
    await exited;
  }
}

class ProgramFailure implements Exception {
  ProgramFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Leaves out the folders in the search path [path] that are [project] itself
/// or inside it.
String searchPathOutside(
  String project,
  String path, {
  required String separator,
}) {
  final inProject = RegExp('${RegExp.escape(project)}(?:[/\\\\]|\$)');
  return path
      .split(separator)
      .where((folder) => !folder.startsWith(inProject))
      .join(separator);
}
