import 'package:flutter/widgets.dart';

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
  String get about;
  String get aboutText;
  String get close;

  // The messages in the window.
  String get nothingIsSaved;
  String get busy;
  String get olderPage;
  String get restart;
  String hint(String hint);
  String more(int count);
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
  String get about => 'About TypstWriter';
  @override
  String get aboutText =>
      'A Typst editor for papers. Free software under the Apache 2.0 licence.';
  @override
  String get close => 'Close';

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
  String get about => 'Over TypstWriter';
  @override
  String get aboutText =>
      'Een Typst-editor voor papers. '
      'Vrije software onder de Apache 2.0-licentie.';
  @override
  String get close => 'Sluiten';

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
}
