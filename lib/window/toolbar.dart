import 'package:flutter/widgets.dart';

import 'components.dart';
import 'settings_menu.dart';

/// The bar at the top of the window.
class WindowToolbar extends StatelessWidget {
  const WindowToolbar({super.key});

  @override
  Widget build(BuildContext context) =>
      const Toolbar(title: 'TypstWriter', buttons: [SettingsMenu()]);
}
