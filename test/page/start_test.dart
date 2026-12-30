import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/editor/editor.dart';
import 'package:typst_writer/main.dart';

import '../window/window_tester.dart';

void main() {
  // A right folder needs Rust, so that is in integration_test/app_test.dart.
  testWidgets('a wrong folder shows only the message', (tester) async {
    await tester.pumpWidget(await openPaper('does/not/exist'));

    expect(
      find.text('This folder or file does not exist.\ndoes/not/exist'),
      findsOneWidget,
    );
    expect(find.byType(Text), findsOneWidget);
    expect(find.byType(EditorView), findsNothing);
  });

  testWidgets('R-015: the message is in the language of the computer', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('nl')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(await openPaper('does/not/exist'));

    expect(
      find.text('Deze map of dit bestand bestaat niet.\ndoes/not/exist'),
      findsOneWidget,
    );
  });

  testWidgets('R-017: the message is readable on a dark computer', (
    tester,
  ) async {
    setComputer(tester, dark: true);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await openPaper('does/not/exist'));
    final message = tester.getRect(find.byType(Text));
    final picture = await takePicture(tester);
    expect(picture.at(Offset.zero).computeLuminance(), lessThan(0.1));
    expect(picture.contrast(message), greaterThanOrEqualTo(4.5));
  });
}
