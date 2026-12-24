import 'dart:io';

/// A program that looks like an app that starts, but breaks one second after
/// its first frame, to prove that the start check finds it.
Future<void> main(List<String> arguments) async {
  stdout.writeln('TypstWriter: first frame shown');
  await Future<void>.delayed(const Duration(seconds: 1));
  switch (arguments.single) {
    case 'quit':
      exit(1);
    case 'report an error':
      stdout.writeln('TypstWriter: error: something went wrong');
      await Future<void>.delayed(const Duration(minutes: 1));
  }
}
