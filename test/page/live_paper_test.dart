import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/page/live_paper.dart';

import 'fake_paper.dart';

void main() {
  late FakePaper typst;
  late LivePaper paper;
  setUp(() {
    typst = FakePaper();
    paper = LivePaper(typst);
  });

  test('R-006: a new text gives new pages', () async {
    var changes = 0;
    paper.addListener(() => changes++);

    paper.update('one');
    typst.compiling.single.answer.complete(compiled(3));
    await pumpEventQueue();

    expect(typst.texts, ['one']);
    expect(paper.pages, hasLength(3));
    expect(changes, 1);
  });

  test('B1: Typst gets one text at a time, and then only the newest', () async {
    paper.update('one');
    paper.update('two');
    paper.update('three');
    expect(typst.texts, ['one']);

    typst.compiling.last.answer.complete(compiled(1));
    await pumpEventQueue();
    expect(typst.texts, ['one', 'three']);
    expect(paper.pages, hasLength(1));

    typst.compiling.last.answer.complete(compiled(3));
    await pumpEventQueue();
    expect(typst.texts, ['one', 'three']);
    expect(paper.pages, hasLength(3));
  });

  test('B5: an error at the start gives a message', () async {
    paper.update('#');
    typst.compiling.last.answer.complete(compiled(0, error: 'expected x'));
    await pumpEventQueue();

    expect(paper.pages, isEmpty);
    expect(paper.problems.single.message, 'expected x');

    paper.update('');
    typst.compiling.last.answer.complete(compiled(1));
    await pumpEventQueue();
    expect(paper.pages, hasLength(1));
    expect(paper.problems, isEmpty);
  });

  // For example if the computer has no room for another thread.
  test(
    'R-009: an exception keeps the pages and does not stop the next text',
    () async {
      paper.update('good');
      typst.compiling.last.answer.complete(compiled(3));
      await pumpEventQueue();

      paper.update('two');
      typst.compiling.last.answer.completeError(StateError('no thread'));
      await pumpEventQueue();
      expect(paper.pages, hasLength(3));
      expect(paper.problems, hasLength(1));

      paper.update('three');
      expect(typst.texts, ['good', 'two', 'three']);
      typst.compiling.last.answer.complete(compiled(1));
      await pumpEventQueue();
      expect(paper.pages, hasLength(1));
      expect(paper.problems, isEmpty);
    },
  );
}
