import 'dart:io';

/// Leaves out the addresses that stand for this computer itself. Anything that is
/// not an address, such as a name lookup, stays in.
Set<String> otherComputers(Iterable<String> addresses) => {
  for (final address in addresses)
    if (!(InternetAddress.tryParse(address)?.isLoopback ?? false)) address,
};
