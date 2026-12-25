import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/main.dart';

void main() {
  testWidgets('a window that cannot be built is reported as an error (R-002)', (
    tester,
  ) async {
    final normalPrint = debugPrint;
    final normalWidgetErrors = FlutterError.onError;
    final normalOtherErrors = PlatformDispatcher.instance.onError;
    final printed = <String?>[];
    debugPrint = (line, {wrapWidth}) => printed.add(line);
    reportErrors();

    await tester.pumpWidget(
      Builder(builder: (_) => throw StateError('broken window')),
    );

    debugPrint = normalPrint;
    FlutterError.onError = normalWidgetErrors;
    PlatformDispatcher.instance.onError = normalOtherErrors;
    // Only the kind of error: its text can quote the user's document.
    expect(printed, contains('TypstWriter: error: StateError'));
  });
}
