import 'package:flutter/widgets.dart';

import '../src/rust/api.dart';
import 'live_paper.dart';

/// Shows the pages of a paper below each other.
class PaperView extends StatelessWidget {
  const PaperView({super.key, required this.paper});

  final LivePaper paper;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, space) => ListenableBuilder(
      listenable: paper,
      builder: (context, _) {
        double scale(PageSize page) => space.maxWidth / page.width;
        final pages = paper.pages;
        // Makes only the pages that are visible, or almost.
        return ListView.builder(
          itemCount: pages.length,
          itemExtentBuilder: (i, _) =>
              i < pages.length ? pages[i].height * scale(pages[i]) : null,
          itemBuilder: (_, i) => _PageView(
            paper: paper,
            page: i,
            pixelsPerPoint:
                scale(pages[i]) * MediaQuery.devicePixelRatioOf(context),
          ),
        );
      },
    ),
  );
}

/// One page. Lives as long as the page is visible, or almost.
class _PageView extends StatefulWidget {
  const _PageView({
    required this.paper,
    required this.page,
    required this.pixelsPerPoint,
  });

  final LivePaper paper;
  final int page;
  final double pixelsPerPoint;

  @override
  State<_PageView> createState() => _PageViewState();
}

class _PageViewState extends State<_PageView> {
  @override
  void initState() {
    super.initState();
    widget.paper.draw(widget.page, widget.pixelsPerPoint);
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFFFFFFFF));
}
