import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../editor/editor.dart';
import '../src/rust/api.dart';
import '../window/components.dart';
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
    child: KeepsKeyboard(child: _content()),
  );

  Widget _content() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Toolbar(
        title: 'TypstWriter',
        buttons: [
          SettingsButton(
            name: 'Settings',
            items: [
              MenuItem(
                'About TypstWriter',
                () => showMessage(
                  context,
                  title: 'About TypstWriter',
                  text:
                      'A Typst editor for papers. '
                      'Free software under the Apache 2.0 licence.',
                  close: 'Close',
                ),
              ),
            ],
          ),
        ],
      ),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: PaperView(paper: _paper)),
                        _Messages(paper: _paper),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ],
  );
}

/// The bar below the page: what is wrong with the text, or nothing.
class _Messages extends StatefulWidget {
  const _Messages({required this.paper});

  final LivePaper paper;

  @override
  State<_Messages> createState() => _MessagesState();
}

class _MessagesState extends State<_Messages> {
  /// Runs from the first error after a correct version. Null without an error.
  Timer? _timer;

  /// Otherwise the bar flashes at every half-typed word.
  bool _longEnough = false;

  @override
  void initState() {
    super.initState();
    widget.paper.addListener(_follow);
  }

  void _follow() => setState(() {
    if (widget.paper.problems.isEmpty) {
      _timer?.cancel();
      _timer = null;
      _longEnough = false;
    } else {
      _timer ??= Timer(
        const Duration(seconds: 1),
        () => setState(() => _longEnough = true),
      );
    }
  });

  @override
  void dispose() {
    _timer?.cancel();
    widget.paper.removeListener(_follow);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final problems = widget.paper.problems;
    final List<String> lines;
    if (widget.paper.takesLong) {
      final hasPage = widget.paper.pages.isNotEmpty;
      lines = [
        'Typst has been busy for more than 10 seconds. '
            '${hasPage ? 'The page shows an older version. ' : ''}'
            'If this does not stop, copy your text and restart TypstWriter.',
      ];
    } else if (_longEnough) {
      lines = [
        problems.first.message,
        for (final hint in problems.first.hints) 'Hint: $hint',
        if (problems.length > 1) 'and ${problems.length - 1} more',
      ];
    } else {
      return const SizedBox();
    }
    return _Bar(
      color: const Color(0xFFFFDAD6),
      child: ConstrainedBox(
        // A longer message can be scrolled, so the page stays visible.
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height / 4,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final line in lines) Text(line)],
          ),
        ),
      ),
    );
  }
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
