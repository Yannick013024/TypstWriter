import 'dart:io';

import '../watched_program.dart';
import 'linux.dart';
import 'macos.dart';
import 'windows.dart';

/// Everything the release checks need to know about one operating system.
abstract class DesktopSystem {
  static final DesktopSystem current = switch (Platform.operatingSystem) {
    'linux' => LinuxSystem(),
    'macos' => MacosSystem(),
    'windows' => WindowsSystem(),
    final other => throw UnsupportedError('No release checks for $other'),
  };

  /// The app that `flutter build` made, relative to the project folder.
  String get builtApp;

  /// The program to start, relative to the app.
  String get executable;

  /// The Rust core, relative to the app.
  String get rustLibrary;

  /// Starts the program at [path] and records its connections.
  Future<WatchedProgram> startWatched(
    String path, [
    List<String> arguments = const [],
  ]);
}
