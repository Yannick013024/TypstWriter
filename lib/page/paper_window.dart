import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../editor/editor.dart';
import '../src/rust/api.dart';
import 'live_paper.dart';
import 'paper_view.dart';

/// The window with the editor on the left and the pages on the right.
class PaperWindow extends StatefulWidget {
  const PaperWindow({super.key, required this.paper, required this.text});

  final Paper paper;

  /// The text of the main file at the start.
  final String text;

  @override
  State<PaperWindow> createState() => _PaperWindowState();
}

class _PaperWindowState extends State<PaperWindow> {
  late final _editor = EditorController(text: widget.text);
  late final _paper = LivePaper(widget.paper, () => _editor.text);

  /// The part of the width that the editor has.
  double _part = 0.5;

  @override
  void initState() {
    super.initState();
    _editor.addListener(_paper.update);
    _paper.update();
  }

  @override
  void dispose() {
    _editor.dispose();
    _paper.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DefaultTextStyle(
    style: const TextStyle(color: Color(0xFF000000), fontSize: 13),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Bar(
          color: Color(0xFFFFF3C4),
          child: Text(
            'Nothing is saved. Copy your text before you close TypstWriter.',
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, space) {
              const line = 6.0;
              final both = max(0.0, space.maxWidth - line);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: both * _part,
                    child: ColoredBox(
                      color: const Color(0xFFFFFFFF),
                      child: EditorView(controller: _editor),
                    ),
                  ),
                  MouseRegion(
                    cursor: SystemMouseCursors.resizeColumn,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      dragStartBehavior: DragStartBehavior.down,
                      onHorizontalDragUpdate: (drag) => setState(() {
                        final part = _part + drag.delta.dx / both;
                        _part = part.clamp(0.2, 0.8);
                      }),
                      child: const SizedBox(width: line),
                    ),
                  ),
                  Expanded(
                    child: ColoredBox(
                      color: const Color(0xFFE0E0E0),
                      child: PaperView(paper: _paper),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}

/// A coloured bar over the whole width, with a message.
class _Bar extends StatelessWidget {
  const _Bar({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: color,
    child: Padding(padding: const EdgeInsets.all(8), child: child),
  );
}
