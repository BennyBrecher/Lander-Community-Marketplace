// Widget tests of the developer and staff dashboards and the public status page, driven the way a person would on a
// phone, against the demo build's in-memory stand-in (features/admin/data/demo_admin_api.dart). No server is
// involved. One test checks where the desktop layout takes over; that layout's own tests are in
// dashboard_desktop_test.dart.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/admin_words.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/admin/presentation/dashboard_system.dart';
import 'package:lcm/features/admin/presentation/status_screen.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';

import '../../support/developer_entry.dart';
import '../../support/pump_app.dart';

/// The moment every test here starts at. A test that needs time to pass moves [now] and hands `() => now` to pumpApp.
late DateTime now;

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Finder pageScroll(Type page) => find.descendant(of: find.byType(page), matching: find.byType(Scrollable)).first;

/// Scrolls [page] until [target] is on the screen, clear of the glass header at the top and of the bottom edge.
Future<void> scrollTo(WidgetTester tester, Finder target, {Type page = DashboardScreen}) async {
  await tester.scrollUntilVisible(target, 200, scrollable: pageScroll(page));
  await tester.pumpAndSettle();
  // A strip across the top takes the top of the screen, and the header sits under it: the maintenance notice (while
  // the database is stopped), and on the dashboards the strip that says this is a practice copy.
  final List<double> strips = <double>[
    for (final String strip in <String>['maintenance-notice', 'dash-practice-strip'])
      if (find.byKey(Key(strip)).evaluate().isNotEmpty) tester.getRect(find.byKey(Key(strip))).bottom,
  ];
  final double headerTop = strips.isEmpty ? phoneSafeTop : strips.reduce((double a, double b) => a > b ? a : b);
  final double headerBottom = headerTop + 52 + 16;
  final double floor = tester.view.physicalSize.height / tester.view.devicePixelRatio - phoneSafeBottom - 24;
  final Rect rect = tester.getRect(target);
  double nudge = 0;
  if (rect.bottom > floor) nudge = floor - rect.bottom - 24;
  if (rect.top < headerBottom) nudge = headerBottom - rect.top + 24;
  if (nudge != 0) {
    await tester.drag(pageScroll(page), Offset(0, nudge), warnIfMissed: false);
    await tester.pumpAndSettle();
  }
}

/// Scrolls to the thing with [key] and taps it.
Future<void> scrollAndTap(WidgetTester tester, String key, {Type page = DashboardScreen}) async {
  await scrollTo(tester, find.byKey(Key(key)), page: page);
  await tapKey(tester, key);
}

/// Signs in as the demo developer and opens the developer dashboard from Account's row (developer_entry.dart).
/// [byAddress] types its address instead: for a test whose "server" refuses, so Account shows no row.
Future<void> openDeveloperDashboard(
  WidgetTester tester, {
  List<Object> overrides = const <Object>[],
  bool byAddress = false,
}) async {
  await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now, overrides: overrides.cast());
  await (byAddress ? openDeveloperByAddress(tester) : openDeveloperEntry(tester));
  expect(titlePill('Developer dashboard'), findsOneWidget);
}

/// Shows one section of the developer dashboard (a phone shows one at a time). The strip of sections is at the top
/// of the page, so the page goes back to its top first.
Future<void> openSection(WidgetTester tester, DashSection section) async {
  await tester.drag(pageScroll(DashboardScreen), const Offset(0, 20000), warnIfMissed: false);
  await tester.pumpAndSettle();
  await scrollAndTap(tester, 'dash-section-${section.name}');
}

/// Goes to [location] the way a typed address would.
Future<void> goTo(WidgetTester tester, String location) async {
  containerOf(tester).read(appRouterProvider).go(location);
  await tester.pumpAndSettle();
}

DemoAdminApi demoApi(WidgetTester tester) => containerOf(tester).read(demoAdminApiProvider);

bool buttonIsOn(WidgetTester tester, String key) => tester.widget<MainButton>(find.byKey(Key(key))).onPressed != null;

String chipWords(WidgetTester tester, String key) => tester.widget<DashChip>(find.byKey(Key(key))).words;

String? textOf(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data;

/// The word on the chip of one row of the status page ("Answering").
String statusWords(WidgetTester tester, String key) =>
    tester.widget<DashChip>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(DashChip))).words;

/// What is typed in the box with [key].
String typedIn(WidgetTester tester, String key) => tester
    .widget<EditableText>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(EditableText)))
    .controller
    .text;

