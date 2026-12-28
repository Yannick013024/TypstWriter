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
    _before = _editor.codeLines;
    _editor.addListener(_moveUnderlines);
  }

  late final re.CodeLineEditingController _editor;
  final _underlines = <_Underline>[];
  late re.CodeLines _before;

  String get text => _editor.text;

  /// Underlines a part of [text].
  void underline(TextRange range) {
    _underlines.add(_Underline(range, _editor.codeLines));
    _editor.forceRepaint();
  }

  void dispose() => _editor.dispose();

  void _moveUnderlines() {
    final before = _before;
    final after = _before = _editor.codeLines;
    if (identical(before, after)) return; // Only the cursor moved.
    late final change = TextChange.between(
      before.asString(re.TextLineBreak.lf),
      after.asString(re.TextLineBreak.lf),
      _cursor,
    );
    for (final underline in _underlines) {
      underline.range = underline._rangeIn[after] ??=
          _moveWithLine(underline.range, before.toList(), after.toList()) ??
          change.move(underline.range);
    }
  }

  int get _cursor =>
      _lineStart(_editor.selection.endIndex) + _editor.selection.endOffset;

  int _lineStart(int index) => _lineStarts(_editor.codeLines.toList())[index];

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
    for (final _Underline(:range) in _underlines) {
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

class _Underline {
  _Underline(this.range, re.CodeLines text) {
    _rangeIn[text] = range;
  }

  TextRange range;

  /// Where the underline was in each earlier text. Undo and redo put back the
  /// same object, so the underline returns exactly as it was, even after its
  /// word was deleted.
  final _rangeIn = Expando<TextRange>();
}

/// Where [range] is now, if its line was not edited itself. The line can have
/// moved, because of an edit elsewhere or with a shortcut that moves lines.
TextRange? _moveWithLine(
  TextRange range,
  List<re.CodeLine> before,
  List<re.CodeLine> after,
) {
  final starts = _lineStarts(before);
  final old = starts.lastIndexWhere((start) => start <= range.start);
  if (range.end > starts[old] + before[old].length) return null;
  final now = after.indexWhere((line) => identical(line, before[old]));
  if (now < 0) return null;
  final shift = _lineStarts(after)[now] - starts[old];
  return TextRange(start: range.start + shift, end: range.end + shift);
}

List<int> _lineStarts(List<re.CodeLine> lines) {
  final starts = [0];
  for (final line in lines) {
    starts.add(starts.last + line.length + 1);
  }
  return starts;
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
