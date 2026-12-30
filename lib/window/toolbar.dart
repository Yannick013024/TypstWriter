import 'package:flutter/widgets.dart';

import 'components.dart';
import 'settings.dart';
import 'texts.dart';

/// The bar at the top of the window, with the menu of the settings.
class WindowToolbar extends StatelessWidget {
  const WindowToolbar({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = WindowSettings.of(context);
    final texts = settings.texts;
    return Toolbar(
      title: 'TypstWriter',
      buttons: [
        SettingsButton(
          name: texts.settings,
          menu: [
            MenuSection(
              heading: texts.languages,
              items: [
                for (final language in Texts.all)
                  MenuItem(
                    language.language,
                    () => settings.texts = language,
                    checked: language == texts,
                  ),
              ],
            ),
            MenuSection(
              heading: texts.appearance,
              items: [
                for (final appearance in Appearance.values)
                  MenuItem(
                    texts.appearanceName(appearance),
                    () => settings.appearance = appearance,
                    checked: appearance == settings.appearance,
                  ),
              ],
            ),
            // On its own, because it does not belong to the choice above it.
            MenuSection(
              items: [
                MenuItem(
                  texts.computerAccent,
                  () => settings.useAccent = !settings.useAccent,
                  checked: settings.useAccent,
                ),
              ],
            ),
            MenuSection(
              items: [MenuItem(texts.about, () => showAbout(context))],
            ),
          ],
        ),
      ],
    );
  }
}

void showAbout(BuildContext context) {
  final texts = WindowSettings.of(context).texts;
  showMessage(
    context,
    title: texts.about,
    text: texts.aboutText,
    close: texts.close,
  );
}