/// Lets a toast leave (it stays four seconds), so it is not in the way of the next tap.
Future<void> toastGone(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => now = DateTime(2026, 12, 2, 12));

  testOnPhone('the developer dashboard: a strip of sections, and each one shows its cards', (
    WidgetTester tester,
  ) async {
    await openDeveloperDashboard(tester);
    // Who is looking, in words (SRS 4.1.4).
    expect(
      find.descendant(of: find.byKey(const Key('dash-context')), matching: find.text('Developer · All colleges')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('dash-sections')), findsOneWidget);
    for (final DashSection s in DashSection.values) {
      expect(find.byKey(Key('dash-section-${s.name}')), findsOneWidget, reason: s.label);
    }

    // Health is the section the page opens on.
    expect(find.byKey(const Key('dash-health')), findsOneWidget);
    expect(find.text('Up to date (4f1c2a9)'), findsOneWidget);
    expect(find.text('Answering in 4 ms'), findsOneWidget);
    expect(find.text('Runs out in 88 days (${unbroken('28 Feb 2027, 12:00 PM')})'), findsOneWidget);
    expect(find.byKey(const Key('dash-database')), findsNothing, reason: 'one section at a time on a phone');

    await openSection(tester, DashSection.aws);
    for (final String card in <String>['database', 'email', 'machine', 'alarms', 'storage', 'cost']) {
      expect(find.byKey(Key('dash-$card')), findsOneWidget, reason: card);
    }
    expect(find.byKey(const Key('dash-health')), findsNothing);
    expect(chipWords(tester, 'dash-database-status'), 'Available');
    expect(find.text('17.2 GB free of 20 GB'), findsOneWidget);
    expect(find.text('Sandbox: mail reaches confirmed addresses only.'), findsOneWidget);
    expect(find.text('2.1 %'), findsOneWidget, reason: 'the bounce rate, a fraction said as a percent');
    expect(find.text('In alarm'), findsOneWidget);
    expect(find.text('48.3 MB'), findsOneWidget);

    await openSection(tester, DashSection.colleges);
    expect(find.byKey(const Key('dash-college-lander')), findsOneWidget);
    expect(find.byKey(const Key('dash-college-sample')), findsOneWidget);
    expect(textOf(tester, 'dash-figures-college'), 'Lander College');
    expect(tester.widget<DashBars>(find.byKey(const Key('dash-figures-listings'))).values, hasLength(14));

    await openSection(tester, DashSection.students);
    expect(find.byKey(const Key('dash-students')), findsOneWidget);
    expect(find.text('Show 9 more'), findsOneWidget, reason: '17 made-up people, the first 8 showing');

    await openSection(tester, DashSection.listings);
    expect(find.byKey(const Key('dash-listings')), findsOneWidget);
    expect(find.text('Show 8 more'), findsOneWidget, reason: '13 invented ones and the demo student\'s three');

    await openSection(tester, DashSection.review);
    expect(find.byKey(const Key('dash-review-svc-1')), findsOneWidget);
    expect(find.byKey(const Key('dash-review-svc-3')), findsOneWidget, reason: 'a developer sees every college');

    await openSection(tester, DashSection.logins);
    expect(find.byKey(const Key('dash-logins')), findsOneWidget);
    expect(find.text('Show 11 more'), findsOneWidget);

    await openSection(tester, DashSection.demo);
    expect(find.byKey(const Key('dash-demo-none')), findsOneWidget);
    expect(find.byKey(const Key('dash-demo-load')), findsOneWidget);

    await openSection(tester, DashSection.log);
    expect(find.byKey(const Key('dash-log-empty')), findsOneWidget);
    expect(find.text('Nothing has been changed from the dashboards yet.'), findsOneWidget);
  });

  testWidgets('at a laptop\'s width the desktop layout takes over: a rail of sections in place of the chips, landing '
      'on the Overview (the rest is in dashboard_desktop_test.dart)', (WidgetTester tester) async {
    // pumpApp sets the phone's size; setting the view after it puts the laptop's in its place.
    await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.padding = FakeViewPadding.zero;
    tester.view.viewPadding = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    await openDeveloperEntry(tester);

    expect(find.byKey(const Key('dash-rail')), findsOneWidget);
    expect(find.byKey(const Key('dash-sections')), findsNothing, reason: 'the rail is the way between sections');
    expect(find.byKey(const Key('title-pill')), findsNothing, reason: 'not the phone\'s pushed page');
    for (final DashSection s in DashSection.values) {
      expect(find.byKey(Key('dash-nav-${s.name}')), findsOneWidget, reason: s.label);
    }
    expect(find.byKey(const Key('dash-overview')), findsOneWidget);
    // One point narrower than the desktop layout starts at, the phone layout is back.
    tester.view.physicalSize = const Size(1023, 900);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dash-rail')), findsNothing);
    expect(find.byKey(const Key('dash-sections')), findsOneWidget);
    expect(find.byKey(const Key('dash-health')), findsOneWidget);
  });

  testOnPhone('Stop database: the sheet says what will happen, and its button stays grey until the server\'s name is '
      'typed exactly', (WidgetTester tester) async {
    await openDeveloperDashboard(tester);
    await openSection(tester, DashSection.aws);
    await scrollAndTap(tester, 'dash-database-stop');

    expect(find.text('Stop the database?'), findsOneWidget);
    expect(find.text('This stops the database server $demoDatabaseName.'), findsOneWidget);
    expect(
      find.text('While it is stopped, nobody can sign in to LCM or use it, and this dashboard cannot load.'),
      findsOneWidget,
    );
    expect(find.text('To start it again, open the public status page and type the start passphrase.'), findsOneWidget);
    expect(find.text('AWS starts a stopped database by itself after 7 days.'), findsOneWidget);
    expect(textOf(tester, 'dash-stop-type-this'), demoDatabaseName, reason: 'the words to type are shown');

    expect(buttonIsOn(tester, 'dash-stop-confirm'), isFalse);
    await tester.enterText(find.byKey(const Key('dash-stop-typed')), 'lcm-demo');
    await tester.pumpAndSettle();
    expect(buttonIsOn(tester, 'dash-stop-confirm'), isFalse, reason: 'nearly the name is not the name');
    // A press on the grey button does nothing.
    await tester.tap(find.byKey(const Key('dash-stop-confirm')));
    await tester.pumpAndSettle();
    expect(demoApi(tester).databaseStatus, 'available');

    await tester.enterText(find.byKey(const Key('dash-stop-typed')), demoDatabaseName);
    await tester.pumpAndSettle();
    expect(buttonIsOn(tester, 'dash-stop-confirm'), isTrue);
    await tapKey(tester, 'dash-stop-confirm');

    expect(find.text('Stop the database?'), findsNothing, reason: 'the sheet closed');
    expect(demoApi(tester).databaseStatus, 'stopping');
    expect(chipWords(tester, 'dash-database-status'), 'Stopping');
    expect(
      find.byKey(const Key('dash-database-stop')),
      findsNothing,
      reason: 'only an available database can be stopped',
    );
    expect(find.byKey(const Key('dash-database-stop-note')), findsOneWidget);
    expect(find.byKey(const Key('dash-database-open-status')), findsOneWidget);

    // The card follows AWS by itself while the database is between two states.
    now = now.add(demoStopTakes);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(chipWords(tester, 'dash-database-status'), 'Stopped');

    // The log has the line.
    await openSection(tester, DashSection.log);
    expect(find.text('Stopped the database'), findsOneWidget);
    expect(find.text('Stopped $demoDatabaseName from the dashboard.'), findsOneWidget);
  });

  testOnPhone('with no start passphrase set on the machine, the database card says Stop is switched off instead of '
      'offering it', (WidgetTester tester) async {
    await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
    demoApi(tester).startPassphraseSet = false;
    await openDeveloperEntry(tester);
    await openSection(tester, DashSection.aws);
    await scrollTo(tester, find.byKey(const Key('dash-database-stop-off')));

    expect(chipWords(tester, 'dash-database-status'), 'Available');
    expect(find.byKey(const Key('dash-database-stop')), findsNothing, reason: 'the server would refuse it');
    expect(
      find.descendant(of: find.byKey(const Key('dash-database-stop-off')), matching: find.text(stopSwitchedOffWords)),
      findsOneWidget,
    );
    expect(stopSwitchedOffWords, contains('no start passphrase is set on the machine'));
    // The rest of the card is as usual: reading again and a snapshot need no way back.
    expect(find.byKey(const Key('dash-database-refresh')), findsOneWidget);
    expect(find.byKey(const Key('dash-database-snapshot')), findsOneWidget);
  });

  testOnPhone('an action that needs a fresh sign-in shows the server\'s reason and "Sign in again"', (
    WidgetTester tester,
  ) async {
    await openDeveloperDashboard(tester);
    demoApi(tester).signInIsStale = true;
    await openSection(tester, DashSection.aws);
    await scrollAndTap(tester, 'dash-database-stop');
    await tester.enterText(find.byKey(const Key('dash-stop-typed')), demoDatabaseName);
    await tester.pumpAndSettle();
    await tapKey(tester, 'dash-stop-confirm');

    expect(find.text(keepLastTwo(freshSignInSentence)), findsOneWidget);
    expect(find.byKey(const Key('dash-stop-sign-in-again')), findsOneWidget);
    expect(
      find.byKey(const Key('dash-stop-confirm')),
      findsNothing,
      reason: 'the one main button is now Sign in again',
    );
    expect(demoApi(tester).databaseStatus, 'available', reason: 'nothing was stopped');

    // The demo has no sign-in server: pressing it counts as signing in again, and the action can be pressed again.
    await tapKey(tester, 'dash-stop-sign-in-again');
    expect(find.byKey(const Key('dash-stop-signed-in-again')), findsOneWidget);
    expect(buttonIsOn(tester, 'dash-stop-confirm'), isTrue, reason: 'what was typed is kept');
    await tapKey(tester, 'dash-stop-confirm');
    expect(demoApi(tester).databaseStatus, 'stopping');
  });

  testOnPhone('the cost is not read until its button is pressed, and a second press is free unless a fresh reading '
      'is asked for', (WidgetTester tester) async {
    await openDeveloperDashboard(tester);
    await openSection(tester, DashSection.aws);
    await scrollTo(tester, find.byKey(const Key('dash-cost-read')));
    expect(demoApi(tester).costReadings, 0);
    expect(find.byKey(const Key('dash-cost-unread')), findsOneWidget);
    expect(find.text('Read the cost (a fresh reading costs 1 cent)'), findsOneWidget);
    expect(find.byKey(const Key('dash-cost-amount')), findsNothing);

    await tapKey(tester, 'dash-cost-read');
    expect(demoApi(tester).costReadings, 1);
    expect(
      find.descendant(of: find.byKey(const Key('dash-cost-amount')), matching: find.text(r'$3.41')),
      findsOneWidget,
    );
    expect(find.text('just now (${unbroken('2 Dec 2026, 12:00 PM')})'), findsOneWidget);

    // Three hours later the remembered reading answers, and says when it was read.
    now = now.add(const Duration(hours: 3));
    await scrollAndTap(tester, 'dash-cost-read');
    expect(demoApi(tester).costReadings, 1);
    expect(find.text('3 hours ago (${unbroken('2 Dec 2026, 12:00 PM')})'), findsOneWidget);

    await scrollAndTap(tester, 'dash-cost-fresh');
    expect(demoApi(tester).costReadings, 2);
    expect(
      find.descendant(of: find.byKey(const Key('dash-cost-amount')), matching: find.text(r'$3.44')),
      findsOneWidget,
    );
  });

  testOnPhone('Close account comes first; "Delete for good" is last, shows what would be removed, and wants the '
      'username typed', (WidgetTester tester) async {
    await openDeveloperDashboard(tester);
    await openSection(tester, DashSection.students);
    await tester.enterText(find.byKey(const Key('dash-students-search')), 'kaplowitz');
    await scrollAndTap(tester, 'dash-students-search-go');
    expect(find.byKey(const Key('dash-student-s1')), findsOneWidget);
    expect(find.byKey(const Key('dash-student-s2')), findsNothing);

    // The soft action sits above the permanent one.
    await scrollTo(tester, find.byKey(const Key('dash-student-delete-s1')));
    final double close = tester.getRect(find.byKey(const Key('dash-student-close-s1'))).top;
    final double delete = tester.getRect(find.byKey(const Key('dash-student-delete-s1'))).top;
    expect(close, lessThan(delete));

    await tapKey(tester, 'dash-student-delete-s1');
    expect(find.text('Delete moshe.kaplowitz for good?'), findsOneWidget);
    expect(find.byKey(const Key('dash-delete-student-permanent')), findsOneWidget);
    // The preview's counts, before anything is typed.
    expect(
      find.text(
        'This would remove 8 listing views, 2 listings, 12 messages, 2 conversations, 2 requests, 1 notification setting '
        'and 1 student.',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('dash-student-s1'), skipOffstage: false),
      findsOneWidget,
      reason: 'a preview removes nothing',
    );
    expect(buttonIsOn(tester, 'dash-delete-student-confirm'), isFalse);

    await tester.enterText(find.byKey(const Key('dash-delete-student-typed')), 'moshe.kaplowitz');
    await tester.pumpAndSettle();
    expect(buttonIsOn(tester, 'dash-delete-student-confirm'), isTrue);
    await tester.ensureVisible(find.byKey(const Key('dash-delete-student-confirm')));
    await tapKey(tester, 'dash-delete-student-confirm');

    // What was removed, and that the sign-in went too.
    expect(find.byKey(const Key('dash-delete-student-done-title')), findsOneWidget);
    expect(
      find.text(
        'Removed 8 listing views, 2 listings, 12 messages, 2 conversations, 2 requests, 1 notification setting and '
        '1 student.',
      ),
      findsOneWidget,
    );
    expect(find.text('Their sign-in was removed too.'), findsOneWidget);
    await tapKey(tester, 'dash-delete-student-done');
    expect(find.byKey(const Key('dash-student-s1')), findsNothing);
    expect(find.byKey(const Key('dash-students-empty')), findsOneWidget);
  });

  testOnPhone('when the sign-in could not be removed, the sheet shows the server\'s note', (WidgetTester tester) async {
    await openDeveloperDashboard(tester);
    demoApi(tester).failNextLoginRemoval = true;
    await openSection(tester, DashSection.students);
    await tester.enterText(find.byKey(const Key('dash-students-search')), 'dov.brenner');
    await scrollAndTap(tester, 'dash-students-search-go');
    await scrollAndTap(tester, 'dash-student-delete-s2');
    await tester.enterText(find.byKey(const Key('dash-delete-student-typed')), 'dov.brenner');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('dash-delete-student-confirm')));
    await tapKey(tester, 'dash-delete-student-confirm');
    expect(find.textContaining('the sign-in was not removed'), findsOneWidget);
    expect(find.text('Their sign-in was removed too.'), findsNothing);
  });

  testOnPhone('closing an account asks first, removes nothing, and can be undone from the same row', (
    WidgetTester tester,
  ) async {
    await openDeveloperDashboard(tester);
    await openSection(tester, DashSection.students);
    await tester.enterText(find.byKey(const Key('dash-students-search')), 'kaplowitz');
    await scrollAndTap(tester, 'dash-students-search-go');
    await scrollAndTap(tester, 'dash-student-close-s1');
    expect(find.text('Close the account of moshe.kaplowitz?'), findsOneWidget);
    expect(find.textContaining('Nothing else of theirs is removed'), findsOneWidget);
    await tapKey(tester, 'dash-close-confirm');
    expect(find.byKey(const Key('dash-student-closed-s1')), findsOneWidget);
    expect(find.text('Closed the account of moshe.kaplowitz.'), findsOneWidget);
    expect(find.byKey(const Key('dash-student-reopen-s1')), findsOneWidget);
    await toastGone(tester);
    await scrollAndTap(tester, 'dash-student-reopen-s1');
    expect(find.byKey(const Key('dash-student-closed-s1')), findsNothing);
  });

  testOnPhone('a listing is unlisted first; deleting it shows the preview and wants its title typed', (
    WidgetTester tester,
  ) async {
    await openDeveloperDashboard(tester);
    await openSection(tester, DashSection.listings);
    await tester.enterText(find.byKey(const Key('dash-listings-search')), 'desk lamp');
    await scrollAndTap(tester, 'dash-listings-search-go');
    expect(chipWords(tester, 'dash-listing-status-item-2'), 'Up');

    await scrollAndTap(tester, 'dash-listing-unlist-item-2');
    expect(find.text('Unlist "Desk lamp with a USB port"?'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('dash-unlist-reason')), 'The photos are not of this lamp.');
    await tester.pumpAndSettle();
    await tapKey(tester, 'dash-unlist-confirm');
    expect(chipWords(tester, 'dash-listing-status-item-2'), 'Unlisted');
    await toastGone(tester);
    await scrollAndTap(tester, 'dash-listing-restore-item-2');
    expect(chipWords(tester, 'dash-listing-status-item-2'), 'Up');

    await toastGone(tester);
    await scrollAndTap(tester, 'dash-listing-delete-item-2');
    expect(find.text('This would remove 6 messages, 1 conversation, 4 listing views and 1 listing.'), findsOneWidget);
    expect(buttonIsOn(tester, 'dash-delete-listing-confirm'), isFalse);
    await tester.enterText(find.byKey(const Key('dash-delete-listing-reason')), 'The photos are not of this lamp.');
    await tester.enterText(find.byKey(const Key('dash-delete-listing-typed')), 'Desk lamp with a USB port');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('dash-delete-listing-confirm')));
    await tapKey(tester, 'dash-delete-listing-confirm');
    expect(find.text('Removed 6 messages, 1 conversation, 4 listing views and 1 listing.'), findsOneWidget);
    await tapKey(tester, 'dash-delete-listing-done');
    expect(find.byKey(const Key('dash-listings-empty')), findsOneWidget);
  });

  testOnPhone('the test-data college: load it, browse it, come back, and clear it with the words typed', (
    WidgetTester tester,
  ) async {
    await openDeveloperDashboard(tester);
    await openSection(tester, DashSection.demo);
    await scrollAndTap(tester, 'dash-demo-load');
    expect(find.text('Load the test-data college?'), findsOneWidget);
    await tapKey(tester, 'dash-demo-load-confirm');
    expect(find.descendant(of: find.byKey(const Key('dash-demo-listings')), matching: find.text('8')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('dash-demo-sellers')), matching: find.text('4')), findsOneWidget);

    await toastGone(tester);
    await scrollAndTap(tester, 'dash-demo-browse');
    expect(find.textContaining('It is read only'), findsOneWidget);
    await tapKey(tester, 'dash-demo-browse-confirm');
    expect(find.byKey(const Key('dash-demo-viewing')), findsOneWidget);
    expect(find.byKey(const Key('dash-browsing'), skipOffstage: false), findsOneWidget);
    await toastGone(tester);
    await scrollAndTap(tester, 'dash-demo-back');
    expect(find.byKey(const Key('dash-demo-viewing')), findsNothing);

    await toastGone(tester);
    await scrollAndTap(tester, 'dash-demo-clear');
    expect(find.byKey(const Key('dash-demo-clear-permanent')), findsOneWidget);
    expect(buttonIsOn(tester, 'dash-demo-clear-confirm'), isFalse);
    await tester.enterText(find.byKey(const Key('dash-demo-clear-typed')), 'clear test data');
    await tester.pumpAndSettle();
    await tapKey(tester, 'dash-demo-clear-confirm');
    expect(find.descendant(of: find.byKey(const Key('dash-demo-listings')), matching: find.text('0')), findsOneWidget);
    expect(find.byKey(const Key('dash-demo-load')), findsOneWidget, reason: 'it can be loaded again');
  });

  testOnPhone('adding a college: the server\'s sentence goes under the entry it is about, and what was typed is kept', (
    WidgetTester tester,
  ) async {
    await openDeveloperDashboard(tester);
    await openSection(tester, DashSection.colleges);
    await scrollAndTap(tester, 'dash-colleges-add');
    await tester.enterText(find.byKey(const Key('dash-college-name')), 'Yeshiva University');
    await tester.enterText(find.byKey(const Key('dash-college-short')), 'yu');
    await tester.enterText(find.byKey(const Key('dash-college-domains')), 'yu.com');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('dash-college-submit')));
    await tapKey(tester, 'dash-college-submit');
    expect(find.text('"yu.com" is not a school email ending. It must end in .edu.'), findsOneWidget);
    expect(typedIn(tester, 'dash-college-name'), 'Yeshiva University', reason: 'the name typed is still in its box');

    await tester.enterText(find.byKey(const Key('dash-college-domains')), 'yu.edu, mail.yu.edu');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('dash-college-submit')));
    await tapKey(tester, 'dash-college-submit');
    expect(find.text('Add a college'), findsOneWidget, reason: 'the sheet closed; only the card\'s own button says it');
    expect(find.text('Email endings: mail.yu.edu, yu.edu'), findsOneWidget);
  });

  testOnPhone('a server with no AWS settings or no Keycloak admin login says so in one calm sentence, not as an '
      'error', (WidgetTester tester) async {
    await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
    demoApi(tester)
      ..awsConfigured = false
      ..keycloakConfigured = false;
    await openDeveloperEntry(tester);
    await openSection(tester, DashSection.aws);
    // One card stands in for the six, and nothing on it is red.
    expect(find.byKey(const Key('dash-aws-off')), findsOneWidget);
    expect(find.text(cloudNotConfiguredWords), findsOneWidget);
    for (final String card in <String>['database', 'email', 'machine', 'alarms', 'storage', 'cost']) {
      expect(find.byKey(Key('dash-$card')), findsNothing, reason: card);
    }
    expect(find.byType(ErrorLine), findsNothing);

    await openSection(tester, DashSection.logins);
    expect(find.byKey(const Key('dash-logins-unconfigured')), findsOneWidget);
    expect(find.textContaining('That is normal on a laptop.'), findsOneWidget);
    expect(find.byType(ErrorLine), findsNothing);
  });

  testOnPhone('college staff see the review queue and their own college\'s figures, and nothing else', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoStaffId, clock: () => now);
    expect(find.byKey(const Key('admin-open-dev')), findsNothing);
    await tapKey(tester, 'admin-open-staff');
    expect(titlePill('Staff dashboard'), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('dash-context')), matching: find.text('College staff · Lander College')),
      findsOneWidget,
    );
    expect(find.text("You see Lander College's services, ratings and figures only."), findsOneWidget);

    expect(find.byKey(const Key('dash-review')), findsOneWidget);
    expect(find.byKey(const Key('dash-figures'), skipOffstage: false), findsOneWidget);
    expect(find.byKey(const Key('dash-sections')), findsNothing);
    for (final String card in <String>[
      'health',
      'database',
      'cost',
      'colleges',
      'students',
      'listings',
      'logins',
      'demo',
      'log',
    ]) {
      expect(find.byKey(Key('dash-$card'), skipOffstage: false), findsNothing, reason: card);
    }
    expect(find.byKey(const Key('dash-status-link')), findsNothing);
    // Lander's waiting services only, and no way to choose another college's figures.
    expect(find.byKey(const Key('dash-review-svc-1')), findsOneWidget);
    expect(find.byKey(const Key('dash-review-svc-3')), findsNothing);
    expect(find.byKey(const Key('dash-figures-college-sample'), skipOffstage: false), findsNothing);

    await scrollAndTap(tester, 'dash-review-approve-svc-1');
    expect(find.text('Approved. Weekend Bike Repair is on the Lander College Service Hub.'), findsOneWidget);
    expect(find.byKey(const Key('dash-review-svc-1')), findsNothing);
    await toastGone(tester);
    await scrollAndTap(tester, 'dash-review-approve-svc-2');
    expect(find.byKey(const Key('dash-review-empty')), findsOneWidget);
    expect(find.text('Nothing is waiting for review.'), findsOneWidget);
  });

  testOnPhone('college staff who ask for the developer dashboard are told it is not theirs, and pointed at their own', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoStaffId, clock: () => now);
    await goTo(tester, RoutePaths.dev);
    expect(titlePill('Developer dashboard'), findsOneWidget);
    expect(find.text("This page is for LCM's developers"), findsOneWidget);
    expect(find.byKey(const Key('dash-health')), findsNothing);
    await tapKey(tester, 'dash-open-staff');
    expect(titlePill('Staff dashboard'), findsOneWidget);
    expect(find.byKey(const Key('dash-review')), findsOneWidget);
  });

  testOnPhone('demo build: a student who asks for either dashboard is sent Home, as with the admin page', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, clock: () => now);
    for (final String page in <String>[RoutePaths.dev, RoutePaths.staff]) {
      await goTo(tester, page);
      expect(titlePill('Home'), findsOneWidget, reason: page);
      expect(find.byType(DashboardScreen), findsNothing, reason: page);
    }
  });

  testOnPhone('an account the server says is a plain student gets one plain sentence and a way Home, and no data', (
    WidgetTester tester,
  ) async {
    // Signed in as the demo developer (so the page opens), but the "server" answers that this is a student: what the
    // page must do when the app and the server disagree.
    await openDeveloperDashboard(
      tester,
      byAddress: true,
      overrides: <Object>[
        adminApiProvider.overrideWith(
          (Ref ref) => DemoAdminApi.as(
            const DemoCaller(role: AccountRole.student, id: 'someone', username: 'someone'),
            clock: () => now,
          ),
        ),
      ],
    );
    expect(find.byKey(const Key('dash-not-for-you')), findsOneWidget);
    expect(find.text("This page is for LCM's developers"), findsOneWidget);
    expect(
      find.text('It holds the tools that run LCM. Your account cannot open it, and nothing was loaded.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('dash-sections')), findsNothing);
    expect(find.byKey(const Key('dash-health')), findsNothing);
    expect(find.byKey(const Key('dash-open-staff')), findsNothing);
    await tester.tap(find.text('Back to Home'));
    await tester.pumpAndSettle();
    // The demo developer is a student with the dashboard added (2026-12-17): their home is Home.
    expect(containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.path, RoutePaths.home);
  });

  testOnPhone('a developer in LCM whose sign-in lacks Keycloak\'s role is told exactly that', (
    WidgetTester tester,
  ) async {
    await openDeveloperDashboard(
      tester,
      overrides: <Object>[
        adminApiProvider.overrideWith(
          (Ref ref) => DemoAdminApi.as(
            const DemoCaller(role: AccountRole.developer, tokenHasDeveloperRole: false),
            clock: () => now,
          ),
        ),
      ],
    );
    expect(find.text("This page is for LCM's developers"), findsOneWidget);
    expect(
      find.text(
        "Your account is a developer in LCM, but this sign-in does not carry Keycloak's lcm-developer role. Both are "
        'needed, so the developer tools stay closed.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('dash-health')), findsNothing);
  });

  testOnPhone('with no connection the dashboard says so and offers Try again and the status page', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
    containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
    // Typed as an address: with no connection Account cannot learn that this is a developer, so it shows no row.
    await openDeveloperByAddress(tester);
    expect(find.byKey(const Key('dash-unreachable')), findsOneWidget);
    expect(find.text("LCM can't reach its server from this network. Try again."), findsOneWidget);
    expect(find.byKey(const Key('dash-open-status')), findsOneWidget);

    containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dash-health')), findsOneWidget);

    // A card whose own request fails keeps the page: the sentence and Try again sit inside that card.
    containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
    await openSection(tester, DashSection.students);
    expect(find.byKey(const Key('dash-students-problem')), findsOneWidget);
    containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
    await scrollAndTap(tester, 'dash-students-retry');
    expect(find.byKey(const Key('dash-students-problem')), findsNothing);
    expect(find.text('Show 9 more'), findsOneWidget);
  });

  group('the public status page', () {
    testOnPhone('signed out: "Is LCM up?" on the sign-in screen opens it, and it says both answer', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, clock: () => now);
      await tapKey(tester, 'login-status');
      expect(titlePill('Is LCM up?'), findsOneWidget);
      expect(statusWords(tester, 'status-server'), 'Answering');
      expect(statusWords(tester, 'status-database'), 'Answering');
      expect(find.byKey(const Key('status-up')), findsOneWidget);
      expect(find.text('LCM is up'), findsOneWidget);
      expect(find.byKey(const Key('status-passphrase')), findsNothing, reason: 'nothing to start');
      await tester.tap(find.text('Go to sign in'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sign-in-card')), findsOneWidget);
    });

    testOnPhone('the database is stopped: two plain sentences, the passphrase, Start, AWS\'s word, and then '
        '"answering again"', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
      // A developer stopped it, then signed out.
      expect((await demoApi(tester).stopDatabase(demoDatabaseName)).valueOrNull, 'stopping');
      now = now.add(demoStopTakes);
      containerOf(tester).read(sessionProvider.notifier).signOut();
      await tester.pumpAndSettle();

      await tapKey(tester, 'login-status');
      expect(statusWords(tester, 'status-server'), 'Answering');
      expect(statusWords(tester, 'status-database'), 'Not answering');
      expect(find.text('The database is not answering'), findsOneWidget);
      expect(find.text('Nobody can sign in or use LCM while it is off.'), findsOneWidget);
      expect(find.text('A developer can start it here with the start passphrase.'), findsOneWidget);

      // The box shows dots, and the button is grey until something is typed.
      await scrollTo(tester, find.byKey(const Key('status-start')), page: StatusScreen);
      expect(
        tester
            .widget<EditableText>(
              find.descendant(of: find.byKey(const Key('status-passphrase')), matching: find.byType(EditableText)),
            )
            .obscureText,
        isTrue,
      );
      expect(buttonIsOn(tester, 'status-start'), isFalse);

      // A wrong passphrase: the server's sentence, and the box is emptied.
      await tester.enterText(find.byKey(const Key('status-passphrase')), 'open sesame');
      await tester.pumpAndSettle();
      await tapKey(tester, 'status-start');
      expect(find.text('That passphrase is not right.'), findsOneWidget);
      expect(typedIn(tester, 'status-passphrase'), isEmpty);
      expect(demoApi(tester).databaseStatus, 'stopped');

      // The right one: AWS's word, no more form, and the page keeps checking.
      await tester.enterText(find.byKey(const Key('status-passphrase')), demoStartPassphrase);
      await tester.pumpAndSettle();
      await tapKey(tester, 'status-start');
      expect(find.textContaining('AWS says the database is starting.'), findsOneWidget);
      expect(find.byKey(const Key('status-passphrase')), findsNothing);
      expect(statusWords(tester, 'status-database'), 'Not answering');

      // It checks again by itself every ten seconds; once the database answers it says so.
      now = now.add(demoStartTakes);
      await tester.pump(statusCheckEvery);
      await tester.pumpAndSettle();
      expect(statusWords(tester, 'status-database'), 'Answering');
      expect(find.text('LCM is up'), findsOneWidget);
      expect(find.text('The database is answering again.'), findsOneWidget);
      await tester.tap(find.text('Go to sign in'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sign-in-card')), findsOneWidget);
    });

    testOnPhone('when the server itself does not answer, the page says so and does not guess about the database', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, clock: () => now);
      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
      await tapKey(tester, 'login-status');
      expect(statusWords(tester, 'status-server'), 'Not answering');
      expect(statusWords(tester, 'status-database'), 'Unknown');
      expect(find.text("LCM's server did not answer"), findsOneWidget);
      expect(find.textContaining('This network appears to block LCM.'), findsOneWidget);
      expect(find.byKey(const Key('status-passphrase')), findsNothing);
    });

    testOnPhone('a signed-in student can open it too, and goes back to LCM from it', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true, clock: () => now);
      await goTo(tester, RoutePaths.status);
      expect(titlePill('Is LCM up?'), findsOneWidget);
      expect(find.text('LCM is up'), findsOneWidget);
      expect(find.text('You can sign in now.'), findsNothing);
      await tester.tap(find.text('Back to LCM'));
      await tester.pumpAndSettle();
      expect(titlePill('Home'), findsOneWidget);
    });
  });
}
