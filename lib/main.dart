import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const TypstWriterApp());
  _reportFirstFrame();
}

/// Prints one line once the window is visible, so that the test run can tell an
/// app that works from one that only starts.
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
