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
  Future<WatchedProgram> startWatched(String executable) async =>
      PolledProgram(await RunningProgram.start(executable), (pid) async => {});
}

Set<String> remoteAddressesInNetstat(String output, int pid) => {};
