import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/page/live_paper.dart';

import 'fake_paper.dart';

void main() {
  late FakePaper typst;
  late LivePaper paper;
  var text = '';
  var reads = 0;
  setUp(() {
    typst = FakePaper();
    reads = 0;
    paper = LivePaper(typst, () {
      reads++;
      return text;
    });
  });
  void type(String newText) {
    text = newText;
    paper.update();
  }

  test('R-006: a new text gives new pages', () async {
    var changes = 0;
    paper.addListener(() => changes++);

    type('one');
    typst.compiling.single.answer.complete(compiled(const [a4, a4, a4]));
    await pumpEventQueue();

    expect(typst.texts, ['one']);
    expect(paper.pages, hasLength(3));
    expect(changes, 1);
  });

  test('B1: Typst gets one text at a time, and then only the newest', () async {
    type('one');
    type('two');
    type('three');
    expect(typst.texts, ['one']);

    typst.compiling.last.answer.complete(compiled(const [a4]));
    await pumpEventQueue();
    expect(typst.texts, ['one', 'three']);
    expect(paper.pages, hasLength(1));

    typst.compiling.last.answer.complete(compiled(const [a4, a4, a4]));
    await pumpEventQueue();
    expect(typst.texts, ['one', 'three']);
    expect(paper.pages, hasLength(3));
    // The text of a long paper is large, so typing does not read it.
    expect(reads, 2);
  });

  test('B5: an error at the start gives a message', () async {
    type('#');
    typst.compiling.last.answer.complete(
      compiled(const [], error: 'expected x'),
    );
    await pumpEventQueue();

    expect(paper.pages, isEmpty);
    expect(paper.problems.single.message, 'expected x');

    type('');
    typst.compiling.last.answer.complete(compiled(const [a4]));
    await pumpEventQueue();
    expect(paper.pages, hasLength(1));
    expect(paper.problems, isEmpty);
  });

  // For example if the computer has no room for another thread.
  test(
    'R-009: an exception keeps the pages and does not stop the next text',
    () async {
      type('good');
      typst.compiling.last.answer.complete(compiled(const [a4, a4, a4]));
      await pumpEventQueue();

      type('two');
      typst.compiling.last.answer.completeError(StateError('no thread'));
      await pumpEventQueue();
      expect(paper.pages, hasLength(3));
      expect(paper.problems, hasLength(1));

      type('three');
      expect(typst.texts, ['good', 'two', 'three']);
      typst.compiling.last.answer.complete(compiled(const [a4]));
      await pumpEventQueue();
      expect(paper.pages, hasLength(1));
      expect(paper.problems, isEmpty);
    },
  );

  // testWidgets has its own clock, so nobody waits for these 10 seconds.
  testWidgets('B3: after 10 seconds the paper takes long', (tester) async {
    type('good');
    typst.compiling.last.answer.complete(compiled(const [a4, a4, a4]));
    await tester.pump();
    var changes = 0;
    paper.addListener(() => changes++);

    type('endless');
    await tester.pump(const Duration(seconds: 9));
    type('typing goes on'); // Does not start the 10 seconds again.
    expect(paper.takesLong, false);
    await tester.pump(const Duration(seconds: 1));
    expect(paper.takesLong, true);
    expect(changes, 1);
    expect(paper.pages, hasLength(3));

    // It was only slow after all.
    typst.compiling.last.answer.complete(compiled(const [a4, a4, a4, a4]));
    await tester.pump();
    expect(paper.takesLong, false);
    expect(paper.pages, hasLength(4));

    // The next text has its own 10 seconds.
    await tester.pump(const Duration(seconds: 9));
    expect(paper.takesLong, false);
    typst.compiling.last.answer.complete(compiled(const [a4, a4, a4, a4]));
    await tester.pump(const Duration(seconds: 20));
    expect(paper.takesLong, false);
  });

  testWidgets('B3: closing a paper while Typst is busy', (tester) async {
    type('slow');
    type('next');
    paper.dispose();

    await tester.pump(const Duration(seconds: 10));
    typst.compiling.last.answer.complete(compiled(const [a4]));
    await tester.pump(const Duration(seconds: 10));
    expect(typst.texts, ['slow']);
  });
}
