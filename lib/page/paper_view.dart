import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../src/rust/api.dart';
import '../window/texts.dart';
import 'live_paper.dart';

/// Shows the pages of a paper below each other.
class PaperView extends StatefulWidget {
  const PaperView({
    super.key,
    required this.paper,
    required this.dark,
    required this.texts,
  });

  final LivePaper paper;

  /// Whether the pages have a dark background and light letters.
  final bool dark;

  /// The language of a message in the place of a page.
  final Texts texts;

  @override
  State<PaperView> createState() => _PaperViewState();
}

class _PaperViewState extends State<PaperView> {
  final _scroll = ScrollController();
  double _width = 0;

  /// The width to draw for. Follows when the width is steady, because Typst
  /// remembers photos at every size, and that takes much memory.
  double _steadyWidth = 0;
  Timer? _steady;

  /// All heights grow with the width, so the place in the paper does too.
  void _useWidth(double width) {
    // Windows gives a minimised window no size. It keeps the last one.
    if (width == 0 || width == _width) return;
    if (_scroll.hasClients) {
      _scroll.position.correctPixels(_scroll.offset * width / _width);
    }
    _width = width;
    if (_steadyWidth == 0) _steadyWidth = width;
    _steady?.cancel();
    _steady = Timer(
      const Duration(milliseconds: 200),
      () => setState(() => _steadyWidth = width),
    );
  }

