import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/editor/editor.dart';
import 'package:typst_writer/main.dart';
import 'package:typst_writer/src/rust/api.dart';
import 'package:typst_writer/src/rust/frb_generated.dart';

import '../window/window_tester.dart';

void main() {
  // A right path needs Rust, so that is in integration_test/app_test.dart.
  testWidgets('a wrong path shows only the message', (tester) async {
    await tester.pumpWidget(await openPaper('does/not/exist'));

    expect(
      find.text('This file does not exist.\ndoes/not/exist'),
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
      find.text('Dit bestand bestaat niet.\ndoes/not/exist'),
      findsOneWidget,
    );
  });

  testWidgets('R-015: a file that is no text gives a message in Dutch', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('nl')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final folder = Directory.systemTemp.createTempSync('typstwriter_start_');
    addTearDown(() => folder.deleteSync(recursive: true));
    File('${folder.path}/main.typ').createSync();
    RustLib.initMock(api: _OpensNothing());
    addTearDown(RustLib.dispose);

    await tester.pumpWidget(await openPaper('${folder.path}/main.typ'));

    expect(
      find.text('main.typ is geen leesbare tekst (UTF-8)'),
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

/// Stands in for the Rust part. `noSuchMethod` gets every other call, as with a
/// Proxy in JavaScript.
class _OpensNothing implements RustLibApi {
  @override
  Future<Paper> crateApiPaperOpen({
    required String folder,
    required String mainFile,
  }) async => throw Problem(
    kind: ProblemKind.notText,
    message: '',
    values: [mainFile],
    hints: const [],
  );

  @override
  Object? noSuchMethod(Invocation call) => throw UnimplementedError('$call');
}
