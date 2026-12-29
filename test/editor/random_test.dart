import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_tester.dart';
import 'mac_keyboard.dart';

/// Presses random keys, always the same ones. For a longer search:
/// flutter test test/editor/random_test.dart --dart-define=RUNS=500
const runs = int.fromEnvironment('RUNS', defaultValue: 40);

void main() {
  // Every word has its own number. The user only types x, -, ', ^ and ~, so no
  // word can come back by accident.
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
        final drawn = e.drawn;
        final red = [
          for (final part in drawn.split(RegExp('(?=<)|(?<=>)')))
            for (final _ in part.replaceAll(RegExp('[<>]'), '').codeUnits)
              part.startsWith('<'),
        ];
        for (final word in underlined) {
          final at = e.text.indexOf(word);
          if (at < 0) continue;
          final itsLetters = red.sublist(at, at + word.length);
          expect(itsLetters, everyElement(true), reason: '$word, $why\n$drawn');
          expect(drawn, contains(word), reason: 'in two parts, $why');
        }
        for (final part in RegExp('<([^>]*)>').allMatches(drawn)) {
          expect(
            underlined.any((word) => isPartOf(part[1]!, word)),
            true,
            reason: '${part[1]}, $why',
          );
        }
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
  }
}

/// Whether [part] has only letters of [word], and letters that the user typed.
bool isPartOf(String part, String word) =>
    part.split('').every("$word-x'^~ ".contains);

const meta = LogicalKeyboardKey.meta, alt = LogicalKeyboardKey.alt;
const shift = LogicalKeyboardKey.shift, tab = LogicalKeyboardKey.tab;

typedef Action = Future<void> Function(EditorTester e, Random random);

final actions = <String, Action>{
  'type': (e, _) => e.keyboard.type('x-'),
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
