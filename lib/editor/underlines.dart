import 'package:flutter/widgets.dart';

import 'text_change.dart';

/// For each underline the parts of the text that it covers. That is usually one
/// part. It is two if the user moved one of its lines away, and none if its text
/// is gone.
typedef Places = Map<Object, List<TextRange>>;

/// The underlined parts of the text. They move along with every edit.
class Underlines {
  /// Every edit makes a new map, so undo can keep an old one.
  Places places = {};

  void add(TextRange range) => places = {
    ...places,
    Object(): [range],
  };

  /// Moves the underlines along with [changes]. Undo and redo also give the
  /// [known] places of that text, because a deleted word can come back. An
  /// underline that is not in there was added later, and moves along.
  void follow(List<TextChange> changes, {Places known = const {}}) {
    places = {
      for (final MapEntry(key: underline, value: parts) in places.entries)
        underline: known[underline] ?? _move(parts, changes),
    };
  }

  List<TextRange> _move(List<TextRange> parts, List<TextChange> changes) {
    for (final change in changes) {
      parts = [for (final part in parts) ...change.move(part)];
    }
    return parts;
  }
}
