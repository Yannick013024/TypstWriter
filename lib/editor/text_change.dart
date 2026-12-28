import 'dart:math';

import 'package:flutter/widgets.dart';

/// One edit: the text between [start] and [oldEnd] was replaced by the text
/// that now stands between [start] and [newEnd].
class TextChange {
  /// Finds the edit that turned [before] into [after]. Comparing alone is not
  /// enough: an f typed in front of `fout` could also be the second one of
  /// `ffout`. So this also uses the start of the selection before the edit, and
  /// the [cursor] after it, which stands behind the new text.
  TextChange.between(
    String before,
    String after, {
    required int selectionStart,
    required int cursor,
  }) {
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
    final longest = min(shortest - sameAtEnd, selectionStart);
    while (same < longest && before[same] == after[same]) {
      same++;
    }
    start = same;
    oldEnd = before.length - sameAtEnd;
    newEnd = after.length - sameAtEnd;
  }

  late final int start, oldEnd, newEnd;

  /// Where [range] is after this edit. It grows when the edit is inside it, and
  /// loses what was replaced or deleted. New text at its edges stays outside.
  TextRange move(TextRange range) {
    final from = switch (range.start) {
      final at when at >= oldEnd => at + newEnd - oldEnd,
      final at when at >= start => newEnd,
      final at => at,
    };
    final to = switch (range.end) {
      final at when at <= start => at,
      final at when at <= oldEnd => start,
      final at => at + newEnd - oldEnd,
    };
    // If all of its text is gone, `to` can be in front of `from`.
    return TextRange(start: from, end: max(from, to));
  }
}
