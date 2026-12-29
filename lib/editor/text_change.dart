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

/// Two pieces of text changed places. The first one was between [start] and
/// [firstEnd], the second one between [secondStart] and [end]. The text in
/// between, such as a line break, stays in between.
class Swapped extends TextChange {
  const Swapped(this.start, this.firstEnd, this.secondStart, this.end);

  final int start, firstEnd, secondStart, end;

  @override
  Swapped get inverse =>
      Swapped(start, start + end - secondStart, start + end - firstEnd, end);

  @override
  List<TextRange> move(TextRange range) {
    final parts = <TextRange>[];

    /// Moves what [range] has between [from] and [to] to the new place [at].
    void part(int from, int to, int at) {
      final a = max(range.start, from) + at - from;
      final b = min(range.end, to) + at - from;
      if (a >= b) return;
      // Parts that touch are one, so that text typed in between belongs to it.
      final joins = parts.isNotEmpty && parts.last.end == a;
      parts.add(TextRange(start: joins ? parts.removeLast().start : a, end: b));
    }

    // In the new order.
    part(0, start, 0);
    part(secondStart, end, start);
    part(firstEnd, secondStart, inverse.firstEnd);
    part(start, firstEnd, inverse.secondStart);
    part(end, max(end, range.end), end);
    return parts;
  }
}
