import 'package:flutter/foundation.dart';

import '../src/rust/api.dart';

/// Keeps the pages of one paper up to date with the text in the editor.
/// Widgets listen to it, like to an event target in JavaScript.
class LivePaper extends ChangeNotifier {
  LivePaper(this._paper);

  final Paper _paper;

  /// The sizes of the pages of the last correct version.
  List<PageSize> get pages => _pages;
  List<PageSize> _pages = const [];

  Future<void> update(String text) async {
    final result = await _paper.compile(text: text);
    _pages = result.pages;
    notifyListeners();
  }
}
