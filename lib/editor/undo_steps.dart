import 'dart:async';

import 'package:re_editor/re_editor.dart' as re;

/// Keys that are one step of undo as long as the user goes on with them.
enum Keys { typing, deleting }

/// Everything that undo can take back and redo can bring back.
class UndoSteps {
  /// The text and the cursor on both sides of each step. As in TypeScript:
  /// { before: CodeLineEditingValue, after: CodeLineEditingValue }[]
  final _steps =
      <({re.CodeLineEditingValue before, re.CodeLineEditingValue after})>[];

  /// The number of steps that are not undone. The steps behind it are for redo.
  int _done = 0;

  /// What the user is busy with. A pause of one second ends it.
  Keys? _busy;
  Timer? _pause;

  /// Remembers an edit, as a part of the last step or as a new one. [keys] is
  /// null for an edit that always is a step of its own.
  void add(
    re.CodeLineEditingValue before,
    re.CodeLineEditingValue after,
    Keys? keys,
  ) {
    // Not at another place, and not if the user selected something first.
    final goesOn =
        keys != null &&
        keys == _busy &&
        before.selection == _steps.last.after.selection;
    if (goesOn) before = _steps[--_done].before;
    _steps.length = _done;
    _steps.add((before: before, after: after));
    _done++;
    _busy = keys;
    restartPause();
  }

  void restartPause() {
    _pause?.cancel();
    _pause = Timer(const Duration(seconds: 1), () => _busy = null);
  }

  /// What the editor has to show, or null if there is nothing to undo.
  re.CodeLineEditingValue? undo() {
    _busy = null;
    return _done > 0 ? _steps[--_done].before : null;
  }

  re.CodeLineEditingValue? redo() {
    _busy = null;
    return _done < _steps.length ? _steps[_done++].after : null;
  }

  void dispose() => _pause?.cancel();
}
