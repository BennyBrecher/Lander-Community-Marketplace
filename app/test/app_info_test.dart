// Fails if lib/core/app_info.dart and pubspec.yaml disagree about the version, so the About row never lies.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/app_info.dart';

void main() {
  test('app_info.dart carries the version written in pubspec.yaml', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    final RegExpMatch? m = RegExp(r'^version:\s*([0-9.]+)\+(\d+)\s*$', multiLine: true).firstMatch(pubspec);
    expect(m, isNotNull, reason: 'pubspec.yaml has a "version: x.y.z+n" line');
    expect(appVersion, m!.group(1));
    expect(appBuildNumber, int.parse(m.group(2)!));
    expect(appVersionLabel, '${m.group(1)} (${m.group(2)})');
  });
}
