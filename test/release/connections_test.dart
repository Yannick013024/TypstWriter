import 'package:flutter_test/flutter_test.dart';

import 'other_computers.dart';
import 'systems/linux.dart';
import 'systems/macos.dart';
import 'systems/windows.dart';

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

    expect(otherComputers(remoteAddressesInLsof(output)), {'2001:db8::1'});
  });

  test('Linux: each attempt to reach another computer counts (R-016)', () {
    const trace = '''
4242 connect(3, {sa_family=AF_UNIX, sun_path=@"/tmp/.X11-unix/X99"}, 20) = 0
4242 connect(5, {sa_family=AF_INET, sin_port=htons(8181), sin_addr=inet_addr("127.0.0.1")}, 16) = 0
4243 connect(6, {sa_family=AF_INET6, sin6_port=htons(8181), sin6_flowinfo=htonl(0), inet_pton(AF_INET6, "::1", &sin6_addr), sin6_scope_id=0}, 28) = 0
4243 connect(7, {sa_family=AF_INET, sin_port=htons(80), sin_addr=inet_addr("192.0.2.1")}, 16) = -1 EINPROGRESS (Operation now in progress)
4244 connect(8, {sa_family=AF_INET6, sin6_port=htons(443), sin6_flowinfo=htonl(0), inet_pton(AF_INET6, "2001:db8::1", &sin6_addr), sin6_scope_id=0}, 28) = -1 ENETUNREACH (Network is unreachable)
4244 sendto(9, "hello", 5, 0, {sa_family=AF_INET, sin_port=htons(9), sin_addr=inet_addr("192.0.2.2")}, 16) = 5
''';

    expect(otherComputers(remoteAddressesInTrace(trace)), {
      '192.0.2.1',
      '2001:db8::1',
      '192.0.2.2',
    });
  });

  test('Linux: looking up a name on the internet counts (R-016)', () {
    // The computer's own name service passes the question on to the internet.
    const trace =
        '4242 connect(5, {sa_family=AF_INET, sin_port=htons(53), '
        'sin_addr=inet_addr("127.0.0.53")}, 16) = 0\n';

    expect(otherComputers(remoteAddressesInTrace(trace)), {
      '127.0.0.53, to look up a name',
    });
  });

  test('Windows: only connections of this program count (R-016)', () {
    const output = '''

Active Connections

  Proto  Local Address          Foreign Address        State           PID
  TCP    0.0.0.0:135            0.0.0.0:0              LISTENING       4242
  TCP    10.1.0.4:50000         192.0.2.1:80           SYN_SENT        4242
  TCP    10.1.0.4:50001         192.0.2.2:443          ESTABLISHED     42
  TCP    127.0.0.1:50002        127.0.0.1:8181         ESTABLISHED     4242
  TCP    [::]:135               [::]:0                 LISTENING       4242
  TCP    [2001:db8::5]:50003    [2001:db8::1]:443      ESTABLISHED     4242
  UDP    0.0.0.0:5353           *:*                                    4242
''';

    expect(otherComputers(remoteAddressesInNetstat(output, 4242)), {
      '192.0.2.1',
      '2001:db8::1',
    });
  });

  test('this computer in its longer IPv6 form does not count (R-016)', () {
    expect(otherComputers(['::ffff:127.0.0.1', '::ffff:192.0.2.1']), {
      '::ffff:192.0.2.1',
    });
  });
}
