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
  Future<WatchedProgram> startWatched(String executable) async =>
      PolledProgram(await RunningProgram.start(executable), (pid) async => {});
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
