// The SERVER build's maintenance notice, in the whole app, against fakes (fakes.dart): it shows only when a request
// failed because LCM did not answer AND the public status call confirms the server cannot reach its database (or does
// not answer); "Check again"; and it goes by itself once LCM is back. Run with the command in README.md.
//
// The status call is played by the demo build's stand-in (features/admin/data/demo_admin_api.dart): its made-up
// database can be stopped and started, and its pretend connection can be cut, which is all these tests need.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/app.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_trouble.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/maintenance_notice.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/presentation/status_screen.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';

import '../test/support/pump_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// The status call's side: a database that can be stopped and started on a clock the test moves, and a connection
/// that can be cut ([down]).
class _Lcm {
  DateTime now = noon;
  bool down = false;

  late final DemoAdminApi admin = DemoAdminApi.as(
    const DemoCaller(role: AccountRole.developer),
    clock: () => now,
    network: () => down ? const Failed(FailureReason.noConnection) : null,
  );
}

List<Override> _fakes(_Lcm lcm) => <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(FakeListings(<Listing>[lamp()])),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
      adminApiProvider.overrideWithValue(lcm.admin),
    ];

/// A request that failed with Serverpod's temporary_failure, as the outcome mapping reports it.
Future<void> _aRequestFails(WidgetTester tester) async {
  ServerTrouble.report(FailureReason.serviceDown);
  await tester.pump();
  await tester.pump();
}

Finder get _notice => find.byKey(const Key('maintenance-notice'));

void main() {
  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  testOnPhone('one failed request while the status call says all is well shows nothing', (WidgetTester tester) async {
    final _Lcm lcm = _Lcm();
    await pumpApp(tester, overrides: _fakes(lcm));
    expect(find.text('Desk lamp'), findsWidgets);
    expect(_notice, findsNothing, reason: 'the server build asks nothing until a request fails');
    await _aRequestFails(tester);
    expect(_notice, findsNothing);
  });

  testOnPhone('a failed request while the database is stopped shows the notice; Check again clears it once it runs', (
    WidgetTester tester,
  ) async {
    final _Lcm lcm = _Lcm();
    await lcm.admin.stopDatabase(demoDatabaseName);
    await pumpApp(tester, overrides: _fakes(lcm));
    expect(_notice, findsNothing, reason: 'nothing has failed yet');

    await _aRequestFails(tester);
    expect(_notice, findsOneWidget);
    expect(find.text(maintenanceWords), findsOneWidget);

    await tester.tap(find.byKey(const Key('maintenance-check-again')));
    await tester.pump();
    expect(_notice, findsOneWidget, reason: 'still stopped');

    lcm.now = lcm.now.add(demoStopTakes); // stopped now, so it can be started
    expect((await lcm.admin.startDatabase(demoStartPassphrase)).valueOrNull, 'starting');
    lcm.now = lcm.now.add(demoStartTakes);
    await tester.tap(find.byKey(const Key('maintenance-check-again')));
    await tester.pump();
    expect(_notice, findsNothing);
  });

  testOnPhone('a server that does not answer shows it too, and it goes by itself when the server is back', (
    WidgetTester tester,
  ) async {
    final _Lcm lcm = _Lcm();
    await pumpApp(tester, overrides: _fakes(lcm));
    lcm.down = true;
    await _aRequestFails(tester);
    expect(_notice, findsOneWidget);
    // The status call itself got no answer: the phone may be offline, so it does not say "maintenance".
    expect(find.text(unreachableWords), findsOneWidget);
    expect(find.text(maintenanceWords), findsNothing);

    lcm.down = false;
    await tester.pump(maintenanceRecheckEvery);
    await tester.pump();
    expect(_notice, findsNothing);
  });

  test('the question to the status call: fine, paused when the server says its database is down, unreachable when '
      'the call cannot be made', () async {
    final _Lcm lcm = _Lcm();
    expect(await lcmReach(lcm.admin), LcmReach.fine);
    await lcm.admin.stopDatabase(demoDatabaseName);
    expect(await lcmReach(lcm.admin), LcmReach.paused, reason: 'the server answers, and its database is stopping');
    lcm.down = true;
    expect(await lcmReach(lcm.admin), LcmReach.unreachable);
  });

  testOnPhone('"Status page" opens the public status page', (WidgetTester tester) async {
    final _Lcm lcm = _Lcm();
    await lcm.admin.stopDatabase(demoDatabaseName);
    await pumpApp(tester, overrides: _fakes(lcm));
    await _aRequestFails(tester);
    await tester.tap(find.byKey(const Key('maintenance-status')));
    await tester.pumpAndSettle();
    expect(find.byType(StatusScreen), findsOneWidget);
    expect(RoutePaths.status, '/status');
  });
}
