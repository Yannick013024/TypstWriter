@Tags(['release'])
@TestOn('mac-os')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'released_app.dart';
import 'systems/desktop_system.dart';
import 'systems/macos.dart';

void main() {
  /// Gives a copy of the released app other permissions.
  Future<String> appWithPermissions(List<String> permissions) async {
    final app = await copyReleasedApp();
    final list = File('$app.plist');
    await list.writeAsString(
      '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>'
      '${permissions.map((name) => '<key>$name</key><true/>').join()}'
      '</dict></plist>',
    );
    final signed = await Process.run('codesign', [
      '--force',
      '--sign=-',
      '--entitlements=${list.path}',
      app,
    ]);
    expect(signed.exitCode, 0, reason: '${signed.stderr}');
    return app;
  }

  test('an app with network permission is found (R-016)', () async {
    final app = await appWithPermissions([
      'com.apple.security.app-sandbox',
      'com.apple.security.network.client',
    ]);

    expect(await mayUseNetwork(app), isTrue);
  });

  test('an app outside the sandbox is found (R-016)', () async {
    // Without the sandbox, an app needs no permission for the network.
    final app = await appWithPermissions([]);

    expect(await mayUseNetwork(app), isTrue);
  });

  test('the released app has no network permission (R-016)', () async {
    expect(await mayUseNetwork(DesktopSystem.current.builtApp), isFalse);
  });
}
