import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:re_editor/re_editor.dart' as re;

import 'text_change.dart';
import 'words.dart';

/// re_editor's own controller, with other rules where the programmer chose
/// them. re_editor calls the methods of this class for every key.
class Editing extends re.CodeLineEditingControllerDelegate {
  Editing(String text, re.CodeLineSpanBuilder drawLine, this.onEdit)
    : super(
        delegate: re.CodeLineEditingController(
          codeLines: re.CodeLines.fromText(text),
          spanBuilder: drawLine,
        ),
      ) {
    _last = value;
    now = TextVersion(codeLines);
    addListener(_remember);
  }

  /// Gets every edit, and also undo and redo, as the changes that it made.
  final void Function(List<TextChange> changes) onEdit;

  /// The text of this moment.
  late TextVersion now;

  /// The text and the cursor after the last change.
  late re.CodeLineEditingValue _last;

  /// Runs one command, and remembers what kind of command it is.
  void _run(
    VoidCallback command, {
    _Keys? keys,
    List<TextChange> Function(TextVersion old, re.CodeLineSelection at)?
    changes,
  }) {
    _keys = keys;
    _changes = changes;
    command();
    _keys = null;
    _changes = null;
  }

  _Keys? _keys;
  List<TextChange> Function(TextVersion, re.CodeLineSelection)? _changes;

  /// re_editor calls this after every change, also if only the cursor moved.
  void _remember() {
    final before = _last;
    _last = value;
    var isNewStep = false;
    if (!identical(before.codeLines, codeLines)) {
      final old = now;
      now = TextVersion(codeLines);
      // The text can still be the same, for example after moving an empty line
      // past another empty line. That is not a step of undo.
      final sameText = before.codeLines.equals(codeLines);
      final changes =
          _undoing ??
          (sameText
              ? const <TextChange>[]
              : _changes?.call(old, before.selection) ??
                    [_replaced(old, before)]);
      isNewStep = !sameText && _undoing == null;
      if (isNewStep) _addToSteps(before, changes);
      onEdit(changes);
    }
    _keepLettersWhole();
    if (isNewStep) _steps.last.after = value;
  }

  /// What a command changed that replaces one piece of text: the selection, a
  /// waiting accent, or the text right before or behind the cursor.
  Replaced _replaced(TextVersion old, re.CodeLineEditingValue before) {
    var start = min(
      old.offsetOf(before.selection.start),
      now.offsetOf(selection.start),
    );
    var end = old.offsetOf(before.selection.end);
    if (before.composing.isValid) {
      final line = old.starts[before.selection.baseIndex];
      start = min(start, line + before.composing.start);
      end = max(end, line + before.composing.end);
    }
    final newEnd = max(start, now.length - (old.length - end));
    return Replaced(start, old.length - (now.length - newEnd), newEnd);
  }

  /// Some commands of re_editor calculate a place in a line, and that can be in
  /// the middle of an emoji, or between a letter and its accent.
  void _keepLettersWhole() {
    if (isComposing) return;
    int behindLetter(int line, int offset) {
      final text = codeLines[line].text;
      final letter = CharacterRange.at(text, offset);
      return text.length - letter.stringAfterLength;
    }

    final whole = selection.copyWith(
      baseOffset: behindLetter(selection.baseIndex, selection.baseOffset),
      extentOffset: behindLetter(selection.extentIndex, selection.extentOffset),
    );
    if (whole != selection) selection = whole;
  }

  // Undo.

  /// Everything that undo can take back, and behind [_done] what redo can
  /// bring back.
  final _steps = <_Step>[];
  int _done = 0;

  /// Runs while the user types or deletes letters without a pause. That is one
  /// step, as in Word.
  Timer? _busy;
  _Keys? _lastKeys;
  List<TextChange>? _undoing;

  @override
  bool get canUndo => _done > 0;

  @override
  bool get canRedo => _done < _steps.length;

  @override
  void undo() {
    if (!canUndo) return;
    final step = _steps[--_done];
    _show(step.before, [
      for (final change in step.changes.reversed) change.inverse,
    ]);
  }

  @override
  void redo() {
    if (!canRedo) return;
    final step = _steps[_done++];
    _show(step.after, step.changes);
  }

