import 'package:flutter/widgets.dart';

import 'src/rust/api.dart';
import 'src/rust/frb_generated.dart';

Future<void> main() async {
  await RustLib.init();
  await showPageCount('Hello from Typst');
}

/// Lets Typst compile [line] and shows the result in the window.
Future<void> showPageCount(String line) async {
  final pages = await pageCount(source: line);
  runApp(PageCountApp(line: line, pages: pages));
}

/// Shows that Dart, the bridge and Typst work together. Feature 4 replaces it.
class PageCountApp extends StatelessWidget {
  const PageCountApp({super.key, required this.line, required this.pages});

  final String line;
  final int pages;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFFFFFFFF),
        child: Center(
          child: Text(
            '"$line" fills $pages ${pages == 1 ? 'page' : 'pages'}',
            style: const TextStyle(color: Color(0xFF000000), fontSize: 20),
          ),
        ),
      ),
    );
  }
}
