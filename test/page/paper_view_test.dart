import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/page/live_paper.dart';
import 'package:typst_writer/page/paper_view.dart';

import 'package:typst_writer/src/rust/api.dart';
import 'package:typst_writer/window/english.dart';

import 'fake_paper.dart';

void main() {
  testView('R-006: only the visible pages are drawn', (view) async {
    await view.compile(200);

    expect(view.typst.drawn, contains(0));
    expect(view.typst.drawn.length, lessThan(5));
  });

  testView('R-006: a drawn page appears', (view) async {
    await view.compile(1);
    expect(view.shown, isEmpty);

    await view.answer(0, width: 7);

    expect(view.shown, [7]);
  });

  testView(
    'R-006: after an edit the old page stays until the new one is ready',
    (view) async {
      await view.compile(1);
      await view.answer(0, width: 1);

      await view.compile(1);
      expect(view.typst.drawn, [0, 0]);
      expect(view.shown, [1]);

      await view.answer(1, width: 2);
      expect(view.shown, [2]);
    },
  );

  testView('B1: an old drawing never replaces a newer one', (view) async {
    await view.compile(1);
    await view.compile(1);
    await view.compile(1);
    expect(view.typst.drawn, [0], reason: 'one drawing at a time');

    await view.answer(0, width: 1);
    expect(view.shown, [1], reason: 'the page follows during typing');
    expect(view.typst.drawn, [0, 0], reason: 'then only the newest');

    await view.answer(1, width: 3);
    expect(view.shown, [3]);
    expect(view.typst.drawn, [0, 0]);
  });

  testView('R-009, B2: during an error, page 150 is still drawn', (view) async {
    await view.compile(200);
    final before = view.typst.drawn.length;
    await view.compile(200, error: 'unclosed delimiter');
    for (var i = 0; i < before; i++) {
      await view.answer(i, width: 1);
    }
    expect(view.typst.drawn, hasLength(before), reason: 'nothing changed');

    await view.scrollTo(149);

    expect(view.typst.drawn, contains(149));
    await view.answer(view.typst.drawn.indexOf(149), width: 150);
    expect(view.shown, contains(150));
  });

  testView('B6: from page 3 of 3 to a paper of one page', (view) async {
    await view.compile(3);
    await view.scrollTo(2);
    expect(view.typst.drawn, contains(2));

    await view.compile(1);
    await view.answer(view.typst.drawn.lastIndexOf(0), width: 1);

    expect(view.shown, [1]);
  });

  testView('B6: Typst already has fewer pages than the view', (view) async {
    await view.compile(2);
    await view.scrollTo(1);
    expect(view.typst.drawn, [0, 1]);
    await view.answer(0, width: 1);

    // No image: the newest version does not have this page any more.
    view.typst.drawing[1].answer.complete(null);
    await view.tester.pump();
    await view.compile(1);
    await view.answer(view.typst.drawn.lastIndexOf(0), width: 2);

    expect(view.shown, [2]);
  });

  testView('R-006: images of pages out of sight are cleaned up', (view) async {
    await view.compile(200);
    await view.answer(0, width: 1);
    await view.compile(200);
    await view.answer(view.typst.drawn.length - 1, width: 2);
    expect(view.shown, [2]);
    final atStart = view.images;

    await view.scrollTo(100);
    await view.tester.pump();
    expect(view.images, 0);
    await view.answer(view.typst.drawn.indexOf(100), width: 3);
    expect(view.shown, [3]);
    expect(view.images, atStart);
  });

  testView('R-006: a drawing that is ready after its page is gone', (
    view,
  ) async {
    await view.compile(200);
    await view.scrollTo(100);
    await view.answer(0, width: 1);

    expect(view.images, 0);
    expect(view.typst.drawn.where((page) => page == 0), hasLength(1));
  });

  testView('C7: a page that is too large gives a message in its place', (
    view,
  ) async {
    await view.compile(1);
    await view.answer(0, width: 1);
    await view.compile(1);
    final problem = typstSays('Page 1 is too large');
    view.typst.drawing[1].answer.completeError(problem);
    await view.tester.pump();
    await view.tester.pump();
    expect(find.text('Page 1 is too large'), findsOneWidget);
    expect(view.shown, isEmpty);

    await view.compile(1);
    await view.answer(2, width: 2);
    expect(find.text('Page 1 is too large'), findsNothing);
    expect(view.shown, [2]);
  });

  testView('R-009: an exception while drawing gives a message too', (
    view,
  ) async {
    await view.compile(1);
    view.typst.drawing[0].answer.completeError(StateError('no memory'));
    await view.tester.pump();
    await view.tester.pump();
    expect(find.text('This page cannot be shown.'), findsOneWidget);

    await view.compile(1);
    await view.answer(1, width: 2);
    expect(view.shown, [2]);
  });

  // For example `#set page(height: auto)` in a long paper.
  for (final (name, error, text) in [
    ('too large', typstSays('Too large'), 'Too large'),
    ('not drawn', 'no memory', 'This page cannot be shown.'),
  ]) {
    testView('C7: the message of a page that is $name is always in sight', (
      view,
    ) async {
      PageSize long(double height) => PageSize(width: 595.28, height: height);
      void isInSight(String when) {
        final message = view.tester.getRect(find.text(text));
        final screen = view.tester.getRect(find.byType(PaperView));
        final page = view.tester.getRect(find.byType(ColoredBox).last);
        expect(message.top, greaterThanOrEqualTo(screen.top), reason: when);
        expect(message.bottom, lessThan(screen.bottom), reason: when);
        expect(message.top, greaterThanOrEqualTo(page.top), reason: when);
        expect(message.bottom, lessThanOrEqualTo(page.bottom), reason: when);
      }

      // The page grows past the limit while the user looks at its end.
      await view.compileSizes([a4, long(5000)]);
      view.scroll.jumpTo(view.scroll.maxScrollExtent);
      await view.tester.pump();
      await view.answer(view.typst.drawing.length - 1, width: 1);
      Future<void> fail() async {
        view.typst.drawing.last.answer.completeError(error);
        await view.tester.pump();
        await view.tester.pump();
      }

      await view.compileSizes([a4, long(6000)]);
      await fail();
      isInSight('after growing');

      for (final part in [0.9, 0.5, 0.2, 1.0]) {
        view.scroll.jumpTo(view.scroll.maxScrollExtent * part);
        await view.tester.pump();
        isInSight('at $part of the paper');
      }

      for (final size in const [Size(400, 600), Size(800, 300)]) {
        await view.resize(size);
        isInSight('at $size');
        await view.tester.pump(const Duration(milliseconds: 200));
        await fail();
        isInSight('at $size, drawn again');
      }

      // Shorter, but still too large. The view moves back to its end.
      await view.compileSizes([a4, long(4000)]);
      await view.tester.pump(const Duration(seconds: 1));
      isInSight('in a shorter page');

      // The page in front of it becomes shorter, so this one moves up.
      view.scroll.jumpTo(view.scroll.maxScrollExtent / 2);
      await view.tester.pump();
      await view.compileSizes([long(100), long(4000)]);
      isInSight('after a shorter page');
    });
  }

  testView('C7: the message stays on its own page', (view) async {
    await view.compileSizes([const PageSize(width: 595.28, height: 3000), a4]);
    view.typst.drawing[0].answer.completeError('no memory');
    await view.tester.pump();
    await view.tester.pump();
    final message = find.text('This page cannot be shown.');
    final page = find.ancestor(of: message, matching: find.byType(ColoredBox));
    double top() =>
        view.tester.getTopLeft(message).dy - view.tester.getTopLeft(page).dy;
    expect(top(), 0);
    // Only the last 5 of the page are in sight, so the message ends there.
    final height = view.tester.getSize(page).height;
    view.scroll.jumpTo(view.tester.getTopLeft(page).dy + height - 5);
    await view.tester.pump();
    expect(top(), height - view.tester.getSize(message).height);
  });

  // At 800 wide, an A4 page with its margins fills the view.
  testView('C5: every page fits, and small pages stay small', (view) async {
    const a4Landscape = PageSize(width: 841.89, height: 595.28);
    const a5 = PageSize(width: 420, height: 595);
    const banner = PageSize(width: 20000, height: 100);
    await view.resize(const Size(800, 3000));
    await view.compileSizes([banner, a4Landscape, a5, a4]);

    final a4Width = view.pageRect(3).width;
    expect(a4Width, inExclusiveRange(740, 780));
    expect(view.pageRect(0).width, closeTo(a4Width, 0.5));
    expect(view.pageRect(1).width, closeTo(a4Width, 0.5));
    expect(view.pageRect(2).width, closeTo(a4Width * 420 / 595.28, 0.5));
    for (final (i, page) in view.paper.pages.indexed) {
      final rect = view.pageRect(i);
      expect(rect.center.dx, closeTo(400, 0.5));
      expect(rect.height, closeTo(rect.width * page.height / page.width, 0.5));
      if (i > 0) expect(rect.top, greaterThan(view.pageRect(i - 1).bottom + 5));
      // The image has as many pixels as the screen uses for it.
      final call = view.typst.drawing[i];
      expect(call.page, i);
      final screen = rect.width * view.tester.view.devicePixelRatio;
      expect(call.pixelsPerPoint * page.width, closeTo(screen, 1));
    }
  });

  testView('R-006: another width keeps the place in the paper', (view) async {
    await view.compile(200);
    await view.scrollTo(150);
    await view.tester.pump();

    await view.resize(const Size(400, 600));
    expect(view.place, closeTo(150, 0.1));

    // Windows gives a minimised window no size.
    final drawings = view.typst.drawn.length;
    await view.resize(Size.zero);
    expect(view.typst.drawn, hasLength(drawings), reason: 'no size');

    await view.resize(const Size(800, 600));
    expect(view.place, closeTo(150, 0.1));
  });

  testView('R-006: nothing is drawn before the window has a size', (
    view,
  ) async {
    await view.compile(200);
    expect(view.typst.drawn, isEmpty);

    await view.resize(const Size(800, 600));
    expect(view.typst.drawn, contains(0));
  }, size: Size.zero);

  testView('R-010: the screen shows exactly the pixels of the page', (
    view,
  ) async {
    const page = PageSize(width: 100.3, height: 50.3);
    for (final offset in [0.0, 0.1, 10.5]) {
      await view.compileSizes(List.filled(50, page));
      view.scroll.jumpTo(offset);
      final request = view.typst.drawn.lastIndexOf(0);
      final scale = view.typst.drawing[request].pixelsPerPoint;
      final width = (scale * page.width).round();
      final height = (scale * page.height).round();
      // Black and white pixels in turn: the hardest to show sharply.
      int colour(int x, int y) => (x + y).isEven ? 0 : 255;
      final pixels = Uint8List(width * height * 4);
      for (var i = 0; i < width * height; i++) {
        pixels.fillRange(4 * i, 4 * i + 3, colour(i % width, i ~/ width));
        pixels[4 * i + 3] = 255;
      }
      await view.answerWith(
        request,
        PageImage(width: width, height: height, rgba: pixels),
      );

      final shown = await view.pixelsOf(view.pageRect(0));
      final first = shown[0][0];
      for (final (y, row) in shown.indexed) {
        for (final (x, pixel) in row.indexed) {
          final expected = (x + y).isEven ? first : 255 - first;
          if (pixel != expected) fail('Pixel $x, $y at offset $offset: $pixel');
        }
      }
    }
  });

  // Seen with the real Typst. Rust calculates with 32 bits and Dart with 64, so
  // they can round to another number of pixels. Then one row is drawn twice.
  testView('R-010: a page is as large as its image, also when rounding', (
    view,
  ) async {
    view.tester.view.devicePixelRatio = 1;
    await view.resize(const Size(1884.5, 1400));
    const landscape = PageSize(width: 841.8897637, height: 595.2755906);
    await view.compileSizes([landscape, landscape]);
    final image = PageImage(
      width: 1788,
      height: 1264,
      rgba: Uint8List(1788 * 1264 * 4),
    );
    final second = view.pageRect(1);
    await view.answerWith(0, image);
    expect(view.pageRect(0).size, const Size(1788, 1264));
    expect(view.pageRect(1), second, reason: 'the pages do not move');
  });

  testView('R-010: a page is drawn again on a sharper screen', (view) async {
    view.tester.view.devicePixelRatio = 1;
    await view.resize(const Size(800, 600));
    await view.compile(1);
    await view.answer(0, width: 1);

    view.tester.view.devicePixelRatio = 2;
    await view.resize(const Size(800, 600));
    expect(view.typst.drawn, [0, 0]);
    final [before, after] = view.typst.drawing;
    expect(after.pixelsPerPoint, 2 * before.pixelsPerPoint);
  });

  testView('R-006: a page goes out of sight while its image is made', (
    view,
  ) async {
    await view.compile(200);
    final image = PageImage(width: 1, height: 1, rgba: Uint8List(4));
    view.typst.drawing[0].answer.complete(image);
    await view.tester.pump();
    await view.scrollTo(100);
    await view.realTime(20);
    expect(view.images, 0);
  });

  testView('R-009: a page is out of sight when its drawing fails', (
    view,
  ) async {
    await view.compile(200);
    await view.scrollTo(100);
    view.typst.drawing[0].answer.completeError(StateError('no memory'));
    await view.tester.pump();
    await view.tester.pump();
    expect(view.typst.drawn.where((page) => page == 0), hasLength(1));
  });

  testView('B6: no image for a page keeps the old one', (view) async {
    await view.compile(1);
    await view.answer(0, width: 1);
    await view.compile(1);
    view.typst.drawing[1].answer.complete(null);
    await view.tester.pump();
    await view.tester.pump();
    expect(view.shown, [1]);
  });

  // Everything mixed. In the end the newest version must be on the screen.
  for (var seed = 0; seed < 20; seed++) {
    testView('R-006, R-009: a random series of events $seed', (view) async {
      final random = Random(seed);
      final typst = view.typst;
      var version = 0;
      final versions = <int>[]; // The version that each request must show.
      void ask() {
        while (versions.length < typst.drawing.length) {
          versions.add(version);
        }
      }

      void answer(int request) => typst.drawing[request].answer.complete(
        PageImage(
          width: versions[request],
          height: 1 + typst.drawing[request].page,
          rgba: Uint8List(
            versions[request] * (1 + typst.drawing[request].page) * 4,
          ),
        ),
      );
      List<int> open() => [
        for (final (i, call) in typst.drawing.indexed)
          if (!call.answer.isCompleted) i,
      ];

      await view.compile(5);
      version++;
      for (var i = 0; i < 60; i++) {
        ask();
        final waiting = open();
        switch (random.nextInt(7)) {
          case 0:
            version++;
            await view.compile(1 + random.nextInt(8));
          case 1:
            await view.compile(view.paper.pages.length, error: 'error');
          case 2:
            await view.scrollTo(random.nextInt(view.paper.pages.length));
          case 3:
            final width = [0.0, 300.0, 800.0][random.nextInt(3)];
            await view.resize(Size(width, 600));
          case 4 || 5 when waiting.isNotEmpty:
            answer(waiting[random.nextInt(waiting.length)]);
          case 6 when waiting.isNotEmpty:
            typst.drawing[waiting.first].answer.completeError('error');
        }
        await view.realTime();
        expect(view.tester.takeException(), null, reason: 'event $i');
      }
      // An edit and answers to everything end the series.
      version++;
      await view.resize(const Size(800, 600));
      await view.compile(3);
      while (open().isNotEmpty) {
        ask();
        open().reversed.forEach(answer); // The oldest arrives last.
        await view.realTime(10);
      }

      expect(view.shown, isNotEmpty);
      expect(view.shown, everyElement(version));
      expect(find.text('This page cannot be shown.'), findsNothing);
    });
  }

  // Typst remembers every photo at every size until the next edits. 60 sizes of
  // one photo took 370 MB.
  testView('R-006: dragging the edge of the window draws a page once', (
    view,
  ) async {
    await view.compile(1);
    await view.answer(0, width: 1);

    for (var width = 799.0; width > 700; width--) {
      await view.resize(Size(width, 600));
      await view.tester.pump(const Duration(milliseconds: 16));
    }
    expect(view.typst.drawn, hasLength(1));
    expect(view.shown, [1], reason: 'the old image, made smaller');

    await view.tester.pump(const Duration(milliseconds: 200));
    expect(view.typst.drawn, hasLength(2));
    final scale = view.typst.drawing[1].pixelsPerPoint;
    final screen = view.pageRect(0).width * view.tester.view.devicePixelRatio;
    expect(scale * a4.width, closeTo(screen, 1));
  });
}

