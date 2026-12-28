import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:re_editor/re_editor.dart' as re;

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

  /// The text and the cursor after the last change.
  late re.CodeLineEditingValue _last;

  /// Everything that undo can take back, and behind [_done] what redo can
  /// bring back.
  final _steps = <_Step>[];
  int _done = 0;

  /// Runs while the user types without a pause.
  Timer? _typing;
  bool _sameStep = false;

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
    _typing?.cancel();
    value = _last = old;
  }

  void _remember() {
    final before = _last;
    _last = value;
    if (identical(before.codeLines, value.codeLines))
      return; // Only the cursor.
    if (!_sameStep) {
      _typing?.cancel();
      _steps.length = _done;
      _steps.add(_Step(before));
      _done++;
    }
    _steps.last.after = value;
  }

  /// Typing. Everything typed without a pause is one step.
  @override
  void edit(TextEditingValue newValue) {
    _sameStep = _typing?.isActive ?? false;
    super.edit(newValue);
    _sameStep = false;
    _typing?.cancel();
    _typing = Timer(const Duration(seconds: 1), () {});
  }

  @override
  void dispose() {
    _typing?.cancel();
    super.dispose();
  }
}

/// One step of undo. re_editor makes a new [re.CodeLines] for every edit, so
/// keeping the old ones is enough.
class _Step {
  _Step(this.before) : after = before;

  final re.CodeLineEditingValue before;
  re.CodeLineEditingValue after;
}
