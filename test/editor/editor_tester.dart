import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/editor/editor.dart';

import 'mac_keyboard.dart';

/// The editor on a simulated Mac, on every system that runs the tests. re_editor
/// remembers the system it runs on, so one test file cannot mix a Mac and others.
/// Without [on] it is the real system.
void testEditor(
  String name,
  String text,
  Future<void> Function(EditorTester editor) test, {
  Set<TargetPlatform>? on = const {TargetPlatform.macOS},
}) {
  testWidgets(name, (tester) async {
    final editor = EditorTester(tester, EditorController(text: text));
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        debugShowCheckedModeBanner: false,
        builder: (context, _) => EditorView(controller: editor.controller),
      ),
    );
    await tester.pump();
    await test(editor);

    // The cursor of re_editor keeps blinking until the editor is gone.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    editor.controller.dispose();
  }, variant: TargetPlatformVariant(on ?? {defaultTargetPlatform}));
}

class EditorTester {
  EditorTester(this.tester, this.controller) : keyboard = MacKeyboard(tester);

  final WidgetTester tester;
  final EditorController controller;
  final MacKeyboard keyboard;

  String get text => controller.text;

  /// Command on a Mac, and Ctrl elsewhere.
  LogicalKeyboardKey get mainKey =>
      defaultTargetPlatform == TargetPlatform.macOS
      ? LogicalKeyboardKey.meta
      : LogicalKeyboardKey.control;

  /// The part of re_editor that draws. Its class is private, but the lines that
  /// it draws are not.
  dynamic get _field => tester.allRenderObjects.firstWhere(
    (object) => object.runtimeType.toString() == '_CodeFieldRender',
  );

  double get fontSize => _field.textStyle.fontSize as double;
  String? get font => _field.textStyle.fontFamily as String?;

  /// How wide each line on the screen is.
  List<double> get lineWidths => [
    for (final dynamic line in _field.displayParagraphs)
      line.paragraph.width as double,
  ];
  double get textLeft => _field.paddingLeft as double;

  /// The places from left to right that contain the red of an underline.
  Future<List<double>> redColumns() async {
    final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    final area = Offset.zero & tester.view.physicalSize;
    final (width, pixels) = (await tester.runAsync(() async {
      final image = await layer.toImage(area);
      return (image.width, (await image.toByteData())!);
    }))!;
    final columns = <int>{};
    for (var i = 0; i < pixels.lengthInBytes; i += 4) {
      // The letters of the test font cover most of the line, so it is dark red.
      final red = pixels.getUint8(i) - 10;
      if (red > pixels.getUint8(i + 1) && red > pixels.getUint8(i + 2)) {
        columns.add(i ~/ 4 % width);
      }
    }
    final scale = tester.view.devicePixelRatio;
    return [for (final column in columns) column / scale]..sort();
  }

  void underlineWord(String word) {
    final start = text.indexOf(word);
    controller.underline(TextRange(start: start, end: start + word.length));
  }

  /// Pastes [text] from a clipboard that only exists in the test.
  Future<void> paste(String text) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async =>
          call.method == 'Clipboard.getData' ? {'text': text} : null,
    );
    await shortcut(LogicalKeyboardKey.keyV, LogicalKeyboardKey.meta);
    await tester.pump();
  }

  /// The text on the screen, with the underlined parts between < and >.
  String get drawn {
    final lines = <String>[];
    for (final dynamic line in _field.displayParagraphs) {
      final drawn = StringBuffer();
      final span = line.paragraph.span as TextSpan;
      span.visitChildren((piece) {
        final underlined =
            piece.style?.decoration == TextDecoration.underline &&
            piece != span;
        final text = (piece as TextSpan).text ?? '';
        drawn.write(underlined ? '<$text>' : text);
        return true;
      });
      lines.add('$drawn');
    }
    return lines.join('\n');
  }

  /// The colour of the text of each line on the screen.
  List<Color?> get lineColours => [
    for (final dynamic line in _field.displayParagraphs)
      (line.paragraph.span as TextSpan).style!.color,
  ];

  /// The different colours of the underlines on the screen.
  List<Color> get underlineColours {
    final colours = <Color>{};
    for (final dynamic line in _field.displayParagraphs) {
      (line.paragraph.span as TextSpan).visitChildren((piece) {
        final colour = piece.style?.decorationColor;
        if (colour != null) colours.add(colour);
        return true;
      });
    }
    return colours.toList();
  }

  ScrollPosition get scroll =>
      tester.state<ScrollableState>(find.byType(Scrollable)).position;

  /// The place on the screen in front of a letter.
  Offset at(int line, int column) =>
      tester.getTopLeft(find.byType(EditorView)) +
      Offset(
        textLeft + (column + 0.1) * fontSize,
        (_field.paddingTop as double) + (line + 0.5) * _field.lineHeight,
      );

  /// Clicks with the mouse, later than a double click.
  Future<void> click(int line, int column) async {
    await tester.tapAt(at(line, column), kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// re_editor measures a double click with the real clock, not with the time of
  /// the test. So this tries again if a busy computer was too slow.
  Future<void> doubleClick(int line, int column) async {
    final watch = Stopwatch();
    do {
      await tester.runAsync(() => Future.delayed(kDoubleTapTimeout * 1.5));
      watch
        ..reset()
        ..start();
      await tester.tapAt(at(line, column), kind: PointerDeviceKind.mouse);
      await tester.tapAt(at(line, column), kind: PointerDeviceKind.mouse);
    } while (watch.elapsed > kDoubleTapTimeout * 0.8);
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Puts the cursor behind [before], with the keyboard: to the start of the
  /// text, then to the right. Every letter needs one key press.
  Future<void> place(String before) async {
    await shortcut(LogicalKeyboardKey.arrowUp, mainKey);
    for (final _ in before.characters) {
      await keyboard.press(LogicalKeyboardKey.arrowRight);
    }
  }

  /// Selects [text], which stands behind the cursor.
  Future<void> select(String text) async {
    for (final _ in text.characters) {
      await shortcut(LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.shift);
    }
  }

  /// Longer than the pause that starts a new undo step. No real waiting.
  Future<void> pause() => tester.pump(const Duration(milliseconds: 1100));

  Future<void> undo() => shortcut(LogicalKeyboardKey.keyZ, mainKey);

  Future<void> redo() async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shift, platform: 'macos');
    await shortcut(LogicalKeyboardKey.keyZ, LogicalKeyboardKey.meta);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shift, platform: 'macos');
  }

  Future<void> shortcut(
    LogicalKeyboardKey key,
    LogicalKeyboardKey holding, [
    List<MacCall> calls = const [],
  ]) async {
    await tester.sendKeyDownEvent(holding, platform: 'macos');
    await keyboard.press(key, calls);
    await tester.sendKeyUpEvent(holding, platform: 'macos');
  }
}

typedef EditorKeys = Future<void> Function(EditorTester e);
