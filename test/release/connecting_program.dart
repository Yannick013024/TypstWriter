import 'dart:io';

/// A program that connects on purpose, to prove that the network check finds
/// it. It connects to a port that the test opens on this computer, and keeps
/// that connection open. That also works without a network, and contacts nobody.
Future<void> main(List<String> arguments) async {
  final socket = await Socket.connect(
    InternetAddress.loopbackIPv4,
    int.parse(arguments.single),
  );
  stdout.writeln('connected');
  await socket.drain<void>();
}
