import 'dart:math';

import 'package:flutter/widgets.dart';

/// One change of the text, exactly as a command made it. Comparing the old and
/// the new text is not enough: an f typed in front of `fout` could also be the
/// second one of `ffout`.
sealed class TextChange {
  const TextChange();

  /// Where [range] is after this change. It can be gone, or be in two parts.
  List<TextRange> move(TextRange range);

  /// The change that takes this one back.
  TextChange get inverse;
}

/// The text between [start] and [oldEnd] was replaced by the text that now
/// stands between [start] and [newEnd].
class Replaced extends TextChange {
  const Replaced(this.start, this.oldEnd, this.newEnd);

  final int start, oldEnd, newEnd;

  @override
  Replaced get inverse => Replaced(start, newEnd, oldEnd);

  /// The range grows when the change is inside it, and loses what was replaced
  /// or deleted. New text at its edges stays outside.
  @override
  List<TextRange> move(TextRange range) {
    // A switch in Dart gives a value, and `final at when at >= oldEnd` means:
    // call it `at`, and take this line if at >= oldEnd. In TypeScript:
    // at >= oldEnd ? at + newEnd - oldEnd : at >= start ? newEnd : at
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
    return [if (from < to) TextRange(start: from, end: to)];
  }
}

/// Two neighbouring blocks of whole lines changed places. The first one starts
/// at [start], the second one starts at [middle] and ends at [end].
class Swapped extends TextChange {
  const Swapped(this.start, this.middle, this.end);

  final int start, middle, end;

  @override
  Swapped get inverse => Swapped(start, start + end - middle + 1, end);

  @override
  List<TextRange> move(TextRange range) {
    final parts = <TextRange>[];
    void part(int from, int to, int shift) {
      final a = max(range.start, from) + shift;
      final b = min(range.end, to) + shift;
      if (a >= b) return;
      final joins = parts.isNotEmpty && a - parts.last.end <= 1;
      final first = joins ? parts.removeLast().start : a;
      parts.add(TextRange(start: first, end: b));
    }

    // In the new order, so that parts that touch again become one.
    part(0, start, 0);
    part(middle, end, start - middle);
    part(start, middle - 1, end - middle + 1);
    part(end, max(end, range.end), 0);
    return parts;
  }
}
