import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/editor/underlines.dart';

/// R-005, D4: compares random texts of only a few different letters, so equal
/// letters often stand next to each other.
void main() {
  final random = Random(1);
  int upTo(int most) => random.nextInt(most + 1);
  String letters(int most) =>
      [for (var i = upTo(most); i > 0; i--) 'ab\n'[random.nextInt(3)]].join();
  TextRange rangeIn(String text) {
    final start = random.nextInt(text.length);
    return TextRange(
      start: start,
      end: start + 1 + upTo(text.length - start - 1),
    );
  }

  test('typing and deleting are exact, also between equal letters', () {
    for (var i = 0; i < 5000; i++) {
      final old = 'a${letters(8)}', word = rangeIn(old);
      final at = upTo(old.length), typed = letters(3);
      final before = old.substring(0, at), behind = old.substring(at);
      final reason = '"$old", $word, typed "$typed" at $at';

      final now = '$before$typed$behind', more = typed.length;
      final moved = TextRange(
        start: word.start + (word.start >= at ? more : 0),
        end: word.end + (word.end > at ? more : 0),
      );
      expect(moveUnderlines([word], old, now, cursor: at + more), [
        moved,
      ], reason: reason);
      // Backspace and Delete take the letters away again.
      expect(moveUnderlines([moved], now, old, cursor: at), [
        word,
      ], reason: 'deleted again: $reason');
    }
  });

  test('an underline is never outside the text', () {
    for (var i = 0; i < 5000; i++) {
      final old = 'a${letters(8)}', now = letters(8);
      final word = rangeIn(old), cursor = upTo(now.length);
      for (final TextRange(:start, :end) in moveUnderlines(
        [word],
        old,
        now,
        cursor: cursor,
      )) {
        final reason = '"$old" to "$now", $word, cursor $cursor: $start-$end';
        expect(0 <= start && start < end, true, reason: reason);
        expect(end, lessThanOrEqualTo(now.length), reason: reason);
      }
    }
  });

  test('a deleted word takes its underline along', () {
    const word = TextRange(start: 4, end: 8);
    expect(moveUnderlines([word], 'een fout x', 'een  x', cursor: 4), isEmpty);
  });
}
