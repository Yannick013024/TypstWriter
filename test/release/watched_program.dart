import 'running_program.dart';

/// A running program whose connections are recorded.
abstract class WatchedProgram {
  RunningProgram get program;

  /// Stops the program and returns every address it tried to reach, also inside
  /// this computer.
  Future<Set<String>> stop();
}

/// Looks again and again which connections the program has, for systems that
/// cannot record them without administrator rights. This misses:
/// - a connection that opens and closes between two looks;
/// - a name lookup, because the system does that for the program;
/// - messages without a connection (UDP), because the lists do not show where
///   they go.
///
/// Linux does record these.
class PolledProgram implements WatchedProgram {
  PolledProgram(this.program, this._look) {
    _watching = _watch();
  }

  @override
  final RunningProgram program;

  final Future<Set<String>> Function(int pid) _look;
  final _found = <String>{};
  late final Future<void> _watching;
  var _stopped = false;

  Future<void> _watch() async {
    while (!_stopped) {
      _found.addAll(await _look(program.pid));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  @override
  Future<Set<String>> stop() async {
    _stopped = true;
    await _watching;
    // One last look, because the previous one may have begun too early.
    _found.addAll(await _look(program.pid));
    await program.stop();
    return _found;
  }
}
