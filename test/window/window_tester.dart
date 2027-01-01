import 'dart:io';
import 'dart:ui' as ui;
import 'dart:ui' show Tristate;

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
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

/// The window on a simulated [platform], with a stand-in for Rust. [languages] is what
/// the user chose in the settings of the computer, the first choice first, and
/// [dark] and [accent] the colours of the computer. With [roboto], the texts have
/// their real width and look. Otherwise every letter is a square. [text] is the
/// text in the editor.
void testWindow(
  String name,
  Future<void> Function(WindowTester window) test, {
  List<Locale> languages = const [Locale('en', 'US')],
  bool dark = false,
  Color? accent,
  bool roboto = false,
  String text = 'start',
  TargetPlatform platform = TargetPlatform.macOS,
}) {
  testWidgets(name, (tester) async {
    tester.platformDispatcher.localesTestValue = languages;
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    setComputer(tester, dark: dark, accent: accent);
    tester.view
      ..physicalSize = const Size(1000, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (roboto) await tester.runAsync(_loadRoboto);
    final window = WindowTester(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.menu,
      (call) async => window._menus = call.arguments['0'] as List<dynamic>,
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('typstwriter/mac'),
      (call) async {
        call.method == 'titleBar'
            ? window.macTitleBars.add(call.arguments as String?)
            : window.macCommands.add(call.method);
        return null;
      },
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          window.clipboard = call.arguments['text'] as String;
        }
        final asksText = call.method == 'Clipboard.getData';
        return asksText ? {'text': window.clipboard} : null;
      },
    );
    await tester.pumpWidget(
      WindowApp(
        font: roboto ? 'Roboto' : null,
        child: PaperWindow(paper: window.typst, text: text),
      ),
    );
    await tester.pump();
    await test(window);
    await window.close();
  }, variant: TargetPlatformVariant.only(platform));
}

