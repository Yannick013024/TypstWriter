import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart' show M3EIcons;
import 'package:typst_writer/editor/editor.dart';
import 'package:typst_writer/main.dart' as app;
import 'package:typst_writer/page/paper_view.dart';
import 'package:typst_writer/src/rust/frb_generated.dart';
import 'package:typst_writer/window/settings.dart';

import '../test/editor/mac_keyboard.dart';
import 'native_window.dart';

/// R-002, R-011: the real app, the real bridge and the official compiler. Only
/// the keyboard is simulated.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Windows and Linux set the size of the window in their own runner.
  testWidgets('the window on a Mac is 1280 x 720, or fits a small screen', (
    tester,
  ) async {
    final screen = tester.view.display.size / tester.view.devicePixelRatio;
    final window = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(window.width, min(1280, screen.width));
    // The menu bar and the title bar also need a place.
    expect(window.height, screen.height > 900 ? 720 : lessThan(screen.height));
  }, skip: !Platform.isMacOS);

  testWidgets('the window cannot become smaller than 400 x 300', (
    tester,
  ) async {
    final size = smallestContent(tester.view.devicePixelRatio);
    // Windows rounds to whole pixels.
    expect(size.width, closeTo(400, 1));
    expect(size.height, closeTo(300, 1));
  });

  testWidgets('R-016: the title bar of a Mac follows the choice', (
    tester,
  ) async {
    await _start(tester, [], brightness: null);
    final gear = find.byIcon(M3EIcons.settings);
    await _until(tester, () => gear.evaluate().isNotEmpty);
    final computer = macTitleBar;
    for (final (choice, titleBar) in [
      ('Dark', 'NSAppearanceNameDarkAqua'),
      ('Light', 'NSAppearanceNameAqua'),
      ('Follow system settings', computer),
      ('Dark', 'NSAppearanceNameDarkAqua'),
    ]) {
      final brightness = tester.platformDispatcher.platformBrightness;
      for (final place in [gear, find.text(choice)]) {
        await tester.tap(place);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      expect(macTitleBar, titleBar, reason: choice);
      // This is what "Follow system settings" follows.
      expect(tester.platformDispatcher.platformBrightness, brightness);
    }
    await _close(tester);
  }, skip: !Platform.isMacOS);

  testWidgets('a line of the menu bar reaches macOS', (tester) async {
    Future<void> zoom() async {
      final before = tester.view.physicalSize;
      await const MethodChannel('typstwriter/mac')
          .invokeMethod<void>('performZoom:');
      await _until(tester, () => tester.view.physicalSize != before);
      await tester.pump(const Duration(seconds: 1)); // The window still grows.
    }

    final normal = tester.view.physicalSize;
    await zoom();
    await zoom();
    expect(tester.view.physicalSize, normal);
  }, skip: !Platform.isMacOS);

  testWidgets('R-128: the app starts in the accent colour of the computer', (
    tester,
  ) async {
    const accent = 0xFF34C759;
    final messages = tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel('io.material.plugins/dynamic_color');
    messages.setMockMethodCallHandler(
      channel,
      // As slow as the real answer on a Mac.
      (_) => Future.delayed(const Duration(milliseconds: 20), () => accent),
    );
    addTearDown(() => messages.setMockMethodCallHandler(channel, null));

    await _start(tester, []);
    await tester.pump(); // The first image.
    final scope = tester.widget<SettingsScope>(find.byType(SettingsScope));
    expect(scope.notifier!.mainColour, const Color(accent));
    await _close(tester);
  });

  testWidgets('without a path, the app shows the sample paper', (tester) async {
    await _start(tester, []);
    final page = await _pageUntil(tester, (page) => page.count(_isDark) > 5000);

    // The blue sea of the drawing next to the text.
    expect(page.count((r, g, b) => r < 90 && b > 140), greaterThan(10000));
    expect(find.textContaining('Nothing is saved'), findsOneWidget);
    expect(_pages(tester), 1);
    await _close(tester);
  });

  testWidgets('a main file that is no text gives only a message', (
    tester,
  ) async {
    await _open(tester, [0xFF, 0xFE, 0x00]);
    final message = find.text('main.typ is not readable text (UTF-8)');
    await _until(tester, () => message.evaluate().isNotEmpty);
    expect(find.byType(EditorView), findsNothing);
    await _close(tester);
  });

  testWidgets('R-006, R-009: typing, an open bracket, and closing it', (
    tester,
  ) async {
    final keyboard = await _openEmptyPaper(tester);
    await keyboard.type('Hello from Typst.');
    final typed = await _pageUntil(tester, (page) => page.count(_isDark) > 200);
    expect(typed.count(_isRed), 0);

    await keyboard.type(' #text(red)[abc');
    await _until(
      tester,
      () => find.text('unclosed delimiter').evaluate().isNotEmpty,
    );
    // The last correct version stays: with at least the first sentence.
    final during = await _page(tester);
    expect(during, isNotNull, reason: 'the page is gone');
    expect(during!.count(_isDark), greaterThanOrEqualTo(typed.count(_isDark)));
    expect(during.count(_isRed), 0);

    await keyboard.type(']');
    await _pageUntil(tester, (page) => page.count(_isRed) > 40);
    expect(find.text('unclosed delimiter'), findsNothing);

    await keyboard.type(' #pagebreak() two');
    await _until(tester, () => _pages(tester) == 2);
    await _close(tester);
  });

  testWidgets('R-019, R-020: the real colours are those of the light page', (
    tester,
  ) async {
    // Every page has a colour in its text, a cell, a formula and a gradient.
    const pages = 5;
    const text =
        '#for i in range($pages) [\n'
        '  = Page #i #text(red)[red] #highlight[yellow]\n'
        '  #table(fill: aqua)[cell] \$1/2\$\n'
        '  #rect(fill: gradient.linear(black, blue))\n'
        '  #pagebreak(weak: true)\n'
        ']\n'
        'End ';

    keepKeyboard();
    tester.testTextInput.register();
    await _open(tester, text.codeUnits);
    await _pageUntil(tester, (_) => true);
    expect(_pages(tester), pages + 1);
    final light = <_Page>[];
    for (var i = 0; i <= pages; i++) {
      await _goTo(tester, i);
      light.add(await _pageUntil(tester, (_) => true));
    }

    final computer = tester.platformDispatcher;
    computer.platformBrightnessTestValue = Brightness.dark;
    await _goTo(tester, 0);
    final white = light[0].count(_isWhite);
    await _pageUntil(tester, (page) => page.count(_isDark) > white / 2);

    Future<void> expectLight() async {
      for (var i = 0; i < pages; i++) {
        await _goTo(tester, i);
        await _pageUntil(tester, (page) => page.isSameAs(light[i]));
      }
      await _goTo(tester, pages);
    }

    await tester.tap(find.byIcon(M3EIcons.color_lens));
    await expectLight();
    await _pageUntil(tester, (page) => page.isSameAs(light[pages]));

    // The letter comes at the end of the text, so on the last page.
    await tester.tap(find.byType(EditorView));
    await _until(tester, () => tester.testTextInput.hasAnyClients);
    await MacKeyboard(tester).type('y');
    final typed = await _pageUntil(
      tester,
      (page) => !page.isSameAs(light[pages]),
    );
    await expectLight();
    await _pageUntil(tester, (page) => page.isSameAs(typed));

    // Every page is drawn again when it comes back into sight.
    computer.platformBrightnessTestValue = Brightness.light;
    await expectLight();
    await _pageUntil(tester, (page) => page.isSameAs(typed));
    await _close(tester);
  });

  // An accent key on a Mac with the U.S. International layout. Every text before
  // the last $ is an error, so a page with letters is the page of the formula.
  // The app replaces the look-alike ˆ only on macOS (D17). What a real Windows
  // or Linux keyboard sends still has to be tried: R-097, phase 13.
  testWidgets('R-004, D17: Shift+6 in a formula', (tester) async {
    final keyboard = await _openEmptyPaper(tester);
    await keyboard.type(r'$x');
    await keyboard.press(null, [mark('ˆ')]);
    await keyboard.press(null, [insert('ˆ2')]);
    await keyboard.type(r'$');
    await _pageUntil(tester, (page) => page.count(_isDark) > 0);
    await _close(tester);
  }, skip: !Platform.isMacOS);

  testWidgets('R-004, D17: a quote right after Shift+6 in a formula', (
    tester,
  ) async {
    final keyboard = await _openEmptyPaper(tester);
    await keyboard.typeOnMac(r'$x^"max" $');
    await _pageUntil(tester, (page) => page.count(_isDark) > 0);
    await _close(tester);
  }, skip: !Platform.isMacOS); // See the test above.
}

