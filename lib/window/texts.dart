import 'package:flutter/widgets.dart';

import 'settings.dart';

/// Every text of the window in one language. The compiler reports a text that
/// is missing in one of the classes, as with an interface in Java.
abstract interface class Texts {
  /// The language of the computer: Dutch, or else English.
  static Texts ofComputer() {
    final languages = WidgetsBinding.instance.platformDispatcher.locales;
    return languages.firstOrNull?.languageCode == 'nl'
        ? const DutchTexts()
        : const EnglishTexts();
  }

  /// Every language, in the order of the menu.
  static const all = [EnglishTexts(), DutchTexts()];

  /// The name of the language, in that language.
  String get language;

  // The toolbar and its menu.
  String get settings;
  String get languages;
  String get appearance;
  String appearanceName(Appearance appearance);
  String get computerAccent;
  String get about;
  String get aboutText;
  String get close;

  // The menu bar of the Mac.
  String get hideApp;
  String get hideOthers;
  String get showAll;
  String get quit;
  String get edit;
  String get undo;
  String get redo;
  String get cut;
  String get copy;
  String get paste;
  String get selectAll;
  String get window;
  String get minimise;
  String get zoom;

  // The messages in the window.
  String get nothingIsSaved;
  String get busy;
  String get olderPage;
  String get restart;
  String hint(String hint);
  String more(int count);

  // The messages when no paper can be opened.
  String get unreadableFolder;
  String get noPaper;
  String severalPapers(String names);
  String get notFound;
  String get notAPaper;
}

class EnglishTexts implements Texts {
  const EnglishTexts();

  @override
  String get language => 'English';

  @override
  String get settings => 'Settings';
  @override
  String get languages => 'Language';
  @override
  String get appearance => 'Appearance';
  @override
  String appearanceName(Appearance appearance) => switch (appearance) {
    Appearance.light => 'Light',
    Appearance.dark => 'Dark',
    Appearance.computer => 'Follow system settings',
  };
  @override
  String get computerAccent => "Computer's accent colour";
  @override
  String get about => 'About TypstWriter';
  @override
  String get aboutText =>
      'A Typst editor for papers. Free software under the Apache 2.0 licence.';
  @override
  String get close => 'Close';

  @override
  String get hideApp => 'Hide TypstWriter';
  @override
  String get hideOthers => 'Hide Others';
  @override
  String get showAll => 'Show All';
  @override
  String get quit => 'Quit TypstWriter';
  @override
  String get edit => 'Edit';
  @override
  String get undo => 'Undo';
  @override
  String get redo => 'Redo';
  @override
  String get cut => 'Cut';
  @override
  String get copy => 'Copy';
  @override
  String get paste => 'Paste';
  @override
  String get selectAll => 'Select All';
  @override
  String get window => 'Window';
  @override
  String get minimise => 'Minimise';
  @override
  String get zoom => 'Zoom';

  @override
  String get nothingIsSaved =>
      'Nothing is saved. Copy your text before you close TypstWriter.';
  @override
  String get busy => 'Typst has been busy for more than 10 seconds.';
  @override
  String get olderPage => 'The page shows an older version.';
  @override
  String get restart =>
      'If this does not stop, copy your text and restart TypstWriter.';
  @override
  String hint(String hint) => 'Hint: $hint';
  @override
  String more(int count) => 'and $count more';

  @override
  String get unreadableFolder => 'This folder cannot be read.';
  @override
  String get noPaper => 'This folder has no .typ file.';
  @override
  String severalPapers(String names) =>
      'This folder has no main.typ, but several other .typ files: $names. '
      'Start TypstWriter with the path of one of them.';
  @override
  String get notFound => 'This folder or file does not exist.';
  @override
  String get notAPaper => 'This is not a folder or a .typ file.';
}

class DutchTexts implements Texts {
  const DutchTexts();

  @override
  String get language => 'Nederlands';

  @override
  String get settings => 'Instellingen';
  @override
  String get languages => 'Taal';
  @override
  String get appearance => 'Weergave';
  @override
  String appearanceName(Appearance appearance) => switch (appearance) {
    Appearance.light => 'Licht',
    Appearance.dark => 'Donker',
    Appearance.computer => 'Volg systeeminstellingen',
  };
  @override
  String get computerAccent => 'Accentkleur van de computer';
  @override
  String get about => 'Over TypstWriter';
  @override
  String get aboutText =>
      'Een Typst-editor voor papers. '
      'Vrije software onder de Apache 2.0-licentie.';
  @override
  String get close => 'Sluiten';

  @override
  String get hideApp => 'Verberg TypstWriter';
  @override
  String get hideOthers => 'Verberg andere';
  @override
  String get showAll => 'Toon alles';
  @override
  String get quit => 'Stop TypstWriter';
  @override
  String get edit => 'Wijzig';
  @override
  String get undo => 'Herstel';
  @override
  String get redo => 'Opnieuw';
  @override
  String get cut => 'Knip';
  @override
  String get copy => 'Kopieer';
  @override
  String get paste => 'Plak';
  @override
  String get selectAll => 'Selecteer alles';
  @override
  String get window => 'Venster';
  @override
  String get minimise => 'Minimaliseer';
  @override
  String get zoom => 'Zoom';

  @override
  String get nothingIsSaved =>
      'Er wordt niets opgeslagen. '
      'Kopieer je tekst voordat je TypstWriter sluit.';
  @override
  String get busy => 'Typst is al meer dan 10 seconden bezig.';
  @override
  String get olderPage => 'De pagina toont een oudere versie.';
  @override
  String get restart =>
      'Als dit niet stopt, kopieer dan je tekst en start TypstWriter opnieuw.';
  @override
  String hint(String hint) => 'Tip: $hint';
  @override
  String more(int count) => 'en nog $count';

  @override
  String get unreadableFolder => 'Deze map kan niet worden gelezen.';
  @override
  String get noPaper => 'Deze map heeft geen .typ-bestand.';
  @override
  String severalPapers(String names) =>
      'Deze map heeft geen main.typ, maar wel meerdere andere '
      '.typ-bestanden: $names. '
      'Start TypstWriter met het pad van een van die bestanden.';
  @override
  String get notFound => 'Deze map of dit bestand bestaat niet.';
  @override
  String get notAPaper => 'Dit is geen map of .typ-bestand.';
}
