import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_tester.dart';
import 'mac_keyboard.dart';

/// Presses random keys, always the same ones. For a longer search:
/// flutter test test/editor/random_test.dart --dart-define=RUNS=500
const runs = int.fromEnvironment('RUNS', defaultValue: 40);

void main() {
  const words = ['één1', 'cafe\u03012', '\u{1F600}3', 'fout4', 'zes6'];
  final text =
      '- ${words[0]} ${words[1]}\n\n  - ${words[2]}\n${words[3]}\n\n'
      '${words[4]}';

  for (var seed = 0; seed < runs; seed++) {
    testEditor('random keys $seed', text, (e) async {
      final random = Random(seed);
      final underlined = <String>{};
      final log = <String>[];

      void check(String when) {
        final why = '$when\n${e.text}';
        // Half an emoji, or an accent without its letter.
        final broken = RegExp(
          '[\u{D800}-\u{DFFF}]|(?<!e)\u0301',
          unicode: true,
        );
        expect(broken.hasMatch(e.text), false, reason: why);
        // An accent that waited never stays behind as a sign of macOS.
        expect(e.text, isNot(matches('[ˆ˜]')), reason: why);
        expect(e.text.split('\n'), contains(e.keyboard.line), reason: why);
        // Where the underlines are is only an estimate here. But they never
        // change the text.
        final drawn = e.drawn.replaceAll(RegExp('[<>]'), '');
        expect(drawn, e.text, reason: why);
      }

      for (var i = 0; i < 40; i++) {
        final word = words[random.nextInt(words.length)];
        if (i % 5 == 0 && e.text.contains(word) && underlined.add(word)) {
          final whileDeleting = random.nextBool();
          log.add('underline $word, while deleting: $whileDeleting');
          if (whileDeleting) {
            final end = e.text.indexOf(word) + word.length;
            await e.place(e.text.substring(0, end));
            await e.keyboard.type('x');
            await e.pause();
            await e.keyboard.press(LogicalKeyboardKey.backspace);
          }
          e.underlineWord(word);
          if (whileDeleting) {
            await e.keyboard.press(LogicalKeyboardKey.backspace);
          }
        }
        final name = actions.keys.elementAt(random.nextInt(actions.length));
        log.add(name);
        await actions[name]!(e, random);
        await e.tester.pump();
        check('seed $seed: $log');
      }

      Future<void> repeat(Future<void> Function() key) async {
        for (var i = 0; i < 80; i++) {
          await key();
          // Undo and redo stop at texts that no check saw before.
          expect(e.text, isNot(matches('[ˆ˜]')), reason: 'seed $seed: $log');
        }
      }

      await repeat(e.redo); // The last command can have been undo.
      final last = e.text;
      await repeat(e.undo);
      expect(e.text, text, reason: 'undo of seed $seed: $log');
      check('undo of seed $seed: $log');
      await repeat(e.redo);
      expect(e.text, last, reason: 'redo of seed $seed: $log');
      check('redo of seed $seed: $log');
    });

    // D8: a simple model of undo. [mustCome] has the texts that undo has to
    // give again, in the right order. Undo may stop at more texts.
    testEditor('random undo $seed', text, (e) async {
      final random = Random(seed);
      final existed = {text}, mustCome = <String>[], log = <String>[];
      final edits = [
        for (final name in actions.keys)
          if (name != 'undo' && name != 'redo') name,
      ];
      var undoing = false, signals = 0;
      e.controller.addListener(() {
        signals++;
        if (!undoing) existed.add(e.text);
      });

      /// Presses the key until nothing changes, and gives the texts in between.
      Future<List<String>> all(Future<void> Function() key) async {
        final texts = [e.text];
        while (true) {
          signals = 0;
          await key();
          final reason = 'seed $seed: $log\n$texts\n${e.text}';
          expect(signals, e.text == texts.last ? 0 : 1, reason: reason);
          if (e.text == texts.last) return texts;
          expect(existed, contains(e.text), reason: reason);
          expect(texts.length, lessThan(500), reason: reason);
          texts.add(e.text);
        }
      }

      for (var round = 0; round < 4; round++) {
        for (var i = 0; i < 10; i++) {
          final name = edits[random.nextInt(edits.length)];
          log.add(name);
          if (name == 'type over') await select(e, random);
          final before = e.text;
          await actions[name]!(e, random);
          // At the edge of the text nothing was selected, so the x only comes
          // behind the letters before it.
          final onlyTyped =
              name == 'type over' && e.text.length > before.length;
          if (e.text != before && ownStep.contains(name) && !onlyTyped) {
            mustCome.add(before);
          }
        }

        undoing = true;
        final last = e.text;
        final back = await all(e.undo);
        final reason = 'seed $seed: $log\n$back';
        expect(back.last, text, reason: reason);
        final texts = back.reversed.toList();
        var at = 0;
        for (final must in mustCome) {
          at = texts.indexOf(must, at);
          expect(at, isNot(-1), reason: '"$must" is lost, $reason');
        }
        expect(await all(e.redo), texts, reason: reason);
        expect(e.text, last, reason: reason);

        // Go on from a text in the middle. Now every step in front is known.
        final steps = random.nextInt(texts.length);
        for (var i = 0; i < steps; i++) {
          await e.undo();
        }
        log.add('undo $steps times');
        undoing = false;
        mustCome
          ..clear()
          ..addAll(texts.take(texts.length - steps));
      }
    });
  }
}

