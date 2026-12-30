import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/editor/editor.dart';
import 'package:typst_writer/main.dart' as app;
import 'package:typst_writer/src/rust/frb_generated.dart';
import 'package:typst_writer/window/app.dart';
import 'package:typst_writer/window/settings.dart';

/// The program starts as when a user opens it: nothing of Flutter is ready yet.
/// `testWidgets` would hide a mistake here, because it makes Flutter ready. See
/// flutter_test_config.dart in this folder.
void main() {
  test('the program starts, and shows the sample paper', () async {
    // As if Rust starts slowly, right after the app asked for the accent colour.
    scheduleMicrotask(() => sleep(const Duration(milliseconds: 300)));
    await app.main([]);
    await WidgetsBinding.instance.endOfFrame;
    if (Platform.isMacOS) {
      final scope = find.byType(SettingsScope).evaluate().single.widget;
      final first = (scope as SettingsScope).notifier!.mainColour;
      final accent = await readAccent();
      expect(accent, isNotNull);
      expect(first, accent, reason: 'R-128: the first image');
    }

    final end = DateTime.now().add(const Duration(seconds: 30));
    while (!_showsPage()) {
      expect(DateTime.now().isBefore(end), true, reason: 'no page after 30 s');
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    expect(find.byType(EditorView), findsOneWidget);

    runApp(const SizedBox());
    await WidgetsBinding.instance.endOfFrame;
    RustLib.dispose();
  });
}

bool _showsPage() => find
    .byType(RawImage)
    .evaluate()
    .any((element) => (element.widget as RawImage).image != null);
