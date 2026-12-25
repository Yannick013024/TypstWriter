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
    expect(
      printed,
      contains(
        allOf(
          startsWith('TypstWriter: error: Bad state: broken window\n'),
          contains('error_report_test.dart'), // the place of the mistake
        ),
      ),
    );
  });
}
