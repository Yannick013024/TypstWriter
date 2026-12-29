import 'package:flutter/widgets.dart';

import '../src/rust/api.dart';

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
  @override
  Widget build(BuildContext context) => const SizedBox();
}
