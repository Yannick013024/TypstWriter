import 'package:flutter/widgets.dart';

import 'components.dart';
import 'settings.dart';

/// Everything around the content of the window.
class WindowApp extends StatefulWidget {
  const WindowApp({super.key, this.font, required this.child});

  /// The tests use Roboto. The app itself uses the font of the computer.
  final String? font;
  final Widget child;

  @override
  State<WindowApp> createState() => _WindowAppState();
}

class _WindowAppState extends State<WindowApp> {
  final _settings = WindowSettings();

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'TypstWriter',
    color: const Color(0xFFFFFFFF),
    debugShowCheckedModeBanner: false,
    builder: (context, navigator) => SettingsScope(
      settings: _settings,
      child: Builder(
        builder: (context) => Design(
          dark: switch (WindowSettings.of(context).appearance) {
            Appearance.light => false,
            Appearance.dark => true,
            Appearance.computer =>
              MediaQuery.platformBrightnessOf(context) == Brightness.dark,
          },
          font: widget.font,
          child: navigator!,
        ),
      ),
    ),
    home: _Background(child: widget.child),
    pageRouteBuilder: <T>(settings, page) => PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, _, _) => page(context),
    ),
  );
}

class _Background extends StatelessWidget {
  const _Background({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colours = WindowColours.of(context);
    return ColoredBox(
      color: colours.background,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: colours.text, fontSize: 13),
        child: child,
      ),
    );
  }
}
