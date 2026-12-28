import 'package:flutter_rust_bridge_hooks/flutter_rust_bridge_hooks.dart';

/// Runs during every Flutter build: compiles `rust/` with Cargo and adds the
/// library to the app.
void main(List<String> args) async {
  await build(args, (input, output) async {
    await const FlutterRustBridgeNativeAssetsBuilder().run(
      input: input,
      output: output,
    );
  });
}
