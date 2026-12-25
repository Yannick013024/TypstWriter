import 'dart:io';

/// Leaves out the addresses that stand for this computer itself. Anything that is
/// not an address, such as a name lookup, stays in.
Set<String> otherComputers(Iterable<String> addresses) => {
  for (final address in addresses)
    if (!_isThisComputer(address)) address,
};

bool _isThisComputer(String address) {
  // An IPv4 address can also be written as an IPv6 address.
  final shortest = address.replaceFirst('::ffff:', '');
  return InternetAddress.tryParse(shortest)?.isLoopback ?? false;
}
