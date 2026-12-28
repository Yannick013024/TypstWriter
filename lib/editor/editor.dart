import 'package:flutter/widgets.dart';
import 'package:re_editor/re_editor.dart' as re;

import 'text_change.dart';

/// The text of one editor.
class EditorController {
  EditorController({String text = ''}) {
    _editor = re.CodeLineEditingController(
      codeLines: re.CodeLines.fromText(text),
      spanBuilder: _drawLine,
    );
    _before = text;
    _editor.addListener(_moveUnderlines);
  }

  late final re.CodeLineEditingController _editor;
  final _underlines = <TextRange>[];
  late String _before;

  String get text => _editor.text;

  /// Underlines a part of [text].
  void underline(TextRange range) {
    _underlines.add(range);
    _editor.forceRepaint();
  }

  void dispose() => _editor.dispose();

  void _moveUnderlines() {
    final change = TextChange.between(_before, text, _cursor);
    _before = text;
    for (final (index, range) in _underlines.indexed) {
      _underlines[index] = change.move(range);
    }
  }

  int get _cursor =>
      _lineStart(_editor.selection.endIndex) + _editor.selection.endOffset;

  int _lineStart(int index) => _editor.codeLines
      .toList()
      .take(index)
      .fold(0, (start, line) => start + line.length + 1);

  /// Gives re_editor one line of text with its underlined parts.
  TextSpan _drawLine({
    required BuildContext context,
    required int index,
    required re.CodeLine codeLine,
    required TextSpan textSpan,
    required TextStyle style,
  }) {
    final text = codeLine.text;
    final lineStart = _lineStart(index);
    final pieces = <TextSpan>[];
    var done = 0;
    for (final range in _underlines) {
      final start = (range.start - lineStart).clamp(done, text.length);
      final end = (range.end - lineStart).clamp(start, text.length);
      if (start == end) continue;
      pieces.add(TextSpan(text: text.substring(done, start)));
      pieces.add(
        TextSpan(text: text.substring(start, end), style: _underlineStyle),
      );
      done = end;
    }
    if (pieces.isEmpty) return textSpan;
    pieces.add(TextSpan(text: text.substring(done)));
    return TextSpan(style: style, children: pieces);
  }
}

const _underlineStyle = TextStyle(
  decoration: TextDecoration.underline,
  decorationColor: Color(0xFFD32F2F),
);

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
