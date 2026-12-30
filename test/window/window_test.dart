import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

import 'window_tester.dart';

void main() {
  testWindow('R-014: a toolbar over the whole width, at the top', (
    window,
  ) async {
    final toolbar = find.byType(M3EToolbar);
    final place = window.tester.getRect(toolbar);
    expect(place.topLeft, Offset.zero);
    expect(place.width, 1000);
    expect(
      find.descendant(of: toolbar, matching: find.text('TypstWriter')),
      findsOneWidget,
    );
    final notice = window.tester.getRect(find.textContaining('Nothing is'));
    expect(notice.top, greaterThan(place.bottom));
  });
}