/// Tests the pages in a window, which can get another size later.
void testView(
  String name,
  Future<void> Function(ViewTester view) test, {
  Size size = const Size(800, 600),
}) {
  testWidgets(name, (tester) async {
    final view = ViewTester(tester);
    await view.resize(size);
    ui.Image.onCreate = (_) => view.images++;
    ui.Image.onDispose = (_) => view.images--;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: PaperView(
          paper: view.paper,
          dark: false,
          texts: const EnglishTexts(),
        ),
      ),
    );
    await test(view);
    await tester.pumpWidget(const SizedBox());
    expect(view.images, 0, reason: 'images that stay in memory');
    view.paper.dispose();
  });
}

const _millisecond = Duration(milliseconds: 1);

class ViewTester {
  ViewTester(this.tester);

  final WidgetTester tester;
  final typst = FakePaper();
  late final paper = LivePaper(typst, () => '');

  /// Gives a new text to Typst, which answers with this many pages.
  Future<void> compile(int pages, {String? error}) =>
      compileSizes(List.filled(pages, a4), error: error);

  Future<void> compileSizes(List<PageSize> pages, {String? error}) async {
    paper.update();
    typst.compiling.last.answer.complete(compiled(pages, error: error));
    await tester.pump();
    await tester.pump();
  }

