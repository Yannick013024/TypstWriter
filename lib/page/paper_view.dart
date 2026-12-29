import 'package:flutter/widgets.dart';

import 'live_paper.dart';

/// Shows the pages of a paper below each other.
class PaperView extends StatelessWidget {
  const PaperView({super.key, required this.paper});

  final LivePaper paper;

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
