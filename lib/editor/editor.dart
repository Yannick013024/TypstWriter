import 'package:flutter/widgets.dart';
import 'package:re_editor/re_editor.dart' as re;

/// The text of one editor.
class EditorController {
  EditorController({String text = ''})
    : _editor = re.CodeLineEditingController.fromText(text);

  final re.CodeLineEditingController _editor;

  String get text => _editor.text;

  /// Underlines a part of [text].
  void underline(TextRange range) {}

  void dispose() => _editor.dispose();
}

/// The code editor. The rest of the app only sees this file, never the package
/// behind it, so that the package can be replaced.
class EditorView extends StatelessWidget {
  const EditorView({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) => re.CodeEditor(
    controller: controller._editor,
    // Off, because it would also double the quote of an accent such as ' + e.
    autocompleteSymbols: false,
  );
}
