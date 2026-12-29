import 'dart:async';

import 'package:re_editor/re_editor.dart' as re;

import 'text_change.dart';
import 'underlines.dart';

/// Keys that are one step of undo as long as the user goes on with them.
enum Keys { typing, deleting }

/// One step of undo: the text and the cursor on both sides of it, and what
/// changed in between.
class UndoStep {
  UndoStep(this.before, this.placesBefore) : after = before;

  final re.CodeLineEditingValue before;
  re.CodeLineEditingValue after;
  final changes = <TextChange>[];

  /// Where the underlines were on both sides.
  Places placesBefore;
  Places placesAfter = const {};
}

/// Everything that undo can take back and redo can bring back.
class UndoSteps {
  final _steps = <UndoStep>[];

  /// The number of steps that are not undone. The steps behind it are for redo.
  int _done = 0;

  /// Runs while the user types or deletes letters without a pause. That is one
  /// step, as in Word.
  Timer? _busy;
  Keys? _lastKeys;

  bool get canUndo => _done > 0;
  bool get canRedo => _done < _steps.length;

  /// The step to take back. [now] is where the underlines are at this moment, so
  /// that redo also knows the ones that were added after the step.
  ///
  /// `step..placesAfter = now` sets a field of the step, and gives the step.
  UndoStep undo(Places now) {
    _busy?.cancel();
    return _steps[--_done]..placesAfter = now;
  }

  /// The step to bring back.
  UndoStep redo(Places now) => _steps[_done++]..placesBefore = now;

  /// Remembers an edit, as a part of the last step or as a new one.
  void add(
    re.CodeLineEditingValue before,
    re.CodeLineEditingValue after,
    List<TextChange> changes, {
    required Keys? keys,
    required Places places,
  }) {
    final waited = before.composing.isValid;
    final sameStep =
        keys != null &&
        keys == _lastKeys &&
        ((_busy?.isActive ?? false) || waited) &&
        before.selection == _steps.last.after.selection;
    if (!sameStep) {
      _steps.length = _done;
      _steps.add(UndoStep(before, places));
      _done++;
    }
    _steps.last
      ..after = after
      ..changes.addAll(changes);
    _lastKeys = keys;
    _busy?.cancel();
    _busy = Timer(const Duration(seconds: 1), () {});

    // Linux can take back a waiting accent itself. Then nothing has changed.
    if (waited && after == _steps.last.before) {
      _steps.length = --_done;
      _lastKeys = null;
    }
  }

  void dispose() => _busy?.cancel();
}
