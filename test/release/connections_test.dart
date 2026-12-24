import 'package:flutter_test/flutter_test.dart';

import 'systems/macos.dart';

/// Reads examples of what each system prints, so that the part for one system
/// is also tested on the other two.
void main() {
  test('macOS: connections inside the computer do not count (R-016)', () {
    const output =
        'p4242\n'
        'f12\n'
        'n127.0.0.1:50000->127.0.0.1:8181\n'
        'f13\n'
        'n[::1]:50001->[::1]:8181\n'
        'f14\n'
        'n*:5353\n'
        'f15\n'
        'n[2001:db8::5]:50002->[2001:db8::1]:443\n';

    expect(remoteAddressesInLsof(output), {'2001:db8::1'});
  });
}
