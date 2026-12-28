import 'dart:math';

import 'package:flutter/widgets.dart';

/// One edit: the text between [start] and [oldEnd] was replaced by the text
/// that now stands between [start] and [newEnd].
class TextChange {
  TextChange.between(String before, String after) {
    final shortest = min(before.length, after.length);
    var same = 0;
    while (same < shortest && before[same] == after[same]) {
      same++;
    }
    start = same;
    var sameAtEnd = 0;
    while (sameAtEnd < shortest - start &&
        before[before.length - 1 - sameAtEnd] ==
            after[after.length - 1 - sameAtEnd]) {
      sameAtEnd++;
    }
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
