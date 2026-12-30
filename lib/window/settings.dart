import 'package:flutter/widgets.dart';

import 'texts.dart';

/// What the user chose for the window.
class WindowSettings extends ChangeNotifier {
  Texts _texts = Texts.ofComputer();
  Texts get texts => _texts;
  set texts(Texts texts) {
    _texts = texts;
    notifyListeners();
  }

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
