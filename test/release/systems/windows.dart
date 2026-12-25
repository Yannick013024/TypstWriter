import 'dart:io';

import '../other_computers.dart';
import '../running_program.dart';
import '../watched_program.dart';
import 'desktop_system.dart';

class WindowsSystem extends DesktopSystem {
  @override
  final builtApp = 'build/windows/x64/runner/Release';

  @override
  final executable = 'typst_writer.exe';

  @override
  final rustLibrary = 'rust_lib_typst_writer.dll';

  @override
  Future<WatchedProgram> startWatched(
    String path, [
    List<String> arguments = const [],
  ]) async =>
      PolledProgram(await RunningProgram.start(path, arguments), _connections);

  static Future<Set<String>> _connections(int pid) async {
    // -a: all connections, -n: addresses as numbers, -o: with the program
    final netstat = await Process.run('netstat', ['-ano']);
    return remoteAddressesInNetstat('${netstat.stdout}', pid);
  }
}

/// Finds the other end of each connection of program [pid]. Port 0 means that
/// there is no other end, because the program only listens.
Set<String> remoteAddressesInNetstat(String output, int pid) => otherComputers(
  RegExp(
    '^ *TCP +\\S+ +\\[?(\\S+?)\\]?:[1-9]\\d* .* $pid\\s*\$',
    multiLine: true,
  ).allMatches(output).map((match) => match.group(1)!),
);