/// The app with an empty page, and the cursor in the editor.
Future<MacKeyboard> _openEmptyPaper(WidgetTester tester) async {
  keepKeyboard();
  // Before the editor is there, because it asks for the keyboard at once.
  tester.testTextInput.register();
  await _open(tester, '\n'.codeUnits);
  await _pageUntil(tester, (page) => page.count(_isDark) == 0);

  await tester.tap(find.byType(EditorView));
  await _until(tester, () => tester.testTextInput.hasAnyClients);
  return MacKeyboard(tester);
}

/// Starts the app as from the terminal, with the path of this main file.
Future<void> _open(WidgetTester tester, List<int> mainFile) async {
  final folder = Directory.systemTemp.createTempSync('typstwriter_app_');
  addTearDown(() => folder.deleteSync(recursive: true));
  final file = File('${folder.path}/main.typ')..writeAsBytesSync(mainFile);
  await _start(tester, [file.path]);
}

/// Every test starts the whole app, with Rust, and stops it. Most tests look for
/// dark letters, so they need a light page, also on a dark computer. Without a
/// [brightness], the app follows the real computer.
Future<void> _start(
  WidgetTester tester,
  List<String> args, {
  Brightness? brightness = Brightness.light,
}) async {
  _fixSize(tester);
  if (brightness != null) {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  }
  // The tests look for English texts, also on a Dutch computer.
  tester.platformDispatcher.localesTestValue = const [Locale('en')];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  addTearDown(RustLib.dispose);
  await app.main(args);
}

