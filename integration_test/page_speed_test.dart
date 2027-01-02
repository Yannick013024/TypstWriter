import 'dart:developer';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typst_writer/editor/editor.dart';
import 'package:typst_writer/page/paper_view.dart';
import 'package:typst_writer/page/paper_window.dart';
import 'package:typst_writer/src/rust/api.dart';
import 'package:typst_writer/src/rust/frb_generated.dart';
import 'package:typst_writer/window/app.dart';

import '../test/editor/editor_tester.dart';
import '../test/editor/mac_keyboard.dart';
import '../test/make_papers.dart';

/// Measured: from the moment a letter arrives in the app, as a key press and a
/// text message, until the computer finished drawing the frame with the first
/// page that has this letter.
/// Not measured: the keyboard, macOS before the app, and the screen itself.
///
/// Every image carries the number of letters that its text had, see [_MarkedPaper].
/// The test reads that number back from the image on the screen. So an old page
/// cannot count as a new one.
///
/// A run only counts with an unlocked screen and a visible window. Otherwise
/// macOS slows the app down after about 30 seconds ("App Nap").
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized()
          // Draw a frame whenever the app asks for one, as in normal use.
          .framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  setUpAll(RustLib.init);

  testWidgets('R-007: the page follows a single edit within 300 ms', (
    tester,
  ) async {
    final paper = await _LongPaper.open(tester);
    for (var place = 0; place < 20; place++) {
      await paper.goTo(place / 19);
      for (var i = 0; i < 5; i++) {
        await paper.type();
        await paper.waitFor(paper.letters);
        await _pause(100, 400);
      }
      await paper.checkPage();
    }
    final delays = await paper.delays();
    expect(delays, hasLength(100));
    paper.report('R-007', delays, limit: 300);
    await paper.close();
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('R-008: the page follows a minute of typing within 500 ms', (
    tester,
  ) async {
    final paper = await _LongPaper.open(tester);
    for (var place = 0; place < 6; place++) {
      await paper.goTo(place / 5);
      final typing = Stopwatch()..start();
      while (typing.elapsed < const Duration(seconds: 10)) {
        await paper.type();
        await _pause(80, 120); // 10 letters per second is very fast.
      }
      await paper.waitFor(paper.letters);
      await paper.checkPage();
    }
    expect(paper.typed.length, greaterThan(400));
    paper.report('R-008', await paper.delays(), limit: 500);
    await paper.close();
  }, timeout: const Timeout(Duration(minutes: 10)));
}

Future<void> _pause(int least, int most) => Future.delayed(
  Duration(milliseconds: least + _random.nextInt(most - least)),
);
final _random = Random(1);

/// The window with the 200-page paper, and everything that is measured.
class _LongPaper {
  _LongPaper._(this._tester, this._paper);

  final WidgetTester _tester;
  final _MarkedPaper _paper;
  late final _editor = EditorTester(
    _tester,
    _tester.widget<EditorView>(find.byType(EditorView)).controller,
  );

  /// For every typed letter that counts: its number, when it arrived in
  /// microseconds, and the page it is in.
  final typed = <({int letter, int arrived, int page})>[];

  /// The page with the cursor. The first page is 0.
  int _page = 0;

  /// Every image that was on the screen: the first frame with it, and what its
  /// mark says.
  final _shown = <({int frame, int page, int letters})>[];

  /// The images in [_shown]. An `Expando` is like a `WeakMap` in JavaScript.
  final _seen = Expando<bool>();
  final _timings = <int, ui.FrameTiming>{};
  bool _open = true;

  /// How many letters were typed, also those that do not count.
  int get letters => _editor.text.length - _paper.lengthAtStart;

  static Future<_LongPaper> open(WidgetTester tester) async {
    final folder = makeLongPaper();
    addTearDown(() => folder.deleteSync(recursive: true));
    final real = await Paper.open(folder: folder.path, mainFile: 'main.typ');
    final text = await real.text();
    keepKeyboard();
    // Before the editor is there, because it asks for the keyboard at once.
    tester.testTextInput.register();
    final paper = _LongPaper._(tester, _MarkedPaper(real, text.length));
    await tester.pumpWidget(
      // The same window as in the app, see `openPaper` in lib/main.dart.
      WindowApp(
        child: PaperWindow(paper: paper._paper, text: text),
      ),
    );
    tester.binding
      ..addPersistentFrameCallback((_) => paper._look())
      ..addTimingsCallback(paper._remember);
    await paper.waitFor(0);
    return paper;
  }

  void _remember(List<ui.FrameTiming> frames) =>
      _timings.addAll({for (final frame in frames) frame.frameNumber: frame});

  /// Runs at the end of every frame, and notes the images that are new.
  void _look() {
    if (!_open) return;
    final frame = ui.PlatformDispatcher.instance.frameData.frameNumber;
    // Not `tester.widgetList`: it refuses to work while the test waits.
    for (final element in find.byType(RawImage).evaluate()) {
      final image = (element.widget as RawImage).image;
      if (image == null || _seen[image] == true) continue;
      _seen[image] = true;
      _MarkedPaper.read(image).then((mark) {
        _shown.add((frame: frame, page: mark.page, letters: mark.letters));
      });
    }
  }

  /// Goes to a part of the paper: 0 is the start and 1 the end. Puts the cursor
  /// at the start of a paragraph, and shows the page with that paragraph.
  Future<void> goTo(double part) async {
    final view = _tester.getRect(find.byType(EditorView));
    final scroll = _scrollOf(EditorView);
    scroll.jumpTo(scroll.maxScrollExtent * part);
    await _tester.pump();
    await _tester.tapAt(view.center);
    await _pause(400, 500); // Longer than a double click.
    do {
      await _editor.keyboard.press(
        part < 0.5 ? LogicalKeyboardKey.arrowDown : LogicalKeyboardKey.arrowUp,
      );
    } while (!RegExp('^[A-Z]').hasMatch(_editor.keyboard.line));
    await _editor.keyboard.press(LogicalKeyboardKey.home);

    _page = await _pageThatChanges(near: (part * _paper.pages).round());
    final pages = _scrollOf(PaperView);
    pages.jumpTo(
      (pages.maxScrollExtent + pages.viewportDimension) * _page / _paper.pages,
    );
    await waitFor(letters);
  }

  ScrollPosition _scrollOf(Type view) => _tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byType(view),
          matching: find.byType(Scrollable),
        ),
      )
      .position;

  /// The letters were really in the page that was measured.
  Future<void> checkPage() async =>
      expect(await _pageThatChanges(near: _page), _page);

  /// Types a letter that does not count, and looks which page it changes.
  Future<int> _pageThatChanges({required int near}) async {
    final first = max(0, near - 12), end = min(_paper.pages, near + 12);
    final before = [for (var i = first; i < end; i++) await _paper.small(i)];
    await _press('x');
    while (_paper.lettersReady < letters) {
      await _pause(10, 20);
    }
    for (var i = first; i < end; i++) {
      if (!listEquals(await _paper.small(i), before[i - first])) return i;
    }
    throw TestFailure('No page between $first and $end shows the letter');
  }

  /// Types a letter, or a space after every 6 letters.
  Future<void> type() async {
    final letter = String.fromCharCode(97 + _random.nextInt(26));
    final arrived = await _press(letters % 7 == 6 ? ' ' : letter);
    typed.add((letter: letters, arrived: arrived, page: _page));
  }

  Future<int> _press(String letter) async {
    final before = letters;
    final arrived = Timeline.now;
    await _editor.keyboard.pressDown(LogicalKeyboardKey.keyE, [insert(letter)]);
    expect(letters, before + 1);
    await _tester.sendKeyUpEvent(LogicalKeyboardKey.keyE);
    return arrived;
  }

  /// The first frame with an image of this page that has this letter.
  int? _frameWith(int letter, int page) {
    final frames = [
      for (final image in _shown)
        if (image.page == page && image.letters >= letter) image.frame,
    ];
    return frames.isEmpty ? null : frames.reduce(min);
  }

  /// Waits until the last typed letter is on the screen.
  Future<void> waitFor(int letter) async {
    final end = DateTime.now().add(const Duration(seconds: 60));
    while (_frameWith(letter, _page) == null) {
      if (DateTime.now().isAfter(end)) {
        throw TestFailure(
          'Letter $letter is not in page ${_page + 1} after 60 seconds. '
          'Typst said: ${_paper.problems}',
        );
      }
      await _pause(10, 20);
    }
  }

  /// The milliseconds between each letter and the end of drawing the frame that
  /// shows it. If one frame shows several new letters, only the oldest counts.
  Future<List<double>> delays() async {
    final delays = <double>[];
    int? last;
    for (final (:letter, :arrived, :page) in typed) {
      final frame = _frameWith(letter, page)!;
      if (frame == last) continue;
      last = frame;
      // Flutter reports the times of frames in groups, up to a second later.
      while (!_timings.containsKey(frame)) {
        await _pause(100, 200);
      }
      final shown = _timings[frame]!.timestampInMicroseconds(
        ui.FramePhase.rasterFinish,
      );
      delays.add((shown - arrived) / 1000);
    }
    return delays;
  }

  /// Prints the numbers. Only the M3 Mac counts, GitHub's computers just report
  /// theirs.
  void report(String name, List<double> delays, {required int limit}) {
    String part(List<double> all, double part) =>
        ([...all]..sort())[(all.length * part).ceil() - 1].toStringAsFixed(0);
    const build = kReleaseMode
        ? 'release'
        : (kProfileMode ? 'profile' : 'debug');
    debugPrint(
      '$name: 95% within ${part(delays, 0.95)} ms, '
      'median ${part(delays, 0.5)} ms, slowest ${part(delays, 1)} ms '
      '(${delays.length} updates for ${typed.length} letters, '
      '${_paper.pages} pages, $build build, ${Platform.operatingSystem}). '
      'Typst: compiling ${part(_paper.compiling, 0.5)} ms, 95% within '
      '${part(_paper.compiling, 0.95)}, drawing a page '
      '${part(_paper.drawing, 0.5)} ms, 95% within '
      '${part(_paper.drawing, 0.95)}',
    );
    expect(delays, everyElement(greaterThan(0)));
    if (Platform.isMacOS) {
      final late = delays.where((delay) => delay > limit).length;
      expect(late, lessThanOrEqualTo(delays.length * 0.05));
    }
  }

  Future<void> close() async {
    _open = false;
    _tester.binding.removeTimingsCallback(_remember);
    await _tester.pumpWidget(const SizedBox());
  }
}

