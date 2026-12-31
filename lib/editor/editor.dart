import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:re_editor/re_editor.dart' as re;

import 'editing.dart';
import 'keys.dart';

/// The text of one editor. Every place in it counts in UTF-16 units, as in any
/// Dart string, and a line break counts as one. Tells its listeners when the text
/// changed, and not when only the cursor moved.
class EditorController extends ChangeNotifier {
  EditorController({String text = ''}) {
    _editor = Editing(text, _drawLine)..addListener(_tell);
    _told = _editor.codeLines;
  }

  late final Editing _editor;

  /// The lines at the last signal.
  late re.CodeLines _told;

  /// Runs after every change, also if only the cursor moved.
  void _tell() {
    if (_editor.hasLooseSigns) return; // The right sign follows.
    final lines = _editor.codeLines;
    if (identical(lines, _told)) return; // Only the cursor moved.
    final sameText = lines.equals(_told);
    _told = lines;
    if (!sameText) notifyListeners();
  }

  String get text => _editor.text;

  /// Underlines a part of [text]. The line moves along with edits. It grows
  /// only when typing inside it, and disappears together with its text.
  void underline(TextRange range) {
    _editor.underlines.add(range);
    _editor.forceRepaint();
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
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
    final lineStart = _editor.lineStarts[index];
    final ranges = [..._editor.underlines]
      ..sort((a, b) => a.start.compareTo(b.start));
    final view = context.findAncestorWidgetOfExactType<EditorView>()!;
    final underlined = TextStyle(
      decoration: TextDecoration.underline,
      decorationColor: view.colours.underline,
    );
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
      pieces.add(TextSpan(text: text.substring(start, end), style: underlined));
      done = end;
    }
    if (pieces.isEmpty) return textSpan;
    pieces.add(TextSpan(text: text.substring(done)));
    return TextSpan(style: style, children: pieces);
  }
}

/// The colours in the editor. The background is what lies behind the editor.
class EditorColours {
  const EditorColours({
    this.text = const Color(0xFF000000),
    this.cursor = const Color(0xFF000000),
    this.selection = const Color(0xFFB3D7FF),
    this.underline = const Color(0xFFD32F2F),
  });

  final Color text;
  final Color cursor;
  final Color selection;
  final Color underline;
}

/// The code editor. The rest of the app only sees this file, never the package
/// behind it, so that the package can be replaced.
class EditorView extends StatelessWidget {
  const EditorView({
    super.key,
    required this.controller,
    this.colours = const EditorColours(),
  });

  final EditorController controller;
  final EditorColours colours;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      Actions(actions: _actions, child: _editor()),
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

  /// The commands of Flutter that also come from outside the editor, such as from
  /// the menu bar of the Mac. A key does not come here: re_editor takes it.
  Map<Type, Action<Intent>> get _actions {
    final editor = controller._editor;
    Action<T> run<T extends Intent>(void Function(T intent) command) =>
        CallbackAction<T>(
          onInvoke: (intent) {
            editor.clearComposing(); // As at a click.
            command(intent);
            return null;
          },
        );
    return {
      UndoTextIntent: run<UndoTextIntent>((_) => editor.undo()),
      RedoTextIntent: run<RedoTextIntent>((_) => editor.redo()),
      CopySelectionTextIntent: run<CopySelectionTextIntent>(
        (intent) => intent.collapseSelection ? editor.cut() : editor.copy(),
      ),
      PasteTextIntent: run<PasteTextIntent>((_) => editor.paste()),
      SelectAllTextIntent: run<SelectAllTextIntent>((_) => editor.selectAll()),
    };
  }

  Widget _editor() => re.CodeEditor(
    controller: controller._editor,
    style: re.CodeEditorStyle(
      textColor: colours.text,
      cursorColor: colours.cursor,
      selectionColor: colours.selection,
      // From the system, not in the app. If it is missing, the system chooses.
      fontFamily: switch (defaultTargetPlatform) {
        TargetPlatform.macOS => 'Menlo',
        TargetPlatform.windows => 'Consolas',
        _ => 'DejaVu Sans Mono',
      },
      fontFamilyFallback: [
        'Courier New',
        'monospace',
        // Not a font. re_editor draws its lines in new colours only once
        // something about the font also changes. As numbers, because a release
        // build writes every Color as "Instance of 'Color'".
        '${colours.text.toARGB32()} ${colours.underline.toARGB32()}',
      ],
    ),
    focusNode: controller._editor.focusNode,
    shortcutsActivatorsBuilder: const EditorShortcuts(),
    // Off, because it would also double the quote of an accent such as ' + e.
    autocompleteSymbols: false,
  );
}

/// A click in [child] leaves the keyboard with the editor. Without this,
/// re_editor stops listening to the keyboard at every click outside the text.
class KeepsKeyboard extends StatelessWidget {
  const KeepsKeyboard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => re.CodeEditorTapRegion(child: child);
}
