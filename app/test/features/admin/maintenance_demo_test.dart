// The DEMO build's maintenance notice, in the whole app: stopping the practice dashboard's made-up database shows the
// notice across the top of the practice app, and starting it again clears it (app.dart wires the notice to the demo
// stand-in, features/admin/data/demo_admin_api.dart).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/app.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/widgets/maintenance_notice.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';

import '../../support/pump_app.dart';

void main() {
  testOnPhone('stopping the made-up database shows the notice; starting it clears it', (WidgetTester tester) async {
    DateTime now = appTestNow;
    // The stand-in, asked by a developer (only a developer may stop the database), on a clock the test moves.
    final DemoAdminApi admin = DemoAdminApi.as(const DemoCaller(role: AccountRole.developer), clock: () => now);
    await pumpApp(tester, signedIn: true, overrides: [demoAdminApiProvider.overrideWithValue(admin)]);
    await tester.pump();
    final Finder notice = find.byKey(const Key('maintenance-notice'));
    expect(notice, findsNothing, reason: 'the made-up database is running');

    expect((await admin.stopDatabase(demoDatabaseName)).valueOrNull, 'stopping');
    await tester.pump();
    await tester.pump();
    expect(notice, findsOneWidget);
    expect(find.text(maintenanceWords), findsOneWidget);
    // The app is still there under it.
    expect(find.byKey(const Key('shell-tab-bar')), findsOneWidget);

    now = now.add(const Duration(minutes: 1));
    await tester.tap(find.byKey(const Key('maintenance-check-again')));
    await tester.pump();
    expect(notice, findsOneWidget, reason: 'stopped');

    expect((await admin.startDatabase(demoStartPassphrase)).valueOrNull, 'starting');
    await tester.pump();
    await tester.pump();
    expect(notice, findsOneWidget, reason: 'still starting');

    // A few seconds later it is up, and the next gentle check clears the notice by itself.
    now = now.add(demoStartTakes);
    await tester.pump(maintenanceRecheckEvery);
    await tester.pump();
    expect(notice, findsNothing);
  });

  test('the question to the made-up status call: paused while the made-up database is down; the pretend connection '
      'being cut is neither maintenance nor "cannot reach LCM"', () async {
    Failed? cut;
    final DemoAdminApi admin = DemoAdminApi.as(
      const DemoCaller(role: AccountRole.developer),
      clock: () => appTestNow,
      network: () => cut,
    );
    expect(await lcmReach(admin), LcmReach.fine);
    await admin.stopDatabase(demoDatabaseName);
    expect(await lcmReach(admin), LcmReach.paused);
    // Settings, Demo controls, Connection: that pretend failure has sentences of its own on each page.
    cut = const Failed(FailureReason.noConnection);
    expect(await lcmReach(admin), LcmReach.fine);
  });

  testOnPhone('a database stopped before signing in shows the notice as soon as someone signs in', (
    WidgetTester tester,
  ) async {
    final DemoAdminApi admin =
        DemoAdminApi.as(const DemoCaller(role: AccountRole.developer), clock: () => appTestNow);
    await admin.stopDatabase(demoDatabaseName);
    await pumpApp(tester, signedIn: true, overrides: [demoAdminApiProvider.overrideWithValue(admin)]);
    await tester.pump();
    expect(find.byKey(const Key('maintenance-notice')), findsOneWidget);
  });
}