/// The real paper. It writes in the first two pixels of every image which page
/// it is, and how many letters were typed in the text of that image. It counts
/// them in the text that Typst really got.
class _MarkedPaper implements Paper {
  _MarkedPaper(this._real, this.lengthAtStart);

  final Paper _real;
  final int lengthAtStart;

  /// The typed letters in the last correct version.
  int lettersReady = -1;
  int pages = 0;
  List<String> problems = [];

  /// How many milliseconds each call took.
  final compiling = <double>[], drawing = <double>[];

  @override
  Future<Compiled> compile({required String text}) async {
    final watch = Stopwatch()..start();
    final result = await _real.compile(text: text);
    compiling.add(watch.elapsedMicroseconds / 1000);
    problems = [for (final problem in result.problems) problem.message];
    if (problems.isEmpty) lettersReady = text.length - lengthAtStart;
    pages = result.pages.length;
    return result;
  }

  @override
  Future<PageImage?> draw({
    required int page,
    required double pixelsPerPoint,
    required bool dark,
  }) async {
    // Before drawing. A newer version could be ready during it.
    final letters = lettersReady;
    final watch = Stopwatch()..start();
    final image = await _real.draw(
      page: page,
      pixelsPerPoint: pixelsPerPoint,
      dark: dark,
    );
    drawing.add(watch.elapsedMicroseconds / 1000);
    if (image == null) return null;
    void write(int pixel, int number) => image.rgba.setAll(4 * pixel, [
      number >> 16 & 255,
      number >> 8 & 255,
      number & 255,
      255, // Not transparent.
    ]);
    write(0, letters);
    write(1, page);
    return image;
  }

  /// Reads the two pixels back from an image on the screen.
  static Future<({int page, int letters})> read(ui.Image image) async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImage(image, Offset.zero, ui.Paint());
    final corner = await recorder.endRecording().toImage(2, 1);
    final bytes = (await corner.toByteData())!;
    corner.dispose();
    int number(int pixel) => bytes.getUint32(4 * pixel) >> 8;
    return (letters: number(0), page: number(1));
  }

  /// A small image of a page, only to compare it.
  Future<Uint8List> small(int page) async =>
      (await _real.draw(page: page, pixelsPerPoint: 0.5, dark: false))!.rgba;

  @override
  Future<String> text() => _real.text();

  @override
  void dispose() => _real.dispose();

  @override
  bool get isDisposed => _real.isDisposed;
}
