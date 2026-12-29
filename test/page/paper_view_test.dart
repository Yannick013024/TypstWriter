import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/page/live_paper.dart';
import 'package:typst_writer/page/paper_view.dart';

import 'fake_paper.dart';

void main() {
  testView('R-006: only the visible pages are drawn', (view) async {
    await view.compile(200);

    expect(view.typst.drawn, contains(0));
    expect(view.typst.drawn.length, lessThan(5));
  });
}

/// The pages next to each other in a window of 800 by 600.
void testView(String name, Future<void> Function(ViewTester view) test) {
  testWidgets(name, (tester) async {
    final view = ViewTester(tester);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: PaperView(paper: view.paper),
      ),
    );
    await test(view);
    await tester.pumpWidget(const SizedBox());
    view.paper.dispose();
  });
}

class ViewTester {
  ViewTester(this.tester);

  final WidgetTester tester;
  final typst = FakePaper();
  late final paper = LivePaper(typst);

  /// Gives a new text to Typst, which answers with this many pages.
  Future<void> compile(int pages, {String? error}) async {
    paper.update('text');
    typst.compiling.last.answer.complete(compiled(pages, error: error));
    await tester.pump();
    await tester.pump();
  }
}
