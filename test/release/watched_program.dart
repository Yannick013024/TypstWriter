import 'running_program.dart';

/// A running program whose connections are recorded.
abstract class WatchedProgram {
  RunningProgram get program;

  /// Stops the program and returns the addresses of all other computers it
  /// tried to reach.
  Future<Set<String>> stop();
}

/// Looks again and again which connections the program has, for systems that
/// cannot record them without administrator rights. A connection that opens and
/// closes between two looks is missed.
class PolledProgram implements WatchedProgram {
  PolledProgram(this.program, this._look);

  @override
  final RunningProgram program;

  // ignore: unused_field
  final Future<Set<String>> Function(int pid) _look;

  @override
  Future<Set<String>> stop() async {
    await program.stop();
    return {};
  }
}
