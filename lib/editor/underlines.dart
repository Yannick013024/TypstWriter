import 'dart:math';

import 'package:flutter/widgets.dart';

/// Where the [underlines] are after an edit that made [now] out of [old]. This
/// is an estimate: between equal letters it can be slightly off, and a word that
/// moved or was replaced loses its underline. From phase 3 on, Typst gives the
/// places again after every edit.
List<TextRange> moveUnderlines(
  List<TextRange> underlines,
  String old,
  String now, {
  required int cursor,
}) {
  final shortest = min(old.length, now.length);
  var before = 0; // The number of equal letters at the start of both texts.
  while (before < shortest && old[before] == now[before]) {
    before++;
  }
  var behind = 0; // And at the end.
  while (behind < shortest &&
      old[old.length - 1 - behind] == now[now.length - 1 - behind]) {
    behind++;
  }
  // An f typed in front of `fout` could also be the second one of `ffout`. The
  // cursor stands behind the f, so then the letters behind the cursor are old.
  behind = min(behind, max(now.length - cursor, shortest - before));

  // So the text from start to oldEnd became the text from start to newEnd.
  final start = min(before, shortest - behind);
  final oldEnd = old.length - behind, newEnd = now.length - behind;

  // An underline grows if the change is inside it. New text at its edges stays
  // outside.
  final moved = <TextRange>[];
  for (final TextRange(start: from, end: to) in underlines) {
    final newFrom = from < start ? from : max(from, oldEnd) - oldEnd + newEnd;
    final newTo = to > oldEnd ? to - oldEnd + newEnd : min(to, start);
    if (newFrom < newTo) moved.add(TextRange(start: newFrom, end: newTo));
  }
  return moved;
}
