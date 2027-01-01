import '../src/rust/api.dart';
import 'settings.dart';
import 'texts.dart';

class DutchTexts implements Texts {
  const DutchTexts();

  @override
  String get language => 'Nederlands';

  @override
  String get realColours => 'Toon echte kleuren';
  @override
  String get darkMode => 'Toon in donkere modus';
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
  String get noImage => 'Deze pagina kan niet worden getoond.';
  @override
  String problem(Problem problem) {
    final values = problem.values;
    String number(int i) => grouped(values[i], '.');
    return switch (problem.kind) {
      ProblemKind.other => problem.message,
      ProblemKind.crash =>
        'Typst stopte onverwacht bij het genereren van deze tekst.',
      ProblemKind.pageTooLarge =>
        'Pagina ${values[0]} is te groot om op dit formaat te tonen: '
            '${number(1)} × ${number(2)} pixels. '
            'Het maximum is ${number(3)} in breedte en hoogte.',
      ProblemKind.noFolder => 'Deze map bestaat niet: ${values[0]}',
      ProblemKind.notAFolder => 'Dit is geen map: ${values[0]}',
      ProblemKind.notText => '${values[0]} is geen leesbare tekst (UTF-8)',
      ProblemKind.noPackages => 'TypstWriter ondersteunt nog geen packages',
      ProblemKind.linkToOutside =>
        'Deze link verwijst naar een plek buiten de projectmap.',
    };
  }

  @override
  String get notFound => 'Dit bestand bestaat niet.';
  @override
  String get notAPaper => 'Dit is geen .typ-bestand.';
}
