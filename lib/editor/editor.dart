import 'package:flutter/widgets.dart';

/// The text of one editor.
class EditorController {
  EditorController({String text = ''});

  String get text => '';

  void dispose() {}
}

/// The code editor. The rest of the app only sees this file, never the package
/// behind it, so that the package can be replaced.
class EditorView extends StatelessWidget {
  const EditorView({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) => const SizedBox();
}
