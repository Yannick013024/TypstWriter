import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// These tests read the project's own files, so they need no Rust library.
/// Line by line, because a Windows checkout can end its lines with CR LF.
void main() {
  test('R-011: no Cargo file replaces a crate', () {
    // `[patch.crates-io]`, `patch.crates-io.typst = ...` and `patch = {...}`.
    // `paths` and `[source.crates-io]` do the same in `.cargo/config.toml`.
    final replacement = RegExp(
      r'''^\s*\[*\s*["']?(patch|replace|paths|source)["']?\s*[\].=]''',
    );
    final files = _cargoFiles(Directory.current).toList();
    expect(files, isNotEmpty);

    for (final file in files) {
      final lines = file.readAsLinesSync().where(replacement.hasMatch);
      expect(lines, isEmpty, reason: '${file.path} replaces a crate');
    }
  });

  test('R-011: every typst crate comes from crates.io', () {
    const ownCrate = 'rust_lib_typst_writer';
    const cratesIo = 'registry+https://github.com/rust-lang/crates.io-index';
    final typst = _crates().where(
      (crate) => crate.name.contains('typst') && crate.name != ownCrate,
    );
    expect(typst.map((crate) => crate.name), contains('typst'));
    expect(typst.where((crate) => crate.source != cratesIo), isEmpty);
  });

  test('R-012: no web view package in pubspec.lock', () {
    final package = RegExp(r'^  (\w+):$');
    final names = File('pubspec.lock')
        .readAsLinesSync()
        .map((line) => package.firstMatch(line)?[1])
        .nonNulls;
    expect(names, contains('flutter_rust_bridge'));
    expect(names.where(_webView.hasMatch), isEmpty);
  });

  test('R-012: no web view crate in Cargo.lock', () {
    final names = _crates().map((crate) => crate.name);
    expect(names, contains('typst'));
    expect(names.where(_webView.hasMatch), isEmpty);
  });
}

/// The usual names, such as `webview_flutter`, `flutter_inappwebview`,
/// `webview2-com`, `webkit2gtk`, `objc2-web-kit`, `wry`, `tauri` and `cef`.
final _webView = RegExp(r'web[-_]?view|web[-_]?kit|^(wry|tauri|cef|webf)\b');

/// Every file in the project in which Cargo can replace a crate.
Iterable<File> _cargoFiles(Directory folder) sync* {
  const buildOutput = {'build', 'target', '.dart_tool', '.git', 'ephemeral'};
  String name(FileSystemEntity entry) =>
      entry.path.split(Platform.pathSeparator).last;

  for (final entry in folder.listSync(followLinks: false)) {
    if (entry is Directory && !buildOutput.contains(name(entry))) {
      yield* _cargoFiles(entry);
    } else if (entry is File &&
        (name(entry) == 'Cargo.toml' || name(folder) == '.cargo')) {
      yield entry;
    }
  }
}

/// Every crate in `Cargo.lock`. A crate from a local folder has no source there.
List<({String name, String? source})> _crates() {
  final crates = <({String name, String? source})>[];
  final field = RegExp(r'^(name|source) = "(.*)"$');
  for (final line in File('rust/Cargo.lock').readAsLinesSync()) {
    final match = field.firstMatch(line);
    if (match?[1] == 'name') crates.add((name: match![2]!, source: null));
    if (match?[1] == 'source') {
      crates.add((name: crates.removeLast().name, source: match![2]));
    }
  }
  return crates;
}
