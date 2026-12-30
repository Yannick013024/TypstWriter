import 'package:flutter/widgets.dart';

import 'components.dart';

/// Everything around the content of the window.
class WindowApp extends StatelessWidget {
  const WindowApp({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'TypstWriter',
    color: const Color(0xFFFFFFFF),
    debugShowCheckedModeBanner: false,
    builder: (context, navigator) => Design(child: navigator!),
    home: ColoredBox(color: const Color(0xFFFFFFFF), child: child),
    pageRouteBuilder: <T>(settings, page) => PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, _, _) => page(context),
    ),
  );
}
