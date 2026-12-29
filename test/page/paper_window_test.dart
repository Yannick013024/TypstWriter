import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/editor/editor.dart';
import 'package:typst_writer/page/paper_view.dart';
import 'package:typst_writer/page/paper_window.dart';
import 'package:typst_writer/src/rust/api.dart';

import '../editor/mac_keyboard.dart';
import 'fake_paper.dart';

const notice = 'Nothing is saved. Copy your text before you close TypstWriter.';
const busyFromTheStart =
    'Typst has been busy for more than 10 seconds. If this does not stop, copy '
    'your text and restart TypstWriter.';
const busy =
    'Typst has been busy for more than 10 seconds. The page shows an older '
    'version. If this does not stop, copy your text and restart TypstWriter.';

void main() {
  testWindow('the notice that nothing is saved', (window) async {
    expect(find.text(notice), findsOneWidget);
  });

  testWindow('R-006: the page follows the text without a button', (
    window,
  ) async {
    expect(window.typst.texts, ['start']);
    await window.answer(pages: 1);

    await window.type('x');
    expect(window.typst.texts, ['start', 'xstart']);
    await window.answer(pages: 3);
    final view = window.tester.widget<PaperView>(find.byType(PaperView));
    expect(view.paper.pages, hasLength(3));
  });

  testWindow('the editor and the page each have half of the window', (
    window,
  ) async {
    final editor = window.tester.getRect(find.byType(EditorView));
    final page = window.tester.getRect(find.byType(PaperView));
    expect(editor.left, 0);
    expect(editor.width, closeTo(page.width, 1));
    expect(page.left - editor.right, inInclusiveRange(1, 10));
    expect(page.right, 1000);
    expect(editor.top, page.top);
    expect(editor.bottom, 600);
    expect(page.bottom, 600);
  });

  testWindow('the line in between can be dragged', (window) async {
    double width() => window.tester.getSize(find.byType(EditorView)).width;
    final before = width();
    Future<void> drag(double distance) async {
      final editor = window.tester.getRect(find.byType(EditorView));
      await window.tester.dragFrom(
        editor.centerRight + const Offset(3, 0),
        Offset(distance, 0),
      );
      await window.tester.pump();
    }

    await drag(-200);
    expect(width(), closeTo(before - 200, 1));

    // The part stays the same if the window gets another size.
    window.tester.view.physicalSize = const Size(2000, 600);
    await window.tester.pump();
    expect(width(), closeTo(2 * (before - 200), 5));

    // Neither side can disappear.
    await drag(-3000);
    expect(width(), greaterThan(100));
    await drag(3000);
    expect(width(), lessThan(1900));
  });

  group('the keyboard stays with the editor after', () {
    Future<void> click(WindowTester window, Finder place) async {
      await window.tester.tapAt(window.tester.getCenter(place));
      await window.tester.pump(const Duration(seconds: 1));
    }

    <String, Future<void> Function(WindowTester)>{
      'dragging the line': (window) async {
        final editor = window.tester.getRect(find.byType(EditorView));
        final line = editor.centerRight + const Offset(3, 0);
        await window.tester.dragFrom(line, const Offset(-50, 0));
        await window.tester.pump();
        final after = window.tester.getRect(find.byType(EditorView));
        expect(after.width, closeTo(editor.width - 50, 1));
      },
      'a click on the page': (window) => click(window, find.byType(RawImage)),
      'a click next to the page': (window) async {
        final view = window.tester.getTopRight(find.byType(PaperView));
        await window.tester.tapAt(view + const Offset(-2, 2));
      },
      'a click on the notice': (window) => click(window, find.text(notice)),
      'a click on the error': (window) => click(window, find.text('an error')),
      'scrolling in the page': (window) async {
        final page = window.tester.getCenter(find.byType(PaperView));
        await window.tester.dragFrom(page, const Offset(0, -100));
        final wheel = TestPointer(1, PointerDeviceKind.mouse)..hover(page);
        await window.tester.sendEventToBinding(
          wheel.scroll(const Offset(0, 100)),
        );
        await window.tester.pump();
      },
    }.forEach((name, use) {
      testWindow(name, (window) async {
        await window.answer(pages: 3);
        await window.type('a b');
        await window.answer(errors: ['an error']);
        await window.wait(milliseconds: 1000);

        await use(window);
        await window.type('c');
        expect(window.text, 'a bcstart');

        // The accent waits on, and the next letter still belongs to it.
        await window.keyboard.typeOnMac("'");
        await use(window);
        await window.keyboard.typeOnMac('e');
        expect(window.text, 'a bcéstart');
        await window.keyboard.typeOnMac('^"');
        await use(window);
        await window.keyboard.typeOnMac('m');
        expect(window.text, 'a bcé^"mstart');

        await use(window);
        await window.press(LogicalKeyboardKey.keyZ, LogicalKeyboardKey.meta);
        expect(window.text, isNot(contains('m')));

        // What is selected stays selected.
        await window.press(LogicalKeyboardKey.keyA, LogicalKeyboardKey.meta);
        await use(window);
        await window.type('x');
        expect(window.text, 'x');
      });
    });
  });

  testWindow('R-009: an error appears after 1 second, below the page', (
    window,
  ) async {
    await window.answer(pages: 1);
    await window.type('a');
    await window.answer(errors: ['first', 'second', 'third'], hints: ['try b']);
    await window.wait(milliseconds: 600);
    // Another error in the meantime does not start the second again.
    await window.type('a');
    await window.answer(errors: ['newer', 'second', 'third'], hints: ['try b']);
    expect(find.text('newer'), findsNothing);

    await window.wait(milliseconds: 500);
    expect(find.text('newer'), findsOneWidget);
    expect(find.text('Hint: try b'), findsOneWidget);
    expect(find.text('and 2 more'), findsOneWidget);
    final page = window.tester.getRect(find.byType(PaperView));
    final message = window.tester.getRect(find.text('newer'));
    expect(page.height, greaterThan(400));
    expect(message.top, greaterThanOrEqualTo(page.bottom));
    expect(message.left, greaterThan(page.left));

    // From now on every error appears at once.
    await window.type('a');
    await window.answer(errors: ['last']);
    expect(find.text('newer'), findsNothing);
    expect(find.text('last'), findsOneWidget);
    expect(find.textContaining('more'), findsNothing);

    await window.type('a');
    await window.answer(pages: 1);
    expect(find.text('last'), findsNothing);
    expect(window.tester.getRect(find.byType(PaperView)).bottom, 600);

    // The next error has a second of its own.
    await window.type('a');
    await window.answer(errors: ['next']);
    await window.wait(milliseconds: 900);
    expect(find.text('next'), findsNothing);
    await window.wait(milliseconds: 100);
    expect(find.text('next'), findsOneWidget);
  });

  testWindow('R-009: an error that is solved within 1 second stays away', (
    window,
  ) async {
    await window.answer(pages: 1);
    for (var i = 0; i < 5; i++) {
      await window.type('#');
      await window.answer(errors: ['half a word']);
      await window.wait(milliseconds: 900);
      expect(find.text('half a word'), findsNothing);
      await window.type('x');
      await window.answer(pages: 1);
    }
    await window.wait(milliseconds: 2000);
    expect(find.text('half a word'), findsNothing);
  });

  testWindow('B3: a message after 10 seconds', (window) async {
    await window.answer(pages: 1);
    await window.type('a');
    await window.answer(errors: ['an error']);
    await window.wait(milliseconds: 1000);

    await window.type('a');
    await window.wait(milliseconds: 9000);
    expect(find.text('an error'), findsOneWidget);
    await window.wait(milliseconds: 1000);
    expect(find.text(busy), findsOneWidget);
    expect(find.text('an error'), findsNothing);

    // Typing goes on, and the newest text comes next.
    await window.type('bc');
    expect(window.typst.texts.last, 'aastart');
    await window.answer(pages: 1);
    expect(find.text(busy), findsNothing);
    expect(window.typst.texts.last, 'aabcstart');
  });

  testWindow('B3: a message after 10 seconds without any page', (window) async {
    await window.wait(milliseconds: 10000);
    expect(find.text(busyFromTheStart), findsOneWidget);

    // An error at the start gives no page either.
    await window.answer(pages: 0, errors: ['an error']);
    await window.type('a');
    await window.wait(milliseconds: 10000);
    expect(find.text(busyFromTheStart), findsOneWidget);
  });

  testWindow('R-009: typing goes on after an exception', (window) async {
    await window.answer(pages: 1);
    await window.type('a');
    window.typst.compiling.last.answer.completeError(StateError('no thread'));
    await window.wait(milliseconds: 1000);
    expect(
      find.text('Typst stopped unexpectedly on this text.'),
      findsOneWidget,
    );

    await window.type('b');
    expect(window.typst.texts.last, 'abstart');
    await window.answer(pages: 2);
    expect(find.textContaining('unexpectedly'), findsNothing);
  });

  testWindow('R-009: a very long message keeps the page visible', (
    window,
  ) async {
    await window.answer(errors: ['long ' * 2000], hints: ['hint ' * 2000]);
    await window.wait(milliseconds: 1000);
    final page = window.tester.getSize(find.byType(PaperView));
    expect(page.height, greaterThan(250));
    expect(window.tester.takeException(), null);
  });

  testWindow('B3: closing the window while Typst is busy', (window) async {
    await window.type('a');
    await window.close();
    window.typst.compiling.last.answer.complete(compiled([a4]));
    await window.wait(milliseconds: 20000);
    expect(window.typst.texts, ['start']);
  });

  testWindow('D17: closing the window before a ^ is ready', (window) async {
    await window.type('a');
    await window.keyboard.typeOnMac('^');
    await window.keyboard.insertWithoutKey('ˆ');
    await window.close(); // Fails if the next frame still changes the text.
  });

  testWindow('closing the window just after an error', (window) async {
    await window.answer(errors: ['an error']);
    await window.close(); // Fails if the message still wants to appear.
  });
}

/// The window on a simulated Mac, with a stand-in for Rust.
void testWindow(String name, Future<void> Function(WindowTester window) test) {
  testWidgets(name, (tester) async {
    tester.view
      ..physicalSize = const Size(1000, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final window = WindowTester(tester);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        builder: (context, _) =>
            PaperWindow(paper: window.typst, text: 'start'),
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
