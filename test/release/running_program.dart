import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// How the app starts the line in which it reports an error.
const errorReport = 'TypstWriter: error: ';

/// A program started by a test, together with everything it prints.
class RunningProgram {
  RunningProgram(this._process) {
    for (final stream in [_process.stdout, _process.stderr]) {
      stream
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .listen(_addLine);
    }
    _process.exitCode.then((code) {
      _exitCode = code;
      _changes.add(null);
    });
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

  final Process _process;
  final _lines = <String>[];
  final _changes = StreamController<void>.broadcast();
  int? _exitCode;

  int get pid => _process.pid;

  Future<void> get exited => _process.exitCode;

  void _addLine(String line) {
    _lines.add(line);
    _changes.add(null);
  }

  /// Waits until the program prints a line with [text]. Fails when that takes
  /// longer than [limit], and at once when the program breaks.
  Future<void> waitForLine(
    String text, {
    Duration limit = const Duration(seconds: 30),
  }) async {
    final found = await _watch(
      limit,
      until: () => _lines.any((line) => line.contains(text)),
    );
    if (!found) {
      _fail('No "$text" after ${limit.inSeconds} seconds.');
    }
  }

  /// Fails when the program breaks within [period].
  Future<void> keepsWorking(Duration period) =>
      _watch(period, until: () => false);

  /// Watches the program until [until] is true, and returns whether that
  /// happened within [limit]. Fails at once when the program breaks.
  Future<bool> _watch(Duration limit, {required bool Function() until}) async {
    final clock = Stopwatch()..start();
    while (true) {
      if (_exitCode != null) {
        _fail('The program stopped by itself with exit code $_exitCode.');
      }
      if (_lines.any((line) => line.contains(errorReport))) {
        // Flutter prints the details just after this line.
        await Future<void>.delayed(const Duration(seconds: 1));
        _fail('The program reported an error.');
      }
      if (until()) return true;
      if (clock.elapsed >= limit) return false;
      await _changes.stream.first.timeout(
        limit - clock.elapsed,
        onTimeout: () {},
      );
    }
  }

  Never _fail(String reason) => throw ProgramFailure(
    '$reason The program printed:\n${_lines.join('\n')}',
  );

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
