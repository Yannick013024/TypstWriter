import 'dart:async';

import 'package:flutter/foundation.dart';

import '../src/rust/api.dart';

/// Keeps the pages of one paper up to date with the text in the editor.
/// Widgets listen to it, like to an event target in JavaScript.
class LivePaper extends ChangeNotifier {
  LivePaper(this._paper, this._readText);

  final Paper _paper;

  /// Gives the text in the editor. A function, because the text of a long paper
  /// is large: it is only read when Typst is ready for it.
  final String Function() _readText;

  /// The sizes of the pages of the last correct version.
  List<PageSize> get pages => _pages;
  List<PageSize> _pages = const [];

  /// The number of correct versions until now. An error does not count.
  int get version => _version;
  int _version = 0;

  /// Why the newest text has no pages. Empty if it is correct.
  List<Problem> get problems => _problems;
  List<Problem> _problems = const [];

  /// Typst is busy for 10 seconds or more, and may never finish.
  bool get takesLong => _takesLong;
  bool _takesLong = false;

  /// The text changed since Typst got it.
  bool _outdated = false;
  bool _compiling = false;
  Timer? _timer;
  bool _closed = false;

  /// Shows the pages of the newest text. Call this after every change. Typst
  /// gets one text at a time, so an old result can never replace a newer one.
  Future<void> update() async {
    _outdated = true;
    if (_compiling) return;
    _compiling = true;
    while (_outdated) {
      _outdated = false;
      _timer = Timer(const Duration(seconds: 10), () {
        _takesLong = true;
        notifyListeners();
      });
      try {
        final result = await _paper.compile(text: _readText());
        _pages = result.pages;
        _problems = result.problems;
        if (_problems.isEmpty) _version++;
      } catch (_) {
        // For example if the computer has no room for another thread.
        _problems = const [
          Problem(
            kind: ProblemKind.other,
            message: 'Typst stopped unexpectedly on this text.',
            values: [],
            hints: [],
          ),
        ];
      }
      if (_closed) return;
      _timer?.cancel();
      _takesLong = false;
      notifyListeners();
    }
    _compiling = false;
  }

  /// Draws a page of the last correct version, also while Typst is busy.
  Future<PageImage?> draw(int page, double pixelsPerPoint, bool dark) =>
      _paper.draw(page: page, pixelsPerPoint: pixelsPerPoint, dark: dark);

  @override
  void dispose() {
    _closed = true;
    _timer?.cancel();
    super.dispose();
  }
}
