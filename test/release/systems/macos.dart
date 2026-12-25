import 'dart:io';

import '../other_computers.dart';
import '../running_program.dart';
import '../watched_program.dart';
import 'desktop_system.dart';

class MacosSystem extends DesktopSystem {
  @override
  final builtApp = 'build/macos/Build/Products/Release/typst_writer.app';

  @override
  final executable = 'Contents/MacOS/typst_writer';

  @override
  final rustLibrary = 'Contents/Frameworks/rust_lib_typst_writer.framework';

  @override
  Future<WatchedProgram> startWatched(
    String path, [
    List<String> arguments = const [],
  ]) async =>
      PolledProgram(await RunningProgram.start(path, arguments), _connections);

  static Future<Set<String>> _connections(int pid) async {
    final lsof = await Process.run('/usr/sbin/lsof', [
      '-nP', // addresses and ports as numbers
      '-a', // both of the following
      '-p$pid',
      '-i',
      '-Fn', // one line per connection, starting with "n"
    ]);
    return remoteAddressesInLsof('${lsof.stdout}');
  }
}

/// Finds the other end of each connection, in lines such as
/// `n192.168.1.5:50000->192.0.2.1:80` or `n[::1]:50000->[2001:db8::1]:80`.
Set<String> remoteAddressesInLsof(String output) => otherComputers(
  RegExp(
    r'->\[?(.+?)\]?:\d+$',
    multiLine: true,
  ).allMatches(output).map((match) => match.group(1)!),
);

/// Whether macOS lets [app] use the network. It blocks only apps that are in the
/// sandbox and did not get permission.
Future<bool> mayUseNetwork(String app) async {
  final codesign = await Process.run('codesign', [
    '--display',
    '--entitlements=-',
    '--xml',
    app,
  ]);
  final permissions = '${codesign.stdout}';
  return !permissions.contains(
        '<key>com.apple.security.app-sandbox</key><true/>',
      ) ||
      permissions.contains('com.apple.security.network.');
}