/// Edits that always are a step of their own.
const ownStep = {
  'type over',
  'paste',
  'cut',
  'delete line',
  'Tab',
  'Shift+Tab',
  'Ctrl+T',
  'Enter',
};

/// Selects at most six letters, to the left or to the right.
Future<void> select(EditorTester e, Random random) async {
  final arrow = random.nextBool()
      ? LogicalKeyboardKey.arrowLeft
      : LogicalKeyboardKey.arrowRight;
  for (var i = random.nextInt(6); i >= 0; i--) {
    await e.shortcut(arrow, shift);
  }
}

const meta = LogicalKeyboardKey.meta, alt = LogicalKeyboardKey.alt;
const shift = LogicalKeyboardKey.shift, tab = LogicalKeyboardKey.tab;

typedef Action = Future<void> Function(EditorTester e, Random random);

final actions = <String, Action>{
  'type': (e, _) => e.keyboard.type('x-'),
  // The random undo test selects something first.
  'type over': (e, _) => e.keyboard.type('x'),
  'pause': (e, _) => e.pause(),
  'click': (e, random) => e.click(random.nextInt(6), random.nextInt(12)),
  'accent, click': (e, random) async {
    await e.keyboard.press(null, [mark("'")]);
    await e.click(random.nextInt(6), random.nextInt(12));
  },
  'accent, Backspace': (e, _) async {
    await e.keyboard.press(null, [mark("'")]);
    await e.keyboard.press(LogicalKeyboardKey.backspace, [insert("'")]);
  },
  'sign': (e, random) async {
    final accent = random.nextBool() ? 'ˆ' : '˜';
    await e.keyboard.press(null, [mark(accent)]);
    if (random.nextBool()) await e.pause();
    await switch (random.nextInt(3)) {
      0 => e.click(random.nextInt(6), random.nextInt(12)),
      1 => e.keyboard.press(LogicalKeyboardKey.enter, [insert(accent)]),
      _ => e.keyboard.press(LogicalKeyboardKey.arrowUp, [insert(accent)]),
    };
  },
  // The x ends the last accent, so afterwards nothing waits. Sometimes the user
  // thinks for a while before the next key.
  'accents': (e, random) async {
    final keys = [for (var i = 0; i < 5; i++) "^~'x-"[random.nextInt(5)], 'x'];
    final oneMessage = random.nextBool(), numberPad = random.nextBool();
    if (random.nextBool()) {
      final fast = random.nextBool();
      await e.keyboard.typeOnMac(
        keys.join(),
        oneMessage: oneMessage,
        numberPad: numberPad,
        fast: fast,
      );
    } else {
      for (final key in keys) {
        await e.keyboard.typeOnMac(
          key,
          oneMessage: oneMessage,
          numberPad: numberPad,
        );
        if (random.nextBool()) await e.pause();
      }
    }
    expect(e.text, contains(keys.join()));
  },
  'paste': (e, _) => e.paste('x\nx'),
  'undo': (e, _) => e.undo(),
  'redo': (e, _) => e.redo(),
  'Ctrl+T': (e, _) =>
      e.shortcut(LogicalKeyboardKey.keyT, LogicalKeyboardKey.control),
  'Ctrl+T twice': (e, _) async {
    const control = LogicalKeyboardKey.control;
    await e.shortcut(LogicalKeyboardKey.keyT, control);
    await e.keyboard.press(LogicalKeyboardKey.arrowLeft);
    await e.shortcut(LogicalKeyboardKey.keyT, control);
  },
  'cut': (e, _) => e.shortcut(LogicalKeyboardKey.keyX, meta),
  'delete line': (e, _) => e.shortcut(LogicalKeyboardKey.keyD, meta),
  'Tab': (e, _) => e.keyboard.press(tab),
  'Shift+Tab': (e, _) => e.shortcut(tab, shift),
  for (final key in [
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.backspace,
    LogicalKeyboardKey.delete,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
  ]) ...{
    key.keyLabel: (e, _) => e.keyboard.press(key),
    'Shift+${key.keyLabel}': (e, _) => e.shortcut(key, shift),
    'Option+${key.keyLabel}': (e, _) => e.shortcut(key, alt),
  },
};
