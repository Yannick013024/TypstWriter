import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:re_editor/re_editor.dart' as re;

import 'editing.dart';
import 'keys.dart';
import 'text_change.dart';

/// The text of one editor. Every place in it counts in UTF-16 units, as in any
/// Dart string, and a line break counts as one.
class EditorController {
  EditorController({String text = ''}) {
    _editor = Editing(text, _drawLine);
    _now = _Version(_editor.codeLines);
    _editor.addListener(_onChange);
  }

  late final Editing _editor;
  late _Version _now;
  final _underlines = <_Underline>[];

  String get text => _editor.text;

  /// Underlines a part of [text]. The line moves along with edits. It grows
  /// only when typing inside it, and disappears together with its text.
  void underline(TextRange range) {
    _underlines.add(_Underline(range, _now));
    _editor.forceRepaint();
  }

  void dispose() => _editor.dispose();

  void _onChange() {
    final before = _now;
    if (identical(before.id, _editor.codeLines)) return; // Only the cursor.
    final after = _now = _Version(_editor.codeLines);
    late final change = TextChange.between(
      before.text,
      after.text,
      selectionStart: before.offsetOf(_editor.preValue!.selection.start),
      cursor: after.offsetOf(_editor.selection.end),
    );
    for (final underline in _underlines) {
      underline.follow(before, after, () => change);
    }
  }

  /// Gives re_editor one line of text with its underlined parts.
  TextSpan _drawLine({
    required BuildContext context,
    required int index,
    required re.CodeLine codeLine,
    required TextSpan textSpan,
    required TextStyle style,
  }) {
    final text = codeLine.text;
    final lineStart = _now.starts[index];
    final ranges = [for (final underline in _underlines) underline.range]
      ..sort((a, b) => a.start.compareTo(b.start));
    final pieces = <TextSpan>[];
    var done = 0;
    for (final range in ranges) {
      var start = (range.start - lineStart).clamp(done, text.length);
      var end = (range.end - lineStart).clamp(start, text.length);
      if (start == end) continue;
      // An accent can be a character of its own. Never cut it off its letter.
      final letters = CharacterRange.at(text, start, end);
      start = letters.stringBeforeLength.clamp(done, start);
      end = text.length - letters.stringAfterLength;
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

/// The text as it was after one edit. re_editor makes a new [id] for every
/// edit, and undo and redo put an old one back.
class _Version {
  _Version(this.id) : lines = id.toList() {
    var start = 0;
    for (final line in lines) {
      starts.add(start);
      start += line.length + 1;
    }
  }

  final re.CodeLines id;
  final List<re.CodeLine> lines;

  /// Where each line starts in [text].
  final starts = <int>[];

  int offsetOf(re.CodeLinePosition place) => starts[place.index] + place.offset;

  late final text = id.asString(re.TextLineBreak.lf);
}

class _Underline {
  _Underline(this.range, _Version text) {
    _rangeIn[text.id] = range;
  }

  TextRange range;

  /// Where the underline was in each earlier text. After undo or redo it
  /// returns exactly as it was, even if its word was deleted.
  final _rangeIn = Expando<TextRange>();

  void follow(_Version before, _Version after, TextChange Function() change) =>
      range = _rangeIn[after.id] ??=
          _moveWithLine(before, after) ?? change().move(range);

  /// Where the underline is now, if its line was not edited itself. The line
  /// can have moved, by an edit elsewhere or by a shortcut that moves lines.
  TextRange? _moveWithLine(_Version before, _Version after) {
    final old = before.starts.lastIndexWhere((start) => start <= range.start);
    final line = before.lines[old];
    if (range.end > before.starts[old] + line.length) return null;
    final now = after.lines.indexWhere((other) => identical(other, line));
    if (now < 0) return null;
    final shift = after.starts[now] - before.starts[old];
    return TextRange(start: range.start + shift, end: range.end + shift);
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
    style: re.CodeEditorStyle(
      // From the system, not in the app. If it is missing, the system chooses.
      fontFamily: switch (defaultTargetPlatform) {
        TargetPlatform.macOS => 'Menlo',
        TargetPlatform.windows => 'Consolas',
        _ => 'DejaVu Sans Mono',
      },
      fontFamilyFallback: const ['Courier New', 'monospace'],
    ),
    focusNode: controller._editor.focusNode,
    shortcutsActivatorsBuilder: const Keys(),
    // Off, because it would also double the quote of an accent such as ' + e.
    autocompleteSymbols: false,
  );
}
