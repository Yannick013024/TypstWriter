import 'dart:developer';
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typst_writer/editor/editor.dart';
import 'package:typst_writer/main.dart';
import 'package:typst_writer/src/rust/frb_generated.dart';

import '../test/editor/mac_keyboard.dart';
import '../test/make_papers.dart';

const places = 50, lettersPerPlace = 20;

/// Measured: from the moment the letter arrives in the app, as a key press and
/// a text message, until the computer finished drawing the frame with it.
/// Not measured: the keyboard, macOS before the app, and the screen itself.
///
/// The editor is in the window of the app. So during the typing, Typst is busy
/// too, and the page next to the editor is drawn again and again.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized()
          // Draw a frame whenever the app asks for one, as in normal use.
          .framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  setUpAll(RustLib.init);

  testWidgets('R-003: a letter is visible within 50 ms in the 200-page paper', (
    tester,
  ) async {
    final folder = makeLongPaper();
    addTearDown(() => folder.deleteSync(recursive: true));

    final timings = <int, FrameTiming>{};
    void remember(List<FrameTiming> frames) =>
        timings.addAll({for (final frame in frames) frame.frameNumber: frame});
    SchedulerBinding.instance.addTimingsCallback(remember);
    addTearDown(
      () => SchedulerBinding.instance.removeTimingsCallback(remember),
    );

    keepKeyboard();

    tester.testTextInput.register();
    await tester.pumpWidget(await openPaper('${folder.path}/main.typ'));
    final controller = tester
        .widget<EditorView>(find.byType(EditorView))
        .controller;
    final text = controller.text;
    for (var i = 0; i < places; i++) {
      final start = text.length * i ~/ places;
      controller.underline(TextRange(start: start, end: start + 8));
    }
    final keyboard = MacKeyboard(tester);
    final random = Random(1);

    final letters = <({int arrived, int frame})>[];
    final typedAt = <double>[]; // 0 is the start of the text, 1 the end.
    for (var place = 0; place < places; place++) {
      await _click(tester, place / (places - 1), random);
      final before = controller.text;
      for (var i = 0; i < lettersPerPlace; i++) {
        final letter = String.fromCharCode(97 + random.nextInt(26));
        final pause = Future<void>.delayed(
          Duration(milliseconds: 40 + random.nextInt(25)),
        );
        final length = controller.text.length;
        final arrived = Timeline.now;
        await keyboard.pressDown(LogicalKeyboardKey.keyE, [insert(letter)]);
        expect(controller.text.length, length + 1);
        final frame = await _frameWith(tester, keyboard.line);
        letters.add((arrived: arrived, frame: frame));
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyE);
        await pause;
      }
      final after = controller.text;
      var same = 0;
      while (same < before.length && before[same] == after[same]) {
        same++;
      }
      typedAt.add(same / before.length);
    }

    // The letters really went to every part of the paper.
    typedAt.sort();
    expect(typedAt.first, lessThan(0.1));
    expect(typedAt[places ~/ 2], closeTo(0.5, 0.1));
    expect(typedAt.last, greaterThan(0.9));

    // Flutter reports the times of frames in groups, up to a second later.
    while (!timings.containsKey(letters.last.frame)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    final milliseconds = [
      for (final (:arrived, :frame) in letters)
        (timings[frame]!.timestampInMicroseconds(FramePhase.rasterFinish) -
                arrived) /
            1000,
    ]..sort();
    expect(milliseconds, hasLength(1000));
    expect(milliseconds.first, greaterThan(0));

    final limit = milliseconds[949];
    const build = kReleaseMode
        ? 'release'
        : (kProfileMode ? 'profile' : 'debug');
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;
    debugPrint(
      'R-003: 95% within ${limit.toStringAsFixed(1)} ms, '
      'median ${milliseconds[499].toStringAsFixed(1)} ms, '
      'slowest ${milliseconds.last.toStringAsFixed(1)} ms '
      '($build build, ${Platform.operatingSystem}, '
      '${tester.view.display.refreshRate.round()} Hz, '
      'window ${size.width.round()} x ${size.height.round()}, '
      'typed from ${(100 * typedAt.first).round()}% '
      'to ${(100 * typedAt.last).round()}% of the text)',
    );
    // Only the M3 Mac counts. GitHub's computers just report their numbers.
    if (Platform.isMacOS) expect(limit, lessThan(50));

    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 10)));
}

/// Scrolls to a part of the paper and clicks somewhere in the text.
Future<void> _click(WidgetTester tester, double part, Random random) async {
  final scroll = tester.state<ScrollableState>(
    find.descendant(
      of: find.byType(EditorView),
      matching: find.byType(Scrollable),
    ),
  );
  scroll.position.jumpTo(scroll.position.maxScrollExtent * part);
  await tester.pump();
  final editor = tester.getRect(find.byType(EditorView));
  await tester.tapAt(
    editor.topLeft +
        Offset(
          editor.width * (0.1 + 0.8 * random.nextDouble()),
          editor.height * (0.1 + 0.8 * random.nextDouble()),
        ),
  );
  // Longer than a double click, which would select a word.
  await Future<void>.delayed(const Duration(milliseconds: 400));
}

/// Waits for the first frame that draws [line], and gives its number.
Future<int> _frameWith(WidgetTester tester, String line) async {
  final dynamic field = tester.allRenderObjects.firstWhere(
    (object) => object.runtimeType.toString() == '_CodeFieldRender',
  );
  for (var frames = 0; frames < 100; frames++) {
    await SchedulerBinding.instance.endOfFrame;
    for (final dynamic drawn in field.displayParagraphs) {
      if ((drawn.paragraph.span as TextSpan).toPlainText() == line) {
        return PlatformDispatcher.instance.frameData.frameNumber;
      }
    }
  }
  throw TestFailure('The letter was not drawn within 100 frames: $line');
}
