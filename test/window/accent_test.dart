import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/window/app.dart';
import 'package:typst_writer/window/components.dart';
import 'package:typst_writer/window/settings.dart';

const _green = Color(0xFF34C759);

/// R-128: what the computer can answer to the question for its accent colour.
void main() {
  <String, (Object? Function(), Color?)>{
    'a colour': (() => 0xFF34C759, _green),
    'no colour': (() => null, null),
    // The package makes this yellow from the answer "none" (-1, -1, -1).
    'none, on Linux': (() => 0xFFFFFF01, null),
    'an error': (() => throw PlatformException(code: 'no'), null),
    'nonsense': (() => 'red', null),
  }.forEach((name, answers) {
    final (answer, expected) = answers;
    testWidgets('R-128: the computer answers with $name', (tester) async {
      _computer(tester, () async => answer());
      expect(await readAccent(), expected);

      await tester.pumpWidget(const WindowApp(child: SizedBox()));
      await tester.pump();
      expect(_mainColour(tester), expected ?? ownColour);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('R-128: the start does not wait for a slow answer', (
    tester,
  ) async {
    final answer = Completer<Object?>();
    var questions = 0;
    _computer(tester, () {
      questions++;
      return answer.future;
    });
    WindowApp? window;
    unawaited(
      inTime(readAccent()).then((accent) {
        window = WindowApp(accent: accent, child: const SizedBox());
      }),
    );
    await tester.pump(const Duration(milliseconds: 90));
    expect(window, null);
    await tester.pump(const Duration(milliseconds: 20));

    // The window still gets the colour when it comes, from the same question.
    await tester.pumpWidget(window!);
    expect(_mainColour(tester), ownColour);
    answer.complete(0xFF34C759);
    await tester.pump();
    await tester.pump();
    expect(_mainColour(tester), _green);
    expect(questions, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('R-128: a slow start of the rest does not count', (tester) async {
    _computer(tester, () async => 0xFF34C759);
    final accent = readAccent();
    // As if Rust takes half a second, which holds up everything.
    await tester.pump(const Duration(milliseconds: 500));
    expect((await inTime(accent)).now, _green);
  });

  testWidgets('R-128: the first image already has the accent colour', (
    tester,
  ) async {
    _computer(tester, () => Completer<Object?>().future);
    final accent = (now: _green, later: Completer<Color?>().future);
    await tester.pumpWidget(WindowApp(accent: accent, child: const SizedBox()));
    expect(_mainColour(tester), _green);
    await tester.pumpWidget(const SizedBox());
  });

  // On Linux, the window only gets the focus after its first frame. On the Mac, the
  // app can have it before.
  for (final focus in const ['before', 'after']) {
    testWidgets('R-128: one question at the start, with the focus $focus the '
        'first frame, and one at every return', (tester) async {
      var questions = 0;
      var accent = 0xFF34C759;
      _computer(tester, () async {
        questions++;
        return accent;
      });
      void change(AppLifecycleState state) =>
          tester.binding.handleAppLifecycleStateChanged(state);

      if (focus == 'before') change(AppLifecycleState.resumed);
      // As in main.
      final first = await inTime(readAccent());
      await tester.pumpWidget(
        WindowApp(accent: first, child: const SizedBox()),
      );
      if (focus == 'after') {
        change(AppLifecycleState.inactive);
        change(AppLifecycleState.resumed);
      }
      await tester.pump();
      expect((_mainColour(tester), questions), (_green, 1));

      accent = 0xFFFF5257;
      for (final expected in const [2, 3]) {
        change(AppLifecycleState.inactive);
        change(AppLifecycleState.resumed);
        await tester.pump();
        await tester.pump();
        expect((_mainColour(tester), questions), (Color(accent), expected));
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
}

void _computer(WidgetTester tester, Future<Object?> Function() answer) => tester
    .binding
    .defaultBinaryMessenger
    .setMockMethodCallHandler(DynamicColorPlugin.channel, (_) => answer());

Color _mainColour(WidgetTester tester) => tester
    .widget<SettingsScope>(find.byType(SettingsScope))
    .notifier!
    .mainColour;
