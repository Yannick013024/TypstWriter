import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:typst_writer/editor/editor.dart';
import 'package:typst_writer/page/paper_window.dart';
import 'package:typst_writer/src/rust/api.dart';
import 'package:typst_writer/window/app.dart';

import '../editor/mac_keyboard.dart';
import '../page/fake_paper.dart';

/// The window on a simulated Mac, with a stand-in for Rust. [languages] is what
/// the user chose in the settings of the computer, the first choice first.
void testWindow(
  String name,
  Future<void> Function(WindowTester window) test, {
  List<Locale> languages = const [Locale('en', 'US')],
}) {
  testWidgets(name, (tester) async {
    tester.platformDispatcher.localesTestValue = languages;
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    tester.view
      ..physicalSize = const Size(1000, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final window = WindowTester(tester);
    await tester.pumpWidget(
      WindowApp(
        child: PaperWindow(paper: window.typst, text: 'start'),
      ),
    );
    await tester.pump();
    await test(window);
    await window.close();
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
}

class WindowTester {
  WindowTester(this.tester) : keyboard = MacKeyboard(tester);

  final WidgetTester tester;
  final MacKeyboard keyboard;
  final typst = FakePaper();
  bool _clicked = false;

  /// Types at the start of the text, or where the last letter was typed.
  Future<void> type(String letters) async {
    if (!_clicked) {
      final editor = tester.getTopLeft(find.byType(EditorView));
      await tester.tapAt(editor + const Offset(2, 12));
      await tester.pump();
      _clicked = true;
    }
    await keyboard.type(letters);
  }

  /// The button of the toolbar with this name in its tooltip.
  Finder button(String name) => find.byWidgetPredicate(
    (widget) => widget is M3EIconButton && widget.tooltip == name,
  );

  /// A click, and then the movement of a menu or a dialog that opens or closes.
  Future<void> click(Finder place) => clickAt(tester.getCenter(place));

  Future<void> clickAt(Offset place) async {
    await tester.tapAt(place, kind: PointerDeviceKind.mouse);
    for (var i = 0; i < 20; i++) {
      await wait(milliseconds: 50);
    }
  }

  /// The lines of the open menu with a check mark in front of them.
  void expectCheckedInMenu(List<String> names) {
    final checks = [
      for (final icon in [M3EIcons.check_rounded, M3EIcons.check_box_rounded])
        for (final check in find.byIcon(icon).evaluate())
          tester.getCenter(find.byWidget(check.widget)).dy,
    ];
    final lines = [
      for (final name in names) tester.getCenter(find.text(name)).dy,
    ];
    expect(checks..sort(), lines..sort());
  }

  /// Everything that the user can see or hear at this moment, except the text in
  /// the editor: also tooltips, and what a screen reader says.
  Set<String> get allTexts {
    final found = <String>{
      for (final text in tester.widgetList<Text>(find.byType(Text)))
        text.data ?? '${text.textSpan}',
      for (final tooltip in tester.widgetList<M3ETooltip>(
        find.byType(M3ETooltip),
      ))
        '${tooltip.message}',
    };
    void listen(SemanticsNode node) {
      final said = node.getSemanticsData();
      for (final text in [said.label, said.value, said.hint, said.tooltip]) {
        found.addAll(text.split('\n'));
      }
      node.visitChildren((child) {
        listen(child);
        return true;
      });
    }

    listen(
      tester
          .binding
          .renderViews
          .first
          .owner!
          .semanticsOwner!
          .rootSemanticsNode!,
    );
    return found..remove('');
  }

  String get text =>
      tester.widget<EditorView>(find.byType(EditorView)).controller.text;

  Future<void> press(LogicalKeyboardKey key, LogicalKeyboardKey held) async {
    await tester.sendKeyDownEvent(held, platform: 'macos');
    await tester.sendKeyEvent(key, platform: 'macos');
    await tester.sendKeyUpEvent(held, platform: 'macos');
    await tester.pump();
  }

  /// Typst answers with pages, or with errors.
  Future<void> answer({
    int pages = 1,
    List<String> errors = const [],
    List<String> hints = const [],
  }) async {
    typst.compiling.last.answer.complete(
      Compiled(
        pages: List.filled(pages, a4),
        problems: [
          for (final error in errors) Problem(message: error, hints: hints),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> wait({required int milliseconds}) =>
      tester.pump(Duration(milliseconds: milliseconds));

  /// The cursor of re_editor keeps blinking until the editor is gone.
  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }
}
