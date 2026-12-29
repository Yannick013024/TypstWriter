import 'dart:math';

import 'package:flutter/widgets.dart';

import 'text_change.dart';

/// For each underline the parts of the text that it covers. That is usually one
/// part. It is two if the user moved one of its lines away, and none if its text
/// is gone.
typedef Places = Map<Object, List<TextRange>>;

/// Where the underlines are after [changes]. Undo and redo also give the [known]
/// places of that text, because a deleted word can come back. An underline that
/// is not in there moves along with the changes.
Places movePlaces(
  Places places,
  List<TextChange> changes, {
  Places known = const {},
}) => {
  for (final MapEntry(key: underline, value: parts) in places.entries)
    underline: known[underline] ?? _move(parts, changes),
};

List<TextRange> _move(List<TextRange> parts, List<TextChange> changes) {
  for (final change in changes) {
    parts = _join([for (final part in parts) ...change.move(part)]);
  }
  return parts;
}

/// Parts of one underline that touch become one part, so that a letter typed in
/// between is underlined too.
List<TextRange> _join(List<TextRange> parts) {
  parts.sort((a, b) => a.start.compareTo(b.start));
  final joined = <TextRange>[];
  for (final part in parts) {
    if (joined.isNotEmpty && joined.last.end >= part.start) {
      final last = joined.removeLast();
      joined.add(TextRange(start: last.start, end: max(last.end, part.end)));
    } else {
      joined.add(part);
    }
  }
  return joined;
}
