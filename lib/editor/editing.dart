import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:re_editor/re_editor.dart' as re;

import 'keys.dart';
import 'text_change.dart';
import 'underlines.dart';
import 'words.dart';

/// Calculates what a command changed, from the lines and the value before it.
typedef Changes = List<TextChange> Function(
  Lines old,
  re.CodeLineEditingValue before,
);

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
    _last = value;
    lines = Lines(codeLines);
    addListener(_remember);
  }

  /// Where the underlines are at this moment.
  Places underlines = {};

  /// Where the lines of the text are at this moment.
  late Lines lines;

  /// The text and the cursor after the last change.
  late re.CodeLineEditingValue _last;

  /// Runs one command. [changes] is needed if the command does not simply
  /// replace one piece of text.
  void _run(VoidCallback command, {Changes? changes}) {
    _changes = changes;
    command();
    _changes = null;
  }

  Changes? _changes;

  /// re_editor calls this after every change, also if only the cursor moved.
  void _remember() {
    final whole = _wholeLetters();
    if (whole != selection) {
      selection = whole; // This calls _remember again.
      return;
    }
    final before = _last;
    _last = value;
    if (!identical(before.codeLines, codeLines)) _rememberEdit(before);
  }

  void _rememberEdit(re.CodeLineEditingValue before) {
    _typing?.cancel(); // Any other edit ends the step of the letters before it.
    final old = lines;
    lines = Lines(codeLines);
    final List<TextChange> changes;
    if (_changes != null) {
      changes = _changes!(old, before);
    } else {
      changes = [
        Replaced.between(
          before.codeLines.asString(re.TextLineBreak.lf),
          codeLines.asString(re.TextLineBreak.lf),
          lines.offsetOf(selection.end),
        ),
      ];
    }
    underlines = movePlaces(underlines, changes);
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

  /// Runs while the user types without a pause.
  Timer? _typing;

  void _startPause() {
    _typing?.cancel();
    _typing = Timer(const Duration(seconds: 1), () {});
  }

  @override
  void undo() => _step(super.undo, () => canUndo);

  @override
  void redo() => _step(super.redo, () => canRedo);

  /// re_editor also remembers steps that only moved the cursor, and sometimes a
  /// text in which an accent waits. Undo and redo go past them.
  void _step(VoidCallback undoOrRedo, bool Function() more) {
    final old = codeLines;
    do {
      undoOrRedo();
    } while (more() && (isComposing || codeLines.equals(old)));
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
    // re_editor starts a new step of undo in every runRevocableOp.
    final goesOn = isComposing || hasLooseSigns || (_typing?.isActive ?? false);
    goesOn ? super.edit(newValue) : runRevocableOp(() => super.edit(newValue));
    _startPause();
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

  /// Where such an accent waits for its letter, or null.
  int? get _waitingSign =>
      isComposing && _signs.containsKey(composing.textInside(baseLine.text))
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
    _startPause();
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

  @override
  void deleteBackward() => _run(() {
    final cursor = selection.extentOffset;
    if (!selection.isCollapsed || cursor == 0) return super.deleteBackward();
    final before = extentLine.substring(0, cursor);
    final behind = extentLine.substring(cursor);
    // The first, third, fifth " of a line opens a text, the others close one.
    // This is wrong if the text began on an earlier line, or if a loose " stands
    // in front. Then Backspace takes one " too few or too many. The programmer
    // accepted this limit until phase 3.
    final opensText = '"'.allMatches(before).length.isOdd && !_repeating;
    final emptyPair =
        before.endsWith('(') && behind.startsWith(')') ||
        before.endsWith('"') && behind.startsWith('"') && opensText;
    _delete(
      cursor - before.characters.last.length,
      emptyPair ? cursor + 1 : cursor,
    );
  });

  @override
  void deleteForward() => _run(() {
    final cursor = selection.extentOffset;
    if (!selection.isCollapsed || cursor == extentLine.length) {
      return super.deleteForward();
    }
    final behind = extentLine.substring(cursor).characters;
    _delete(cursor, cursor + behind.first.length);
  });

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

  /// The same as in re_editor. But there, cut() would call re_editor's own
  /// methods for deleting, and not the ones of this class.
  @override
  void cut() {
    copy();
    selection.isCollapsed ? deleteSelectionLines() : deleteSelection();
  }

  @override
  void deleteSelectionLines([bool keepExtentOffset = true]) => _run(
    () => super.deleteSelectionLines(keepExtentOffset),
    changes: (old, before) {
      final at = before.selection;
      // With the line break behind the lines, or else the one in front.
      final isLast = at.endIndex == old.starts.length - 1;
      final start = old.starts[at.startIndex] - (isLast ? 1 : 0);
      final end = isLast ? old.length : old.starts[at.endIndex + 1];
      return [Replaced(max(0, start), end, max(0, start))];
    },
  );

  // Lines.

  @override
  void moveSelectionLinesUp() => _run(
    super.moveSelectionLinesUp,
    changes: (old, before) {
      // As in JavaScript: const { startIndex, endIndex } = before.selection
      final re.CodeLineSelection(:startIndex, :endIndex) = before.selection;
      return [old.swap(startIndex - 1, startIndex, endIndex)];
    },
  );

  @override
  void moveSelectionLinesDown() => _run(
    super.moveSelectionLinesDown,
    changes: (old, before) {
      final re.CodeLineSelection(:startIndex, :endIndex) = before.selection;
      return [old.swap(startIndex, endIndex + 1, endIndex + 1)];
    },
  );

  /// Ctrl+T: the letters on both sides of the cursor change places. At the end
  /// of a line that are the last two. A line break counts as a letter.
  @override
  void transposeCharacters() => _run(
    super.transposeCharacters,
    changes: (old, before) {
      final text = before.codeLines.asString(re.TextLineBreak.lf);
      final cursor = old.offsetOf(before.selection.extent);
      final atEnd = cursor == old.endOf(before.selection.extentIndex);
      var left = text.substring(0, cursor).characters;
      var right = text.substring(cursor).characters;
      if (atEnd) {
        right = left.takeLast(1);
        left = left.skipLast(1);
      }
      final middle = left.string.length;
      final start = middle - left.last.length;
      return [Swapped(start, middle, middle, middle + right.first.length)];
    },
  );

  @override
  void applyIndent() {
    final isWholeLine =
        !selection.isCollapsed &&
        selection.startOffset == 0 &&
        selection.endOffset == endLine.length;
    final perLine = !selection.isSameLine || isWholeLine;
    _run(super.applyIndent, changes: perLine ? _startOfLines : null);
  }

  @override
  void applyOutdent() => _run(super.applyOutdent, changes: _startOfLines);

  /// Tab changes every selected line, and only the spaces at its start. The
  /// last line comes first, so that the places above it stay right.
  List<TextChange> _startOfLines(Lines old, re.CodeLineEditingValue before) {
    final at = before.selection;
    final changes = <TextChange>[];
    for (var line = at.endIndex; line >= at.startIndex; line--) {
      final start = old.starts[line];
      final more = lines.lengthOf(line) - old.lengthOf(line);
      changes.add(Replaced(start, start + max(0, -more), start + max(0, more)));
    }
    return changes;
  }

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
    _typing?.cancel();
    focusNode.dispose();
    super.dispose();
  }
}

/// Where each line starts in the text.
class Lines {
  Lines(re.CodeLines codeLines) {
    for (final line in codeLines.toList()) {
      starts.add(length + 1);
      length += line.length + 1;
    }
  }

  final starts = <int>[];

  /// The length of the whole text.
  int length = -1; // The last line has no line break.

  int endOf(int line) =>
      line + 1 < starts.length ? starts[line + 1] - 1 : length;
  int lengthOf(int line) => endOf(line) - starts[line];
  int offsetOf(re.CodeLinePosition place) => starts[place.index] + place.offset;

  /// The lines from [first] until [second] change places with the lines from
  /// [second] up to and including [last].
  Swapped swap(int first, int second, int last) =>
      Swapped(starts[first], endOf(second - 1), starts[second], endOf(last));
}
