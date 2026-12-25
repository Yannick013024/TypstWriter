import 'dart:io';

import '../other_computers.dart';
import '../running_program.dart';
import '../watched_program.dart';
import 'desktop_system.dart';

class LinuxSystem extends DesktopSystem {
  @override
  final builtApp = 'build/linux/x64/release/bundle';

  @override
  final executable = 'typst_writer';

  @override
  final rustLibrary = 'lib/librust_lib_typst_writer.so';

  @override
  Future<WatchedProgram> startWatched(
    String path, [
    List<String> arguments = const [],
  ]) async {
    final folder = await Directory.systemTemp.createTemp('typst_writer');
    final trace = File('${folder.path}/trace');
    return _TracedProgram(
      await RunningProgram.start('/usr/bin/strace', [
        '--follow-forks',
        '--trace=connect,sendto,sendmsg,sendmmsg',
        '--output=${trace.path}',
        File(path).absolute.path,
        ...arguments,
      ]),
      trace,
    );
  }
}

/// Runs inside `strace`, which records every attempt to connect, even one that
/// fails at once.
class _TracedProgram implements WatchedProgram {
  _TracedProgram(this.program, this._trace);

  @override
  final RunningProgram program;

  final File _trace;

  late final _found = _finish();

  @override
  Future<Set<String>> stop() => _found;

  Future<Set<String>> _finish() async {
    // `strace` ignores requests to stop, but stops together with the program.
    await Process.run('pkill', ['--parent', '${program.pid}']);
    await program.exited;
    final found = remoteAddressesInTrace(await _trace.readAsString());
    await _trace.parent.delete(recursive: true);
    return found;
  }
}

/// Finds the addresses in the calls that `strace` recorded. A question to the
/// computer's own name service (port 53) also counts, because that service
/// passes it on to the internet.
Set<String> remoteAddressesInTrace(String trace) => {
  ...otherComputers(
    RegExp(r'(?:inet_addr\(|inet_pton\(AF_INET6, )"([^"]+)"')
        .allMatches(trace)
        .map((match) => match.group(1)!),
  ),
  for (final match in RegExp(r'htons\(53\), .*?"([^"]+)"').allMatches(trace))
    '${match.group(1)}, to look up a name',
};