  void _show(re.CodeLineEditingValue old, List<TextChange> changes) {
    _busy?.cancel();
    _undoing = changes;
    // An accent in the old text no longer waits for its letter.
    value = old.copyWith(composing: TextRange.empty);
    _undoing = null;
    makeCursorCenterIfInvisible();
  }

  void _addToSteps(re.CodeLineEditingValue before, List<TextChange> changes) {
    final sameStep =
        _keys != null &&
        _keys == _lastKeys &&
        ((_busy?.isActive ?? false) || before.composing.isValid) &&
        before.selection == _steps.last.after.selection;
    if (!sameStep) {
      _steps.length = _done;
      _steps.add(_Step(before));
      _done++;
    }
    _steps.last.changes.addAll(changes);
    _lastKeys = _keys;
    _busy?.cancel();
    _busy = Timer(const Duration(seconds: 1), () {});
  }

  // Typing, and the accents that wait for a letter.

  @override
  void edit(TextEditingValue newValue) {
    _run(() => super.edit(newValue), keys: _Keys.typing);
    if (!isComposing && baseLine.text == _lineWithAccent) _repeatKey();
  }

  /// re_editor drops every key that is pressed while an accent waits for its
  /// letter. So this remembers the key, and offers it to the shortcuts again
  /// once the system has put the accent in the text.
  late final focusNode = FocusNode(
    onKeyEvent: (_, key) {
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
  void deleteBackward() => _run(keys: _Keys.deleting, () {
    final cursor = selection.extentOffset;
    if (!selection.isCollapsed || cursor == 0) return super.deleteBackward();
    final before = extentLine.substring(0, cursor);
    final behind = extentLine.substring(cursor);
    // The first, third, fifth " of a line opens a text, the others close one.
    // This is wrong if the text began on an earlier line, or if a loose " stands
    // in front. Then Backspace takes one " too few or too many.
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
  void deleteForward() => _run(keys: _Keys.deleting, () {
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

  @override
  void cut() {
    copy();
    selection.isCollapsed ? deleteSelectionLines() : deleteSelection();
  }

  @override
  void deleteSelectionLines([bool keepExtentOffset = true]) => _run(
    () => super.deleteSelectionLines(keepExtentOffset),
    changes: (old, at) {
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
    changes: (old, at) => [
      Swapped(
        old.starts[at.startIndex - 1],
        old.starts[at.startIndex],
        old.endOf(at.endIndex),
      ),
    ],
  );

  @override
  void moveSelectionLinesDown() => _run(
    super.moveSelectionLinesDown,
    changes: (old, at) => [
      Swapped(
        old.starts[at.startIndex],
        old.starts[at.endIndex + 1],
        old.endOf(at.endIndex + 1),
      ),
    ],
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
  List<TextChange> _startOfLines(TextVersion old, re.CodeLineSelection at) {
    final changes = <TextChange>[];
    for (var line = at.endIndex; line >= at.startIndex; line--) {
      final start = old.starts[line];
      final more = now.lengthOf(line) - old.lengthOf(line);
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
    _busy?.cancel();
    focusNode.dispose();
    super.dispose();
  }
}

/// Keys that are one step of undo as long as the user goes on with them.
enum _Keys { typing, deleting }

/// One step of undo.
class _Step {
  _Step(this.before) : after = before;

  final re.CodeLineEditingValue before;
  re.CodeLineEditingValue after;
  final changes = <TextChange>[];
}

/// The text as it was after one edit. re_editor makes a new [id] for every
/// edit, and undo and redo put an old one back.
class TextVersion {
  TextVersion(this.id) {
    for (final line in id.toList()) {
      starts.add(length + 1);
      length += line.length + 1;
    }
  }

  final re.CodeLines id;

  /// Where each line starts in the text.
  final starts = <int>[];
  int length = -1; // The last line has no line break.

  int endOf(int line) =>
      line + 1 < starts.length ? starts[line + 1] - 1 : length;
  int lengthOf(int line) => endOf(line) - starts[line];
  int offsetOf(re.CodeLinePosition place) => starts[place.index] + place.offset;
}
