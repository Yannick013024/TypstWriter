import 'package:flutter/widgets.dart';

import '../src/rust/api.dart';
import 'dutch.dart';
import 'english.dart';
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
  String get realColours;
  String get darkMode;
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

  /// In the place of a page that cannot be drawn.
  String get noImage;

  /// What is wrong: a sentence of the app, or else what Typst itself says.
  String problem(Problem problem);

  // The messages when no paper can be opened.
  String get notFound;
  String get notAPaper;
}

/// Writes 200000 as 200,000 or 200.000.
String grouped(String number, String separator) => number.replaceAllMapped(
  // The places with a digit before them, and groups of three digits after them.
  RegExp(r'(?<=\d)(?=(\d{3})+$)'),
  (_) => separator,
);
