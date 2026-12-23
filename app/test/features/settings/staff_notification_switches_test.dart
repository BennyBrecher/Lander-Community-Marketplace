// A college staff account is told nothing in the app (every notice is about a student's own listing, service,
// request, chat, meal or rating), so its Settings page has no notification switches (2026-12-20). Students and
// developers keep every switch they had.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

Future<int> switchesFor(WidgetTester tester, String accountId) async {
  await pumpApp(tester, sessionId: accountId, clock: () => dashNow);
  await openAddress(tester, RoutePaths.settings);
  return <Finder>[
    for (final NotificationKind kind in NotificationKind.values) find.byKey(Key('settings-notify-${kind.name}')),
  ].where((Finder f) => f.evaluate().isNotEmpty).length;
}

void main() {
  testOnPhone('college staff: no notification switches', (WidgetTester tester) async {
    expect(await switchesFor(tester, demoStaffId), 0);
    expect(find.text('Notifications'), findsNothing);
  });

  testOnPhone('a student: every switch', (WidgetTester tester) async {
    expect(await switchesFor(tester, demoStudentId), NotificationKind.values.length);
  });

  testOnPhone('a developer: every switch', (WidgetTester tester) async {
    expect(await switchesFor(tester, demoDeveloperId), NotificationKind.values.length);
  });
}
