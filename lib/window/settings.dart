import 'package:flutter/widgets.dart';

import 'texts.dart';

/// What the user chose for the window.
class WindowSettings extends ChangeNotifier {
  final Texts texts = Texts.ofComputer();

  /// The settings of this window. [context] is built again after a change, as
  /// with useContext in React.
  static WindowSettings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsScope>()!.notifier!;
}

/// Gives the settings to every widget in it.
class SettingsScope extends InheritedNotifier<WindowSettings> {
  const SettingsScope({
    super.key,
    required WindowSettings settings,
    required super.child,
  }) : super(notifier: settings);
}
