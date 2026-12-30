import 'package:flutter/widgets.dart';
import 'package:typst_writer/editor/editor.dart';

/// Only the editor in a window, to try it by hand. Nothing is saved.
/// Start it with: flutter run -d macos -t tool/try_editor.dart
void main() {
  const text = 'Type here: \n\nThis word is underlined: fout.\n';
  final start = text.indexOf('fout');
  final controller = EditorController(text: text)
    ..underline(TextRange(start: start, end: start + 'fout'.length));
  runApp(
    WidgetsApp(
      color: const Color(0xFFFFFFFF),
      debugShowCheckedModeBanner: false,
      builder: (context, _) => ColoredBox(
        color: const Color(0xFFFFFFFF),
        child: EditorView(controller: controller),
      ),
    ),
  );
}
