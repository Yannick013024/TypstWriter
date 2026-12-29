import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_tester.dart';

/// Moving a line past an equal one is no step of undo, but its underline does
/// move along. It belongs to the step before it: undo takes both back.
/// For a longer search: --dart-define=RUNS=500
const runs = int.fromEnvironment('RUNS', defaultValue: 20);

void main() {
  const alt = LogicalKeyboardKey.alt;
  const up = LogicalKeyboardKey.arrowUp, down = LogicalKeyboardKey.arrowDown;

  testEditor('undo, move an equal line, redo', 'fout\nfout\nx', (e) async {
    await e.place('fout\nfout\nx');
    await e.keyboard.type('y');
    await e.pause();
    e.underlineWord('fout');
    await e.undo();
    await e.place('');
    await e.shortcut(down, alt);
    await e.redo();
    expect(e.drawn, 'fout\n<fout>\nxy');
    await e.undo();
    expect(e.drawn, 'fout\n<fout>\nx');
  });

  testEditor('type, move an equal line, undo', 'fout\nfout\nx', (e) async {
    await e.place('fout\nfout\nx');
    await e.keyboard.type('y');
    e.underlineWord('fout');
    await e.place('');
    await e.shortcut(down, alt);
    await e.undo();
    expect(e.drawn, '<fout>\nfout\nx');
    await e.redo();
    expect(e.drawn, 'fout\n<fout>\nxy');
  });

  for (var seed = 0; seed < runs; seed++) {
    testEditor('random moves $seed', 'fout\nfout\nfout\n\n\nx', (e) async {
      final random = Random(seed);
      final log = <String>[];

      // What the editor should do. Every line is an object of its own, so equal
      // lines are still different ones.
      final lines = [for (final text in e.text.split('\n')) _Line(text)];
      final last = lines.last;
      final steps = <List<_Edit>>[];
      var done = 0;

      Future<void> goTo(int line) async {
        await e.place('');
        for (var i = 0; i < line; i++) {
          await e.keyboard.press(down);
        }
      }

      for (var i = 0; i < 60; i++) {
        final line = random.nextInt(lines.length);
        final chosen = random.nextInt(7);
        log.add('$chosen on $line');
        if (chosen <= 1) {
          final other = chosen == 0 ? line - 1 : line + 1;
          await goTo(line);
          await e.shortcut(chosen == 0 ? up : down, alt);
          if (other >= 0 && other < lines.length) {
            final edit = _Swap(min(line, other));
            final isStep = lines[line].text != lines[other].text;
            edit.run(lines);
            if (isStep) {
              steps.length = done;
              steps.add([]);
              done++;
            }
            if (done > 0) steps[done - 1].add(edit);
          }
        } else if (chosen == 2) {
          await goTo(lines.indexOf(last));
          await e.keyboard.type('y');
          await e.pause();
          steps.length = done;
          steps.add([_Type(last)..run(lines)]);
          done++;
        } else if (chosen == 5 && lines[line] != last) {
          await goTo(line);
          await e.shortcut(LogicalKeyboardKey.keyD, LogicalKeyboardKey.meta);
          steps.length = done;
          steps.add([_Delete(line)..run(lines)]);
          done++;
        } else if (chosen == 3 && done > 0) {
          await e.undo();
          for (final edit in steps[--done].reversed) {
            edit.takeBack(lines);
          }
        } else if (chosen == 4 && done < steps.length) {
          await e.redo();
          for (final edit in steps[done++]) {
            edit.run(lines);
          }
        } else if (lines[line].text == 'fout' && !lines[line].underlined) {
          var start = 0;
          for (final above in lines.take(line)) {
            start += above.text.length + 1;
          }
          e.controller.underline(TextRange(start: start, end: start + 4));
          lines[line].underlined = true;
        }
        await e.tester.pump();
        final expected = [
          for (final line in lines)
            line.underlined ? '<${line.text}>' : line.text,
        ];
        expect(e.drawn, expected.join('\n'), reason: 'seed $seed: $log');
      }
    });
  }
  testEditor(
    'undo one of two steps, move an equal line, redo',
    'fout\nfout\nx',
    (e) async {
      await e.place('fout\nfout\nx');
      await e.keyboard.type('y');
      await e.pause();
      await e.keyboard.type('z');
      await e.pause();
      e.underlineWord('fout');
      await e.undo();
      await e.place('');
      await e.shortcut(down, alt);
      await e.redo();
      expect(e.drawn, 'fout\n<fout>\nxyz');
    },
  );
}

class _Line {
  _Line(this.text);
  String text;
  bool underlined = false;
}

abstract class _Edit {
  void run(List<_Line> lines);
  void takeBack(List<_Line> lines);
}

/// The line at [first] and the one below it change places.
class _Swap implements _Edit {
  _Swap(this.first);
  final int first;

  @override
  void run(List<_Line> lines) => lines.insert(first, lines.removeAt(first + 1));

  @override
  void takeBack(List<_Line> lines) => run(lines);
}

class _Type implements _Edit {
  _Type(this.line);
  final _Line line;

  @override
  void run(List<_Line> lines) => line.text = 'y${line.text}';

  @override
  void takeBack(List<_Line> lines) => line.text = line.text.substring(1);
}

class _Delete implements _Edit {
  _Delete(this.index);
  final int index;
  late _Line line;

  @override
  void run(List<_Line> lines) => line = lines.removeAt(index);

  @override
  void takeBack(List<_Line> lines) => lines.insert(index, line);
}
