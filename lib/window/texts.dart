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

  String get nothingIsSaved;
}

class EnglishTexts implements Texts {
  const EnglishTexts();

  @override
  String get nothingIsSaved =>
      'Nothing is saved. Copy your text before you close TypstWriter.';
}

class DutchTexts implements Texts {
  const DutchTexts();

  @override
  String get nothingIsSaved =>
      'Er wordt niets opgeslagen. '
      'Kopieer je tekst voordat je TypstWriter sluit.';
}
