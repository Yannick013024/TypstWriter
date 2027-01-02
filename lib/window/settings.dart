import 'package:flutter/widgets.dart';

import 'components.dart';
import 'mac.dart';
import 'texts.dart';

enum Appearance { light, dark, computer }

/// What the user chose for the window.
class WindowSettings extends ChangeNotifier {
  Texts _texts = Texts.ofComputer();
  Texts get texts => _texts;
  set texts(Texts texts) {
    _texts = texts;
    notifyListeners();
  }

  Appearance _appearance = Appearance.computer;
  Appearance get appearance => _appearance;
  set appearance(Appearance appearance) {
    _appearance = appearance;
    colourTitleBar(appearance);
    notifyListeners();
  }

  /// The accent colour of the computer, if it is known.
  Color? _accent;
  set accent(Color? accent) {
    _accent = accent;
    notifyListeners();
  }

  bool _useAccent = true;
  bool get useAccent => _useAccent;
  set useAccent(bool useAccent) {
    _useAccent = useAccent;
    notifyListeners();
  }

  /// Whether a page in the dark window has the colours that it has on paper.
  bool _realColours = false;
  bool get realColours => _realColours;
  set realColours(bool realColours) {
    _realColours = realColours;
    notifyListeners();
  }

  /// All colours of the window are made from this one.
  Color get mainColour => _useAccent ? _accent ?? ownColour : ownColour;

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
