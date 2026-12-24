import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/src/rust/api/version.dart';

import '../support/rust_core.dart';

void main() {
  test('the Rust core tells its version (R-002)', () async {
    final cargoToml = File('rust/Cargo.toml').readAsStringSync();
    final version = RegExp(
      '^version = "(.+)"',
      multiLine: true,
    ).firstMatch(cargoToml)!.group(1);

    await startRustCore();

    expect(coreVersion(), version);
  });
}