/// The tests count pixels, so the app draws at the same size on every computer,
/// whatever its window and screen are. The limits are about half of what the
/// official compiler gives at this size.
void _fixSize(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(2560, 1440)
    ..devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

int _pages(WidgetTester tester) =>
    tester.widget<PaperView>(find.byType(PaperView)).paper.pages.length;

/// Scrolls until the top of this page is at the top of the view. All pages have
/// the same size, and the first one is 0.
Future<void> _goTo(WidgetTester tester, int page) async {
  final scroll = tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byType(PaperView),
          matching: find.byType(Scrollable),
        ),
      )
      .position;
  final height = scroll.maxScrollExtent + scroll.viewportDimension;
  scroll.jumpTo(min(height * page / _pages(tester), scroll.maxScrollExtent));
  await tester.pump();
}

/// The first page on the screen, as pixels. Null if it is not drawn yet.
Future<_Page?> _page(WidgetTester tester) async {
  final images = find.descendant(
    of: find.byType(PaperView),
    matching: find.byType(RawImage),
  );
  if (images.evaluate().isEmpty) return null;
  final image = tester.widget<RawImage>(images.first).image?.clone();
  final pixels = await image?.toByteData(format: ui.ImageByteFormat.rawRgba);
  image?.dispose();
  return pixels == null ? null : _Page(pixels);
}

class _Page {
  _Page(this._pixels);

  final ByteData _pixels;

  bool isSameAs(_Page other) => listEquals(
    _pixels.buffer.asUint8List(),
    other._pixels.buffer.asUint8List(),
  );

  /// How many pixels have a colour for which [test] is true.
  int count(bool Function(int red, int green, int blue) test) {
    var count = 0;
    for (var i = 0; i < _pixels.lengthInBytes; i += 4) {
      final red = _pixels.getUint8(i);
      if (test(red, _pixels.getUint8(i + 1), _pixels.getUint8(i + 2))) count++;
    }
    return count;
  }
}

bool _isWhite(int red, int green, int blue) => red + green + blue == 3 * 255;
bool _isDark(int red, int green, int blue) => red + green + blue < 200;
bool _isRed(int red, int green, int blue) => red > 200 && green < 120;

/// Waits for a page on the screen for which [ready] is true.
Future<_Page> _pageUntil(
  WidgetTester tester,
  bool Function(_Page page) ready,
) async {
  _Page? page;
  await _until(tester, () async {
    page = await _page(tester);
    return page != null && ready(page!);
  });
  return page!;
}

/// Waits at most 30 seconds. GitHub's computers can be slow.
Future<void> _until(
  WidgetTester tester,
  FutureOr<bool> Function() ready,
) async {
  final end = DateTime.now().add(const Duration(seconds: 30));
  while (!await ready()) {
    if (DateTime.now().isAfter(end)) {
      final texts = tester.widgetList<Text>(find.byType(Text));
      final editors = tester.widgetList<EditorView>(find.byType(EditorView));
      final page = await _page(tester);
      throw TestFailure(
        'Not within 30 seconds. On the screen: '
        '${[for (final text in texts) text.data]}, '
        'editor ${[for (final editor in editors) editor.controller.text]}, '
        'page with ${page?.count(_isDark)} dark pixels',
      );
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// The cursor of the editor keeps blinking until the editor is gone.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}
