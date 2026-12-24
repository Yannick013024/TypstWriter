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

Set<String> remoteAddressesInTrace(String trace) => {};
