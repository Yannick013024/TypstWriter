import 'dart:math';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/widgets.dart';

import 'components.dart';
import 'mac_menu_bar.dart';
import 'settings.dart';

/// The accent colour in the settings of the computer. Null if there is none, or if
/// the computer cannot tell.
Future<Color?> readAccent() async {
  // Linux answers -1, -1, -1 for "none", and the package makes this yellow of it.
  const none = Color(0xFFFFFF01);
  try {
    final accent = await DynamicColorPlugin.getAccentColor();
    return accent == none ? null : accent;
  } catch (_) {
    // Also for a wrong type: a colour must never stop the app.
    return null;
  }
}

/// The accent colour at the start: what is known [now], and the same answer for
/// [later], if the computer is slow.
typedef StartAccent = ({Color? now, Future<Color?> later});

/// Waits a moment for the answer of [readAccent]. Without it, the app starts in its
/// own colour and changes right after that.
Future<StartAccent> inTime(Future<Color?> answer) async {
  const moment = Duration(milliseconds: 100);
  final now = await answer.timeout(moment, onTimeout: () => null);
  return (now: now, later: answer);
}

/// Everything around the content of the window.
class WindowApp extends StatefulWidget {
  const WindowApp({super.key, this.font, this.accent, required this.child});

  /// Without it, the window asks the computer itself.
  final StartAccent? accent;

  /// The tests use Roboto. The app itself uses the font of the computer.
  final String? font;
  final Widget child;

  @override
  State<WindowApp> createState() => _WindowAppState();
}

class _WindowAppState extends State<WindowApp> {
  final _settings = WindowSettings();
  late final AppLifecycleListener _window;

  @override
  void initState() {
    super.initState();
    _settings.accent = widget.accent?.now;
    // Not a second question: on Linux, each one can hold up the whole app.
    _useAccent(widget.accent?.later ?? readAccent());
    // The user can change the accent colour while the app is open. The first focus
    // of the window is part of the start, not a return.
    var used =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _window = AppLifecycleListener(
      onResume: () {
        if (used) _useAccent(readAccent());
        used = true;
      },
    );
  }

  Future<void> _useAccent(Future<Color?> answer) async {
    final accent = await answer;
    if (mounted) _settings.accent = accent;
  }

  @override
  void dispose() {
    _window.dispose();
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
        builder: (context) {
          final settings = WindowSettings.of(context);
          return Design(
            dark: switch (settings.appearance) {
              Appearance.light => false,
              Appearance.dark => true,
              Appearance.computer =>
                MediaQuery.platformBrightnessOf(context) == Brightness.dark,
            },
            mainColour: settings.mainColour,
            font: widget.font,
            child: _AtLeast(400, 300, child: navigator!),
          );
        },
      ),
    ),
    home: _Background(child: MacMenuBar(child: widget.child)),
    pageRouteBuilder: <T>(settings, page) => PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, _, _) => page(context),
    ),
  );
}

/// Draws [child] at this size or larger. What does not fit falls off the right
/// and the bottom. The user cannot make the window smaller than this, but Windows
/// says that a minimised window is 0 x 0, and the editor cannot draw that.
class _AtLeast extends StatelessWidget {
  const _AtLeast(this.width, this.height, {required this.child});

  final double width;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, window) {
      final size = Size(
        max(width, window.maxWidth),
        max(height, window.maxHeight),
      );
      return OverflowBox(
        alignment: Alignment.topLeft,
        maxWidth: size.width,
        maxHeight: size.height,
        child: MediaQuery(
          // The menu looks here how much room there is.
          data: MediaQuery.of(context).copyWith(size: size),
          child: SizedBox.expand(child: child),
        ),
      );
    },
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
