import 'dart:async';

import 'package:flutter/foundation.dart';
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

  /// What undo has to do.
  List<TextChange> get back => [
    for (final change in changes.reversed) change.inverse,
  ];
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

  /// The step to take back. [now] is where the underlines are at this moment.
  /// Afterwards they are at `placesBefore`.
  UndoStep undo(Places now) {
    _busy?.cancel();
    final step = _steps[--_done];
    step.placesAfter = now;
    step.placesBefore = movePlaces(now, step.back, known: step.placesBefore);
    return step;
  }

  /// The step to bring back. Afterwards the underlines are at `placesAfter`.
  UndoStep redo(Places now) {
    final step = _steps[_done++];
    // An underline that moved since undo is no longer where the step left it.
    // This makes a map, like {k: v for k, v in now.items() if ...} in Python.
    final same = {
      for (final MapEntry(key: underline, value: parts) in now.entries)
        if (listEquals(parts, step.placesBefore[underline]))
          underline: step.placesAfter[underline]!,
    };
    step.placesBefore = now;
    step.placesAfter = movePlaces(now, step.changes, known: same);
    return step;
  }

  /// Remembers a change that left the text the same, such as moving a line past
  /// an equal one. That is no step, but the step before it takes it along.
  void addToLast(List<TextChange> changes) {
    if (canUndo) _steps[_done - 1].changes.addAll(changes);
  }

  /// Remembers that the app corrected the text that was just typed.
  void correctLast(re.CodeLineEditingValue after, List<TextChange> changes) {
    _steps[_done - 1].after = after;
    addToLast(changes);
  }

  /// Remembers an edit, as a part of the last step or as a new one. [goesOn]:
  /// not even a pause ends the last step, because it is not ready yet.
  void add(
    re.CodeLineEditingValue before,
    re.CodeLineEditingValue after,
    List<TextChange> changes, {
    required Keys? keys,
    required Places places,
    bool goesOn = false,
  }) {
    final waited = before.composing.isValid;
    final sameStep =
        keys != null &&
        keys == _lastKeys &&
        ((_busy?.isActive ?? false) || waited || goesOn) &&
        before.selection == _steps.last.after.selection;
    if (!sameStep) {
      _steps.length = _done;
      _steps.add(UndoStep(before, places));
      _done++;
    }
    // An underline can be added in the middle of a step.
    final step = _steps.last;
    step.placesBefore = movePlaces(places, step.back, known: step.placesBefore);
    step.after = after;
    step.changes.addAll(changes);
    _lastKeys = keys;
    _busy?.cancel();
    _busy = Timer(const Duration(seconds: 1), () {});

    // Linux can take back a waiting accent itself. Then nothing has changed.
    final sameText = after.codeLines.equals(step.before.codeLines);
    if (waited && sameText && step.before.selection.isCollapsed) {
      _steps.length = --_done;
      _lastKeys = null;
    }
  }

  void dispose() => _busy?.cancel();
}