  @override
  void dispose() {
    _steady?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, space) => ListenableBuilder(
      listenable: widget.paper,
      builder: (context, _) {
        _useWidth(space.maxWidth);
        if (_width == 0) return const SizedBox();
        final paper = widget.paper;
        final pages = paper.pages;
        final pixels = MediaQuery.devicePixelRatioOf(context);
        final sizes = _Sizes(_width, pixels);
        final steady = _Sizes(_steadyWidth, pixels);
        // Makes only the pages that are visible, or almost.
        return ListView.builder(
          controller: _scroll,
          padding: EdgeInsets.only(bottom: sizes.margin),
          itemCount: pages.length,
          itemExtentBuilder: (i, _) => i < pages.length
              ? sizes.margin + sizes.of(pages[i]).height
              : null,
          itemBuilder: (_, i) => Padding(
            padding: EdgeInsets.only(
              top: sizes.margin,
              left: sizes.whole((sizes.width - sizes.of(pages[i]).width) / 2),
            ),
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox.fromSize(
                size: sizes.of(pages[i]),
                child: _PageView(
                  paper: paper,
                  version: paper.version,
                  page: i,
                  pixelsPerPoint: steady.scale(pages[i]) * pixels,
                  dark: widget.dark,
                  texts: widget.texts,
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// How large the pages are in a view of this width.
class _Sizes {
  _Sizes(this.width, this.pixels);

  final double width;

  /// The pixels of the screen per unit of Flutter: 2 on a Mac, often 1 elsewhere.
  final double pixels;

  /// In points, as in Typst: 72 points are 1 inch.
  static const _a4Width = 595.28, _margin = 16.0;

  /// Units of Flutter per point. An A4 page with its margins fills the view.
  late final _a4Scale = width / (_a4Width + 2 * _margin);
  late final margin = whole(_margin * _a4Scale);

  /// Smaller pages have the scale of A4, and wider pages are made to fit.
  double scale(PageSize page) => _a4Scale * min(1, _a4Width / page.width);

  /// As large as the image that `draw` in rust/src/api.rs makes. That calculates
  /// with numbers of 32 bits, which can round to another number of pixels.
  Size of(PageSize page) {
    double side(double points) {
      final length = _in32Bits(scale(page) * pixels) * _in32Bits(points);
      return max(1, _in32Bits(length).round()) / pixels;
    }

    return Size(side(page.width), side(page.height));
  }

  /// Math.fround in JavaScript.
  static double _in32Bits(double number) => (Float32List(1)..[0] = number)[0];

  /// Whole pixels, because letters are less sharp between two pixels.
  double whole(double size) => (size * pixels).round() / pixels;
}

/// One page. Lives as long as the page is visible, or almost.
class _PageView extends StatefulWidget {
  const _PageView({
    required this.paper,
    required this.version,
    required this.page,
    required this.pixelsPerPoint,
    required this.dark,
    required this.texts,
  });

  final LivePaper paper;
  final int version;
  final int page;
  final double pixelsPerPoint;
  final bool dark;
  final Texts texts;

  @override
  State<_PageView> createState() => _PageViewState();
}

class _PageViewState extends State<_PageView> {
  ui.Image? _image;

  /// Why there is no image. A function, so that the message follows the language.
  String Function(Texts texts)? _message;
  bool _drawing = false;

  /// What the image should show: a version, a size, and dark or light. A record,
  /// like a tuple in Python: two of them are equal if their values are.
  (int, double, bool) get _wanted =>
      (widget.version, widget.pixelsPerPoint, widget.dark);

  /// What the last drawing showed.
  (int, double, bool)? _drawn;

  @override
  void initState() {
    super.initState();
    _draw();
  }

  /// After an edit, a switch to dark, or when the window gets another size.
  @override
  void didUpdateWidget(_PageView old) {
    super.didUpdateWidget(old);
    _draw();
  }

  /// Draws one image at a time, so an old one can never replace a newer one.
  Future<void> _draw() async {
    if (_drawing) return;
    _drawing = true;
    while (_drawn != _wanted) {
      _drawn = _wanted;
      ui.Image? image;
      String Function(Texts texts)? message;
      try {
        final page = await widget.paper.draw(
          widget.page,
          widget.pixelsPerPoint,
          widget.dark,
        );
        // `mounted` is false when the page is out of sight. There is no page if
        // a newer version is shorter. Then the view gets that version next.
        if (mounted && page != null) image = await _toImage(page);
      } on Problem catch (problem) {
        message = (texts) => texts.problem(problem);
      } catch (_) {
        message = (texts) => texts.noImage;
      }
      if (!mounted) {
        image?.dispose();
        return;
      }
      if (image != null || message != null) {
        setState(() => _show(image, message));
      }
    }
    _drawing = false;
  }

  /// Images are not in the memory that Dart cleans up by itself.
  void _show(ui.Image? image, String Function(Texts texts)? message) {
    _image?.dispose();
    _image = image;
    _message = message;
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    // As in rust/src/dark.rs: white becomes black, and black becomes white.
    color: Color(widget.dark ? 0xFF000000 : 0xFFFFFFFF),
    child: _message == null
        ? RawImage(
            image: _image,
            fit: BoxFit.fill,
            // Never mixes pixels. A trackpad often stops between two of them.
            filterQuality: FilterQuality.none,
          )
        : Flow(
            delegate: _InSight(page: context, view: Scrollable.of(context)),
            children: [
              Text(
                _message!(widget.texts),
                style: TextStyle(
                  color: Color(widget.dark ? 0xFFFFFFFF : 0xFF000000),
                ),
              ),
            ],
          ),
  );
}

/// Puts a message at the top of the part of the page that is in sight, because a
/// page that is too large is often much higher than the window. Flutter asks for
/// the place again whenever the user scrolls.
class _InSight extends FlowDelegate {
  _InSight({required this.page, required this.view})
    : super(repaint: view.position);

  final BuildContext page;
  final ScrollableState view;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      constraints.loosen();

  @override
  void paintChildren(FlowPaintingContext context) {
    final page = this.page.findRenderObject()! as RenderBox;
    final top = page.localToGlobal(
      Offset.zero,
      ancestor: view.context.findRenderObject(),
    );
    final lowest = context.size.height - context.getChildSize(0)!.height;
    final y = min(max(0.0, -top.dy), max(0.0, lowest));
    context.paintChild(0, transform: Matrix4.translationValues(0, y, 0));
  }

  /// The size of the window or of the page may have changed.
  @override
  bool shouldRepaint(_InSight old) => true;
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
