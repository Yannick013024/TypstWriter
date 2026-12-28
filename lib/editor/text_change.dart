import 'dart:math';

import 'package:flutter/widgets.dart';

/// One edit: the text between [start] and [oldEnd] was replaced by the text
/// that now stands between [start] and [newEnd].
class TextChange {
  /// Finds the edit that turned [before] into [after]. Comparing alone is not
  /// enough: an f typed in front of `fout` could also be the second one of
  /// `ffout`. The [cursor], which stands behind an edit, tells which it was.
  TextChange.between(String before, String after, int cursor) {
    final shortest = min(before.length, after.length);
    var sameAtEnd = after.length - cursor;
    if (!before.endsWith(after.substring(cursor))) {
      sameAtEnd = 0;
      while (sameAtEnd < shortest &&
          before[before.length - 1 - sameAtEnd] ==
              after[after.length - 1 - sameAtEnd]) {
        sameAtEnd++;
      }
    }
    var same = 0;
    while (same < shortest - sameAtEnd && before[same] == after[same]) {
      same++;
    }
    start = same;
    oldEnd = before.length - sameAtEnd;
    newEnd = after.length - sameAtEnd;
  }

  late final int start, oldEnd, newEnd;

  /// Where [range] is after this edit.
  TextRange move(TextRange range) {
    final shift = oldEnd <= range.start ? newEnd - oldEnd : 0;
    return TextRange(start: range.start + shift, end: range.end + shift);
  }
}
