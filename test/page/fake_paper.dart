import 'dart:async';

import 'package:typst_writer/src/rust/api.dart';

const a4 = PageSize(width: 595.28, height: 841.89);

/// Stands in for the Rust part, which a plain `flutter test` cannot find. The
/// test decides when each answer comes. A `Completer` is a promise together
/// with its `resolve` and `reject` in JavaScript.
class FakePaper implements Paper {
  final compiling = <({String text, Completer<Compiled> answer})>[];

  /// The texts that were given to Typst, in this order.
  List<String> get texts => [for (final call in compiling) call.text];

  @override
  Future<Compiled> compile({required String text}) {
    final answer = Completer<Compiled>();
    compiling.add((text: text, answer: answer));
    return answer.future;
  }

  /// Every request to draw a page, in this order.
  final drawing =
      <
        ({
          int page,
          double pixelsPerPoint,
          bool dark,
          Completer<PageImage?> answer,
        })
      >[];

  /// The numbers of the pages in [drawing]. The first page is 0.
  List<int> get drawn => [for (final call in drawing) call.page];

  @override
  Future<PageImage?> draw({
    required int page,
    required double pixelsPerPoint,
    required bool dark,
  }) {
    final answer = Completer<PageImage?>();
    drawing.add((
      page: page,
      pixelsPerPoint: pixelsPerPoint,
      dark: dark,
      answer: answer,
    ));
    return answer.future;
  }

  @override
  Future<String> text() async => '';

  @override
  void dispose() {}

  @override
  bool get isDisposed => false;
}

/// The answer of Typst with these pages, or with an error message.
Compiled compiled(List<PageSize> pages, {String? error}) =>
    Compiled(pages: pages, problems: [if (error != null) typstSays(error)]);

/// A message in the words of Typst itself.
Problem typstSays(String message, {List<String> hints = const []}) => Problem(
  kind: ProblemKind.other,
  message: message,
  values: const [],
  hints: hints,
);
