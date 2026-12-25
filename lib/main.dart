import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:typst_writer/src/rust/frb_generated.dart';

Future<void> main() async {
  reportErrors();
  // Without the core the app cannot work, so no window contents appear then.
  await RustLib.init();
  runApp(const TypstWriterApp());
  _reportFirstFrame();
}

/// Makes the app report every error in a line of its own. When the window cannot
/// be built, Flutter keeps running and still shows a first frame.
void reportErrors() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    _report(details.exception);
  };
  // All errors outside the window, such as a missing Rust core.
  PlatformDispatcher.instance.onError = (error, stack) {
    _report(error);
    return false; // Flutter prints the details.
  };
}

/// Names only the kind of error, because its text can quote the user's document.
void _report(Object error) =>
    debugPrint('TypstWriter: error: ${error.runtimeType}');

/// Prints one line once the first frame is drawn, so that the test run can tell
/// an app that works from one that only starts.
Future<void> _reportFirstFrame() async {
  await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
  debugPrint('TypstWriter: first frame shown');
}

class TypstWriterApp extends StatelessWidget {
  const TypstWriterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'TypstWriter', home: Scaffold());
  }
}