/// Tests cannot use the font of the computer. Flutter itself comes with Roboto,
/// so this needs no font in the project.
Future<void> _loadRoboto() async {
  final fonts =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<void> load(String name, List<String> files) {
    final loader = FontLoader(name);
    for (final file in files) {
      final bytes = File('$fonts/$file').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    return loader.load();
  }

  const roboto = ['Roboto-Regular.ttf', 'Roboto-Medium.ttf'];
  await load('Roboto', roboto);
  await load('Menlo', roboto); // The editor.
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

/// Changes the colours of the simulated computer. Without an [accent], the
/// computer does not know one.
void setComputer(WidgetTester tester, {required bool dark, Color? accent}) {
  final computer = tester.platformDispatcher;
  computer.platformBrightnessTestValue = dark
      ? Brightness.dark
      : Brightness.light;
  addTearDown(computer.clearPlatformBrightnessTestValue);
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    DynamicColorPlugin.channel,
    (call) async => accent?.toARGB32(),
  );
}

/// What is on the screen now, to measure its colours.
Future<Pixels> takePicture(WidgetTester tester) async {
  final (image, bytes) = (await tester.runAsync(() async {
    final image = await captureImage(find.byType(WindowApp).evaluate().single);
    return (image, await image.toByteData());
  }))!;
  final width = image.width;
  image.dispose();
  return Pixels(width, bytes!);
}

class Pixels {
  const Pixels(this._width, this._bytes);

  final int _width;
  final ByteData _bytes;

  Color at(Offset place) {
    final pixel = place.dy.floor() * _width + place.dx.floor();
    final rgba = _bytes.getUint32(pixel * 4);
    return Color((rgba & 0xFF) << 24 | rgba >> 8);
  }

  /// Every pixel of [area], row by row.
  List<Color> within(Rect area) => [
    for (var y = area.top; y < area.bottom; y++)
      for (var x = area.left; x < area.right; x++) at(Offset(x, y)),
  ];

  /// The contrast between a text and its background: the two colours that fill
  /// most of [area]. Every letter must be a square, so not with Roboto.
  double contrast(Rect area) {
    final counts = <Color, int>{};
    for (var y = area.top; y < area.bottom; y++) {
      for (var x = area.left; x < area.right; x++) {
        counts.update(
          at(Offset(x, y)),
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }
    final colours = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    final light = [for (final c in colours.take(2)) c.computeLuminance()]
      ..sort();
    return (light.last + 0.05) / (light.first + 0.05);
  }
}

class WindowTester {
  WindowTester(this.tester) : keyboard = MacKeyboard(tester);

  final WidgetTester tester;
  final MacKeyboard keyboard;
  final typst = FakePaper();
  bool _clicked = false;

  /// What the app asked macOS to show in the menu bar.
  List<dynamic> _menus = [];

  /// What the app asked macOS to do.
  final macCommands = <String>[];

  /// The looks that the app asked macOS for, null for that of the computer.
  final macTitleBars = <String?>[];

  String clipboard = '';

  /// The user chooses a line in the menu bar of the Mac.
  Future<void> chooseInMenuBar(String name) async {
    final line = [
      for (final menu in _menus) ...menu['children'] as List<dynamic>,
    ].singleWhere((line) => line['label'] == name);
    expect(line['enabled'], true, reason: '$name is grey');
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.menu.name,
      SystemChannels.menu.codec.encodeMethodCall(
        MethodCall('Menu.selectedCallback', line['id']),
      ),
      (_) {},
    );
    await tester.pump();
  }

  /// Every menu in the menu bar of the Mac with its lines, as in macOS.
  Map<String, List<String>> get menuBar => {
    for (final menu in _menus)
      menu['label'] as String: [
        for (final line in menu['children'] as List<dynamic>)
          line['isDivider'] == true ? '-' : '${line['label']}${_keysOf(line)}',
      ],
  };

  static String _keysOf(dynamic line) {
    final key = line['shortcutTrigger'] as int?;
    if (key == null) return '';
    final held = line['shortcutModifiers'] as int;
    return [
      ' ',
      if (held & 4 != 0) '⌥',
      if (held & 2 != 0) '⇧',
      if (held & 1 != 0) '⌘',
      String.fromCharCode(key).toUpperCase(),
    ].join();
  }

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

  /// A screen reader presses a button or a line of a menu. That comes at once,
  /// also while the app has not drawn the last change yet.
  void pressByScreenReader(Finder place) {
    final node = tester.getSemantics(place);
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), true);
    node.owner!.performAction(node.id, SemanticsAction.tap);
  }

  /// Whether the empty part of the toolbar, the editor and the edge around the
  /// page are dark.
  Future<void> expectDark(bool dark) async {
    await wait(milliseconds: 1000);
    final picture = await takePicture(tester);
    for (final (part, place) in const [
      ('toolbar', Offset(500, 30)),
      ('editor', Offset(300, 500)),
      ('line between editor and page', Offset(500, 300)),
      ('edge around the page', Offset(505, 590)),
    ]) {
      final light = picture.at(place).computeLuminance();
      expect(light, dark ? lessThan(0.1) : greaterThan(0.7), reason: part);
    }
  }

  /// The colour of a button, next to its icon or text.
  Future<Color> colourOf(Finder button) async {
    final picture = await takePicture(tester);
    return picture.at(tester.getRect(button).centerLeft + const Offset(8, 0));
  }

  /// The user works in the app, goes to another program and comes back.
  Future<void> leaveAndComeBack() async {
    for (final state in const [
      AppLifecycleState.resumed,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await wait(milliseconds: 1000);
  }

  /// Measures every text on the screen that the mouse can reach.
  Future<void> expectReadable() async {
    final picture = await takePicture(tester);
    final texts = find.byType(RichText).hitTestable();
    for (final text in tester.renderObjectList<RenderParagraph>(texts)) {
      expect(
        picture.contrast(
          (text.localToGlobal(Offset.zero) & text.size).inflate(2),
        ),
        greaterThanOrEqualTo(4.5),
        reason: text.text.toPlainText(),
      );
    }
  }

  /// Measures the first line in the editor.
  Future<void> expectReadableEditor() async {
    final picture = await takePicture(tester);
    final editor = tester.getTopLeft(find.byType(EditorView));
    expect(
      picture.contrast(editor + const Offset(5, 5) & const Size(80, 20)),
      greaterThanOrEqualTo(4.5),
      reason: 'the editor',
    );
  }

  /// The lines of the open menu with a check mark in front of them.
  void expectCheckedInMenu(List<String> names) {
    final checks = [
      for (final icon in [M3EIcons.check_rounded, M3EIcons.check_box_rounded])
        for (var i = 0; i < find.byIcon(icon).evaluate().length; i++)
          tester.getCenter(find.byIcon(icon).at(i)).dy,
    ];
    final lines = [
      for (final name in names) tester.getCenter(find.text(name)).dy,
    ];
    expect(checks..sort(), lines..sort());

    // A screen reader says it as well.
    expect([
      for (final line in find.byType(Text).hitTestable().evaluate())
        if (tester
                .getSemantics(find.byWidget(line.widget))
                .getSemanticsData()
                .flagsCollection
                .isSelected ==
            Tristate.isTrue)
          (line.widget as Text).data,
    ], unorderedEquals(names));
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

  Future<void> press(LogicalKeyboardKey key, [LogicalKeyboardKey? held]) async {
    final platform = defaultTargetPlatform.name.toLowerCase();
    if (held != null) await tester.sendKeyDownEvent(held, platform: platform);
    await tester.sendKeyEvent(key, platform: platform);
    if (held != null) await tester.sendKeyUpEvent(held, platform: platform);
    await tester.pump();
  }

  /// Typst answers with pages, or with errors.
  Future<void> answer({
    int pages = 1,
    List<String> errors = const [],
    List<String> hints = const [],
  }) => _answer(pages, [
    for (final error in errors) typstSays(error, hints: hints),
  ]);

  /// Typst cannot make pages, for this reason.
  Future<void> answerProblem(Problem problem) => _answer(1, [problem]);

  Future<void> _answer(int pages, List<Problem> problems) async {
    typst.compiling.last.answer.complete(
      Compiled(pages: List.filled(pages, a4), problems: problems),
    );
    await tester.pump();
    await tester.pump();
  }

  /// Typst draws every page that the window asked for: one pixel of this colour.
  /// Then waits until all of them are there.
  Future<void> answerDrawings([Color colour = const Color(0xFFFFFFFF)]) async {
    Set<ui.Image> images() => {
      for (final page in tester.widgetList<RawImage>(
        find.byType(RawImage, skipOffstage: false),
      ))
        ?page.image,
    };
    final before = images();
    final pixel = Uint8List(4)
      ..buffer.asByteData().setUint32(0, colour.toARGB32() << 8 | 0xFF);
    var answers = 0;
    for (final call in typst.drawing) {
      if (call.answer.isCompleted) continue;
      call.answer.complete(PageImage(width: 1, height: 1, rgba: pixel));
      answers++;
    }
    // Making an image takes real time, outside the clock of the test.
    bool ready() => images().difference(before).length == answers;
    for (var i = 0; i < 500 && !ready(); i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 1)),
      );
      await tester.pump();
    }
    expect(ready(), true, reason: 'an image of every page');
  }

  /// Looks at the first letter of every line on the screen. Every letter must be
  /// a square, so not with Roboto.
  Future<void> expectNewColourInEveryLine() async {
    final picture = await takePicture(tester);
    final editor = find.byType(EditorView);
    final area = tester.getRect(editor);
    final rows = [
      for (var y = area.top; y < area.bottom; y++)
        picture.at(Offset(area.left + 10, y)),
    ];
    final found = {
      for (var i = 1; i < rows.length; i++)
        // Not the edge of a letter, which is one mixed row.
        if (rows[i] == rows[i - 1]) rows[i],
    };
    expect(found, {
      picture.at(area.centerRight - const Offset(20, 0)), // The background.
      tester.widget<EditorView>(editor).colours.text,
    });
  }

  ScrollPosition get scroll => tester
      .stateList<ScrollableState>(
        find.descendant(
          of: find.byType(EditorView),
          matching: find.byType(Scrollable),
        ),
      )
      .first
      .position;

  Future<void> wait({required int milliseconds}) =>
      tester.pump(Duration(milliseconds: milliseconds));

  /// As on a real screen, with 60 frames per second.
  Future<void> waitFrames(int count) async {
    for (var i = 0; i < count; i++) {
      await wait(milliseconds: 16);
    }
  }

  /// The cursor of re_editor keeps blinking until the editor is gone.
  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }
}
