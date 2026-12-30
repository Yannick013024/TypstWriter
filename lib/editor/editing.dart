import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:re_editor/re_editor.dart' as re;

import 'keys.dart';
import 'underlines.dart';
import 'undo_steps.dart';
import 'words.dart';

/// re_editor's own controller, with other rules where the programmer chose
/// them. re_editor calls the methods of this class for every key.
class Editing extends re.CodeLineEditingControllerDelegate {
  Editing(String text, re.CodeLineSpanBuilder drawLine)
    : super(
        delegate: re.CodeLineEditingController(
          codeLines: re.CodeLines.fromText(text),
          spanBuilder: drawLine,
        ),
      ) {
    _last = codeLines;
    _finished = value;
    lineStarts = _startsOf(codeLines);
    addListener(_remember);
  }

  /// Where the underlines are at this moment.
  List<TextRange> underlines = [];

  /// Where each line starts in the text.
  late List<int> lineStarts;

  /// The lines after the last change.
  late re.CodeLines _last;

  /// re_editor calls this after every change, also if only the cursor moved.
  void _remember() {
    final whole = _wholeLetters();
    if (whole != selection) {
      selection = whole; // This calls _remember again.
      return;
    }
    if (!identical(_last, codeLines)) _followText();
    if (isComposing || hasLooseSigns) {
      _undoSteps.restartPause();
    } else {
      _rememberStep();
    }
  }

  /// Keeps [lineStarts] and [underlines] right.
  void _followText() {
    final old = _last;
    _last = codeLines;
    lineStarts = _startsOf(codeLines);
    if (underlines.isEmpty) return;
    underlines = moveUnderlines(
      underlines,
      old.asString(re.TextLineBreak.lf),
      codeLines.asString(re.TextLineBreak.lf),
      cursor: lineStarts[selection.endIndex] + selection.endOffset,
    );
  }

  static List<int> _startsOf(re.CodeLines lines) {
    final starts = <int>[];
    var next = 0;
    for (final line in lines.toList()) {
      starts.add(next);
      next += line.length + 1;
    }
    return starts;
  }

  /// The selection without half letters. Some commands of re_editor calculate a
  /// place in a line, and that can be in the middle of an emoji, or between a
  /// letter and its accent.
  re.CodeLineSelection _wholeLetters() {
    if (isComposing) return selection;
    int behindLetter(int line, int offset) {
      final text = codeLines[line].text;
      final letter = CharacterRange.at(text, offset);
      return text.length - letter.stringAfterLength;
    }

    return selection.copyWith(
      baseOffset: behindLetter(selection.baseIndex, selection.baseOffset),
      extentOffset: behindLetter(selection.extentIndex, selection.extentOffset),
    );
  }

  // Undo.

  final _undoSteps = UndoSteps();

  /// The text and the cursor before the next step. An accent that still waits,
  /// or has the wrong sign, is not in it. So undo never shows one.
  late re.CodeLineEditingValue _finished;

  /// The keys that make the next step, or null for any other command.
  Keys? _keys;

  void _run(Keys keys, VoidCallback command) {
    _keys = keys;
    command();
    _remember(); // Forgets the keys, also if the command changed nothing.
  }

  void _rememberStep() {
    if (!_finished.codeLines.equals(codeLines)) {
      _undoSteps.add(_finished, value, _keys);
    }
    _finished = value;
    _keys = null;
  }

  @override
  void undo() => _show(_undoSteps.undo());

  @override
  void redo() => _show(_undoSteps.redo());

  void _show(re.CodeLineEditingValue? next) {
    if (next == null) return;
    _finished = next; // So this is no new step.
    value = next;
    makeCursorCenterIfInvisible();
  }

  // Typing, and the accents that wait for a letter.

  @override
  void edit(TextEditingValue newValue) {
    final at = _waitingSign;
    final text = newValue.text;
    if (at != null && at < text.length && newValue.composing.start != at) {
      if (_signs.containsKey(text[at])) _looseSigns.add(at);
    }
    _run(Keys.typing, () => super.edit(newValue));
    if (hasLooseSigns) _useSignsWithoutKey();
    if (isComposing || baseLine.text != _lineWithAccent) return;
    if (const EditorShortcuts().take(_droppedKey!)) _useSignsOfTypst();
    _repeatKey();
  }

  /// Some keyboard layouts of macOS have their own character for an accent that
  /// gets no letter. This is what Typst has in its place.
  static const _signs = {'ˆ': '^', '˜': '~'};

  /// Where such accents became loose in the line with the cursor. The user typed
  /// them just now, so they still have to become a sign of Typst.
  final _looseSigns = <int>[];
  bool get hasLooseSigns => _looseSigns.isNotEmpty;

  /// Where such an accent waits for its letter, or null. Always null on Windows
  /// and Linux, so there no sign ever changes.
  int? get _waitingSign =>
      defaultTargetPlatform == TargetPlatform.macOS &&
          isComposing &&
          _signs.containsKey(composing.textInside(baseLine.text))
      ? composing.start
      : null;

  /// Never call this while macOS may keep the next accent waiting: a change of
  /// the app makes macOS forget it. At a key event all text of the keys before it
  /// has arrived, and the key itself has given no text yet. So then it is safe if
  /// nothing waits, and also at a command of the editor, which gives no text. Any
  /// other key may still give text, so there the next key event does it.
  void _useSignsOfTypst() {
    if (_looseSigns.isEmpty) return;
    var text = baseLine.text;
    for (final at in _looseSigns) {
      final sign = at < text.length ? _signs[text[at]] : null;
      if (sign != null) text = text.replaceRange(at, at + 1, sign);
    }
    _looseSigns.clear();
    final lines = re.CodeLines.from(codeLines);
    lines[selection.baseIndex] = baseLine.copyWith(text: text);
    value = value.copyWith(codeLines: lines);
  }

