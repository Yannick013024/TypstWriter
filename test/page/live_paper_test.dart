import 'package:flutter/foundation.dart';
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
}
