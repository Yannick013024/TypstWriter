import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../src/rust/api.dart';
import 'live_paper.dart';

/// Shows the pages of a paper below each other.
class PaperView extends StatelessWidget {
  const PaperView({super.key, required this.paper});

  final LivePaper paper;

  /// In points, like all sizes in Typst: 72 points are 1 inch.
  static const _a4Width = 595.28, _margin = 16.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, space) => ListenableBuilder(
      listenable: paper,
      builder: (context, _) {
        final pixelsPerUnit = MediaQuery.devicePixelRatioOf(context);
        // Whole pixels, because half a pixel makes the letters less sharp.
        double whole(double size) =>
            (size * pixelsPerUnit).round() / pixelsPerUnit;
        // An A4 page with its margins fills the width. Smaller pages have the
        // same scale, and wider pages are made to fit.
        final a4Scale = space.maxWidth / (_a4Width + 2 * _margin);
        final margin = whole(_margin * a4Scale);
        double scale(PageSize page) => a4Scale * min(1, _a4Width / page.width);
        final pages = paper.pages;
        // Makes only the pages that are visible, or almost.
        return ListView.builder(
          padding: EdgeInsets.only(bottom: margin),
          itemCount: pages.length,
          itemExtentBuilder: (i, _) => i < pages.length
              ? margin + whole(pages[i].height * scale(pages[i]))
              : null,
          itemBuilder: (_, i) => Padding(
            padding: EdgeInsets.only(
              top: margin,
              left: whole(
                (space.maxWidth - pages[i].width * scale(pages[i])) / 2,
              ),
            ),
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: whole(pages[i].width * scale(pages[i])),
                height: double.infinity,
                child: _PageView(
                  paper: paper,
                  version: paper.version,
                  page: i,
                  pixelsPerPoint: scale(pages[i]) * pixelsPerUnit,
                ),
              ),
            ),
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
    required this.version,
    required this.page,
    required this.pixelsPerPoint,
  });

  final LivePaper paper;
  final int version;
  final int page;
  final double pixelsPerPoint;

  @override
  State<_PageView> createState() => _PageViewState();
}

class _PageViewState extends State<_PageView> {
  ui.Image? _image;

  /// Why there is no image.
  String? _message;
  bool _drawing = false;

  /// What the image should show: a version and a size. A record, like a tuple
  /// in Python: two of them are equal if their values are.
  (int, double) get _wanted => (widget.version, widget.pixelsPerPoint);

  /// What the last drawing showed.
  (int, double)? _drawn;

  @override
  void initState() {
    super.initState();
    _draw();
  }

  /// After an edit, or when the window gets another size.
  @override
  void didUpdateWidget(_PageView old) {
    super.didUpdateWidget(old);
    _draw();
  }

  /// Draws one image at a time, so an old one can never replace a newer one.
  Future<void> _draw() async {
    if (_drawing) return;
    _drawing = true;
    while (mounted && _drawn != _wanted) {
      _drawn = _wanted;
      try {
        final page = await widget.paper.draw(
          widget.page,
          widget.pixelsPerPoint,
        );
        if (!mounted) return; // The page is out of sight.
        if (page == null) continue;
        final image = await _toImage(page);
        if (mounted) {
          setState(() => _show(image));
        } else {
          image.dispose();
        }
      } catch (error) {
        final message = error is Problem
            ? error.message
            : 'This page cannot be shown.';
        if (mounted) setState(() => _show(null, message));
      }
    }
    _drawing = false;
  }

  /// Images are not in the memory that Dart cleans up by itself.
  void _show(ui.Image? image, [String? message]) {
    _image?.dispose();
    _image = image;
    _message = message;
  }

  @override
  void dispose() {
    _show(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFFFFFFF),
    child: _message == null
        ? RawImage(image: _image, fit: BoxFit.fill)
        : Text(_message!, style: const TextStyle(color: Color(0xFF000000))),
  );
}

/// Hands the pixels to the graphics card.
Future<ui.Image> _toImage(PageImage page) async {
  final pixels = await ui.ImmutableBuffer.fromUint8List(page.rgba);
  final description = ui.ImageDescriptor.raw(
    pixels,
    width: page.width,
    height: page.height,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await description.instantiateCodec();
  final frame = await codec.getNextFrame();
  codec.dispose();
  description.dispose();
  pixels.dispose();
  return frame.image;
}
