import '../src/rust/api.dart';
import 'settings.dart';
import 'texts.dart';

class EnglishTexts implements Texts {
  const EnglishTexts();

  @override
  String get language => 'English';

  @override
  String get realColours => 'Show real colours';
  @override
  String get darkMode => 'Show in dark mode';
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
  String get noImage => 'This page cannot be shown.';
  @override
  String problem(Problem problem) {
    final values = problem.values;
    String number(int i) => grouped(values[i], ',');
    return switch (problem.kind) {
      ProblemKind.other => problem.message,
      ProblemKind.crash => 'Typst stopped unexpectedly on this text.',
      ProblemKind.pageTooLarge =>
        'Page ${values[0]} is too large to show at this size: '
            '${number(1)} × ${number(2)} pixels. '
            'The maximum is ${number(3)} in width and height.',
      ProblemKind.noFolder => 'This folder does not exist: ${values[0]}',
      ProblemKind.notAFolder => 'This is not a folder: ${values[0]}',
      ProblemKind.notText => '${values[0]} is not readable text (UTF-8)',
      ProblemKind.noPackages => 'TypstWriter does not support packages yet',
      ProblemKind.linkToOutside =>
        'This link points to a place outside the project folder.',
    };
  }

  @override
  String get notFound => 'This file does not exist.';
  @override
  String get notAPaper => 'This is not a .typ file.';
}
