import 'package:flutter/widgets.dart';

import 'components.dart';
import 'settings.dart';
import 'settings_menu.dart';

/// The bar at the top of the window.
class WindowToolbar extends StatelessWidget {
  const WindowToolbar({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = WindowSettings.of(context);
    return Toolbar(
      title: 'TypstWriter',
      buttons: [
        if (WindowColours.of(context).dark)
          ColoursButton(
            name: settings.realColours
                ? settings.texts.darkMode
                : settings.texts.realColours,
            isOn: settings.realColours,
            onPressed: () => settings.realColours = !settings.realColours,
          ),
        const SettingsMenu(),
      ],
    );
  }
}
