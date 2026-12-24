import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:typst_writer/src/rust/frb_generated.dart';

/// Starts the Rust core inside a test, from the library that `flutter test`
/// has just built. The bridge itself only knows where the library is inside a
/// finished app.
Future<void> startRustCore() => RustLib.init(
  externalLibrary: ExternalLibrary.open(
    'build/native_assets/${Platform.operatingSystem}/$rustLibraryFileName',
  ),
);

/// The file name of the Rust library, outside a macOS app.
final rustLibraryFileName = switch (Platform.operatingSystem) {
  'windows' => 'rust_lib_typst_writer.dll',
  'macos' => 'librust_lib_typst_writer.dylib',
  _ => 'librust_lib_typst_writer.so',
};
