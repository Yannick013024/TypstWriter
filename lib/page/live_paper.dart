import 'package:flutter/foundation.dart';

import '../src/rust/api.dart';

/// Keeps the pages of one paper up to date with the text in the editor.
/// Widgets listen to it, like to an event target in JavaScript.
class LivePaper extends ChangeNotifier {
  LivePaper(Paper paper);

  List<PageSize> get pages => const [];

  void update(String text) {}
}
