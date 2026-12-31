import 'dart:async';

import 'start_test.dart' as start;

/// Flutter calls this instead of the test in this folder. The function that it
/// gives first makes Flutter ready for the test, and then runs the test. The real
/// program has no such help, so this leaves that function out.
Future<void> testExecutable(FutureOr<void> Function() _) async => start.main();
