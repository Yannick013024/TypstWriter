import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:re_editor/re_editor.dart' as re;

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
    _last = value;
    addListener(_remember);
  }

  // Undo.

  /// The text and the cursor after the last change.
  late re.CodeLineEditingValue _last;

  /// Everything that undo can take back, and behind [_done] what redo can
  /// bring back.
  final _steps = <_Step>[];
  int _done = 0;

  /// Runs while the user types or deletes letters without a pause. That is one
  /// step, as in Word.
  Timer? _busy;
  _Keys? _now, _before;

  @override
  bool get canUndo => _done > 0;

  @override
  bool get canRedo => _done < _steps.length;

  @override
  void undo() {
    if (canUndo) _show(_steps[--_done].before);
  }

  @override
  void redo() {
    if (canRedo) _show(_steps[_done++].after);
  }

  void _show(re.CodeLineEditingValue old) {
    _busy?.cancel();
    // An accent in the old text no longer waits for its letter.
    value = _last = old.copyWith(composing: TextRange.empty);
  }

  void _remember() {
    final before = _last;
    _last = value;
    final onlyCursor = identical(before.codeLines, value.codeLines);
    if (onlyCursor) return;
    final sameStep =
        _now != null &&
        _now == _before &&
        ((_busy?.isActive ?? false) || before.composing.isValid) &&
        before.selection == _steps.last.after.selection;
    if (!sameStep) {
      _steps.length = _done;
      _steps.add(_Step(before));
      _done++;
    }
    _steps.last.after = value;
    _before = _now;
    _busy?.cancel();
    _busy = Timer(const Duration(seconds: 1), () {});
  }

  void _with(_Keys keys, VoidCallback edit) {
    _now = keys;
    edit();
    _now = null;
  }

  // Typing, and the accents that wait for a letter.

  @override
  void edit(TextEditingValue newValue) {
    final at = composing.start;
    final waiting = isComposing ? composing.textInside(baseLine.text) : '';
    _with(_Keys.typing, () => super.edit(newValue));
    final stays =
        !isComposing &&
        _accent.hasMatch(waiting) &&
        baseLine.text.startsWith(waiting, at);
    if (stays) _repeatKey();
    _dropped = null;
  }

  /// re_editor drops every key that is pressed while an accent waits for its
  /// letter. So this remembers the key, and offers it to the shortcuts again
  /// once macOS has put the accent in the text.
  late final focusNode = FocusNode(
    onKeyEvent: (_, key) {
      if (key is! KeyUpEvent) _dropped = isComposing ? key : null;
      return KeyEventResult.ignored;
    },
  );
  KeyEvent? _dropped;

  /// One accent without a letter. Input methods for other languages also keep
  /// text waiting, but there Enter or an arrow belongs to the input method.
  static final _accent = RegExp(
    r'''^['"~\p{Sk}\u02C6-\u02DD]$''',
    unicode: true,
  );

  void _repeatKey() {
    final key = _dropped;
    if (key == null) return;
    for (final node in focusNode.ancestors) {
      final result = node.onKeyEvent?.call(node, key);
      if (result != null && result != KeyEventResult.ignored) return;
    }
  }

  // Deleting.

  @override
  void deleteBackward() => _with(_Keys.deleting, () {
    final cursor = selection.extentOffset;
    if (!selection.isCollapsed || cursor == 0) return super.deleteBackward();
    final before = extentLine.substring(0, cursor);
    final behind = extentLine.substring(cursor);
    final accentWaited = _dropped != null;
    final emptyPair =
        before.endsWith('(') && behind.startsWith(')') ||
        before.endsWith('"') && behind.startsWith('"') && !accentWaited;
    _delete(
      cursor - before.characters.last.length,
      emptyPair ? cursor + 1 : cursor,
    );
  });

  @override
  void deleteForward() => _with(_Keys.deleting, () {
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

/// One step of undo. re_editor makes a new [re.CodeLines] for every edit, so
/// keeping the old ones is enough.
class _Step {
  _Step(this.before) : after = before;

  final re.CodeLineEditingValue before;
  re.CodeLineEditingValue after;
}
