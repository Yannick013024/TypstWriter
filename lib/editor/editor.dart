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
    _editor = Editing(text, _drawLine, _onEdit);
  }

  late final Editing _editor;
  final _underlines = <_Underline>[];

  String get text => _editor.text;

  /// Underlines a part of [text]. The line moves along with edits. It grows
  /// only when typing inside it, and disappears together with its text.
  void underline(TextRange range) {
    _underlines.add(_Underline(range, _editor.now));
    _editor.forceRepaint();
  }

  void dispose() => _editor.dispose();

  void _onEdit(List<TextChange> changes) {
    for (final underline in _underlines) {
      underline.follow(_editor.now, changes);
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
    final lineStart = _editor.now.starts[index];
    final ranges = [for (final underline in _underlines) ...underline.ranges]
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

class _Underline {
  _Underline(TextRange range, TextVersion text) : ranges = [range] {
    _rangesIn[text.id] = ranges;
  }

  /// Usually one. An underline over two lines gets two parts if one of the lines
  /// moves away, and none if its text is deleted.
  List<TextRange> ranges;

  /// Where the underline was in each earlier text. After undo or redo it
  /// returns exactly as it was, even if its word was deleted. An Expando is like
  /// a WeakMap in JavaScript: it forgets a text that undo no longer needs.
  final _rangesIn = Expando<List<TextRange>>();

  void follow(TextVersion now, List<TextChange> changes) {
    for (final change in changes) {
      ranges = [for (final range in ranges) ...change.move(range)];
    }
    ranges = _rangesIn[now.id] ??= ranges;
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
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      _editor(),
      // re_editor ignores the mouse while an accent waits for its letter. This
      // layer lies on top, gets every click first, and ends the waiting.
      Positioned.fill(
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => controller._editor.clearComposing(),
        ),
      ),
    ],
  );

  Widget _editor() => re.CodeEditor(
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