  /// Answers one request in [FakePaper.drawing]. The width is not the real one,
  /// but tells the images apart.
  Future<void> answer(int request, {required int width}) => answerWith(
    request,
    PageImage(width: width, height: 1, rgba: Uint8List(width * 4)),
  );

  Future<void> answerWith(int request, PageImage image) async {
    typst.drawing[request].answer.complete(image);
    final before = images;
    for (var i = 0; i < 500 && images == before; i++) {
      await realTime();
    }
    await tester.pump();
  }

  Future<void> resize(Size size) async {
    tester.view.physicalSize = size * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    await tester.pump();
  }

  /// The red parts of the pixels on the screen inside [area], row by row.
  Future<List<List<int>>> pixelsOf(Rect area) async {
    final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    final scale = tester.view.devicePixelRatio;
    final inside = Rect.fromLTRB(
      (area.left * scale).ceilToDouble() + 1,
      max(0, (area.top * scale).ceilToDouble() + 1),
      (area.right * scale).floorToDouble() - 1,
      (area.bottom * scale).floorToDouble() - 1,
    );
    return (await tester.runAsync(() async {
      final image = await layer.toImage(inside);
      final bytes = (await image.toByteData())!;
      final rows = [
        for (var y = 0; y < image.height; y++)
          [
            for (var x = 0; x < image.width; x++)
              bytes.getUint8(4 * (y * image.width + x)),
          ],
      ];
      image.dispose();
      return rows;
    }))!;
  }

  /// Where a page is on the screen, also if it is just out of sight.
  Rect pageRect(int page) =>
      tester.getRect(find.byType(RawImage, skipOffstage: false).at(page));

  ScrollPosition get scroll =>
      tester.state<ScrollableState>(find.byType(Scrollable)).position;

  /// Scrolls to a page, if all pages have the same size. The first page is 0.
  Future<void> scrollTo(int page) async {
    scroll.jumpTo(_height * page / paper.pages.length);
    await tester.pump();
  }

  /// The page at the top of the view, such as 2.5 for halfway the third page.
  double get place => scroll.pixels / _height * paper.pages.length;

  double get _height => scroll.maxScrollExtent + scroll.viewportDimension;

  /// Making an image takes real time, outside the clock of the test.
  Future<void> realTime([int milliseconds = 1]) async {
    for (var i = 0; i < milliseconds; i++) {
      await tester.runAsync(() => Future.delayed(_millisecond));
      await tester.pump();
    }
  }

  /// How many images are in memory. Must be 0 when the view is gone.
  int images = 0;

  /// The widths of the images on the screen, from top to bottom.
  List<int> get shown => [
    for (final image in tester.widgetList<RawImage>(find.byType(RawImage)))
      ?image.image?.width,
  ];
}