  /// Text can also come without a key: from the list of symbols of macOS, from
  /// dictation, or if the user chooses another keyboard layout. Then no key event
  /// follows. The next frame, because this too can come in two messages.
  void _useSignsWithoutKey() => WidgetsBinding.instance
    ..addPostFrameCallback((_) {
      final byKey = HardwareKeyboard.instance.physicalKeysPressed.isNotEmpty;
      if (!isComposing && !byKey) _useSignsOfTypst();
    })
    ..ensureVisualUpdate();

  /// A click or another window ends the waiting, without a message of macOS.
  @override
  void clearComposing() {
    if (_waitingSign case final at?) _looseSigns.add(at);
    _useSignsOfTypst();
    super.clearComposing();
  }

  /// re_editor drops every key that is pressed while an accent waits for its
  /// letter. So this remembers the key, and offers it to the shortcuts again
  /// once the system has put the accent in the text.
  late final focusNode = FocusNode(
    onKeyEvent: (_, key) {
      if (!isComposing) _useSignsOfTypst();
      if (key is KeyUpEvent) return KeyEventResult.ignored;
      final line = baseLine.text;
      final waits = isComposing && _accent.hasMatch(composing.textInside(line));
      _droppedKey = waits ? key : null;
      _lineWithAccent = waits ? line : null;
      return KeyEventResult.ignored;
    },
  );
  KeyEvent? _droppedKey;
  String? _lineWithAccent;
  bool _repeating = false;

  /// One accent without a letter. Input methods for other languages also keep
  /// text waiting, but there Enter or an arrow belongs to the input method.
  static final _accent = RegExp(
    r'''^['"~\p{Sk}\u02C6-\u02DD]$''',
    unicode: true,
  );

  void _repeatKey() {
    final key = _droppedKey!;
    _droppedKey = _lineWithAccent = null;
    _repeating = true;
    for (final node in focusNode.ancestors) {
      final result = node.onKeyEvent?.call(node, key);
      if (result != null && result != KeyEventResult.ignored) break;
    }
    _repeating = false;
  }

  // Deleting.

  /// re_editor removes both quotes of an empty pair. But Backspace while an
  /// accent waits only removes that accent, and never a quote behind it.
  @override
  void deleteBackward() => _run(
    Keys.deleting,
    () => _repeating
        ? _delete(selection.extentOffset - 1, selection.extentOffset)
        : super.deleteBackward(),
  );

  @override
  void deleteForward() => _run(Keys.deleting, super.deleteForward);

  @override
  void deleteWordBackward() {
    final cursor = selection.extentOffset;
    if (!selection.isCollapsed || cursor == 0) return deleteBackward();
    _delete(wordStart(extentLine.text, cursor), cursor);
  }

  @override
  void deleteWordForward() {
    final cursor = selection.extentOffset;
    if (!selection.isCollapsed || cursor == extentLine.length) {
      return deleteForward();
    }
    _delete(cursor, wordEnd(extentLine.text, cursor));
  }

  /// Deletes a part of the line with the cursor.
  void _delete(int start, int end) => replaceSelection(
    '',
    re.CodeLineSelection(
      baseIndex: selection.extentIndex,
      baseOffset: start,
      extentIndex: selection.extentIndex,
      extentOffset: end,
    ),
  );

  // Whole words.

  @override
  void moveCursorToWordBoundaryBackward() => _moveTo(_wordLeft);

  @override
  void moveCursorToWordBoundaryForward() => _moveTo(_wordRight);

  // re_editor swapped these two names: Forward selects to the left.
  @override
  void extendSelectionToWordBoundaryForward() => _selectTo(_wordLeft);

  @override
  void extendSelectionToWordBoundaryBackward() => _selectTo(_wordRight);

  /// The start of the word on the left. From the start of a line it goes on in
  /// the line above, as in re_editor.
  re.CodeLinePosition get _wordLeft {
    // As in JavaScript: let { index, offset } = selection.extent
    var re.CodeLinePosition(:index, :offset) = selection.extent;
    if (offset == 0 && index > 0) offset = codeLines[--index].length;
    return _place(index, wordStart(codeLines[index].text, offset));
  }

  re.CodeLinePosition get _wordRight {
    var re.CodeLinePosition(:index, :offset) = selection.extent;
    final last = codeLines.length - 1;
    if (offset == codeLines[index].length && index < last) {
      index++;
      offset = 0;
    }
    return _place(index, wordEnd(codeLines[index].text, offset));
  }

  re.CodeLinePosition _place(int index, int offset) =>
      re.CodeLinePosition(index: index, offset: offset);

  void _moveTo(re.CodeLinePosition place) {
    selection = re.CodeLineSelection.fromPosition(position: place);
    makeCursorVisible();
  }

  void _selectTo(re.CodeLinePosition place) {
    selection = selection.copyWith(
      extentIndex: place.index,
      extentOffset: place.offset,
    );
    makeCursorVisible();
  }

  @override
  void dispose() {
    _looseSigns.clear(); // The next frame can still come.
    _undoSteps.dispose();
    focusNode.dispose();
    super.dispose();
  }
}
