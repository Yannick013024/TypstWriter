import 'dart:io';

/// A program that breaks R-016 on purpose, to prove that the network check
/// finds it. The address is reserved for documentation (RFC 5737), so no real
/// computer is contacted.
Future<void> main() async {
  stdout.writeln('connecting');
  while (true) {
    try {
      await Socket.connect('192.0.2.1', 80);
    } on SocketException {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
}
