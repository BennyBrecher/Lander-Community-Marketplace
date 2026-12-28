// The developer dashboard's record tools for services and Looking For posts, in both layouts, against the demo
// stand-in: the search and the filters, which actions a row offers, taking down and putting back, closing, and
// deleting for good with its preview, the typed name and the fresh sign-in.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/util/words.dart' show keepLastTwo;
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

/// The made-up services the tests act on, by the ids the stand-in gives them.
const String waiting = 'svc-1'; // Weekend Bike Repair, waiting for review
const String onTheHub = 'svc-5'; // Phone Screen Repair
const String takenDown = 'svc-8'; // Suit Alterations
const String turnedDown = 'svc-10'; // Airport Rides

/// And the Looking For posts.
const String openPost = 'req-1'; // Ride to Monsey this Thursday night
const String settledPost = 'req-6'; // Help moving a couch to the third floor

Future<ServiceState> stateOf(WidgetTester tester, String name) async =>
    (await demoApi(tester).findServices(query: name)).valueOrNull!.rows.single.state;

Future<void> searchFor(WidgetTester tester, String keyPrefix, String words) async {
  await typeIn(tester, '$keyPrefix-search', words);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

/// The reason staff type for taking a student's post away.
const String why = 'The post breaks the rules.';

void main() {
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('services on a phone', () {
    testOnPhone('the list, its filters, and which actions each kind of service is offered', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.services);
      expect(find.byKey(const Key('dash-services')), findsOneWidget);
      expect(
        rowIds(tester, 'dash-service-', without: <String>['-status-', '-delete-', '-unlist-', '-reason-']),
        hasLength(8),
      );
      expect(find.text('Show 42 more'), findsOneWidget, reason: 'the first 8 of the 50 the server sent');

      // One waiting for review is neither taken down nor put back from here: the review queue decides it.
      expect(chipWords(tester, 'dash-service-status-$waiting'), 'Waiting for review');
      expect(find.byKey(const Key('dash-service-unlist-$waiting')), findsNothing);
      expect(find.byKey(const Key('dash-service-delete-$waiting')), findsOneWidget);

      await scrollAndTap(tester, 'dash-services-unlisted');
      expect(chipWords(tester, 'dash-service-status-$takenDown'), 'Taken down');
      expect(find.byKey(const Key('dash-service-restore-$takenDown')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('dash-service-$takenDown')),
          matching: find.textContaining('taken down 5 days ago'),
        ),
        findsOneWidget,
      );

      // A turned-down service says why, and is offered neither soft action.
      await scrollAndTap(tester, 'dash-services-rejected');
      expect(textOf(tester, 'dash-service-reason-$turnedDown'), 'Turned down: The description needs more detail.');
      expect(find.byKey(const Key('dash-service-unlist-$turnedDown')), findsNothing);
      expect(find.byKey(const Key('dash-service-restore-$turnedDown')), findsNothing);

      await scrollAndTap(tester, 'dash-services-college-sample');
      expect(
        find.byKey(const Key('dash-services-empty')),
        findsOneWidget,
        reason: 'none turned down at Sample College',
      );
    });

    testOnPhone('Take down asks first and says it can be put back; Put back does not ask', (WidgetTester tester) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.services);
      await searchFor(tester, 'dash-services', 'phone screen');
      await scrollAndTap(tester, 'dash-service-unlist-$onTheHub');
      expect(find.text('Take "Phone Screen Repair" down?'), findsOneWidget);
      expect(find.text('It leaves the Service Hub at once.'), findsOneWidget);
      expect(
        find.text(
          'It can be put back from here until it is deleted: 30 days from now, unless the Rules page says otherwise.',
        ),
        findsOneWidget,
      );
      await typeIn(tester, 'dash-unlist-service-reason', why);
      await tapInSheet(tester, 'dash-unlist-service-confirm');
      expect(chipWords(tester, 'dash-service-status-$onTheHub'), 'Taken down');
      expect(await stateOf(tester, 'Phone Screen Repair'), ServiceState.unlisted);

      await toastGone(tester);
      await scrollAndTap(tester, 'dash-service-restore-$onTheHub');
      expect(find.text('"Phone Screen Repair" is back on the Service Hub.'), findsOneWidget);
      expect(chipWords(tester, 'dash-service-status-$onTheHub'), 'On the Hub');
    });

    testOnPhone('Delete for good: what would go, the name typed, and a fresh sign-in when the server asks', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      demoApi(tester).signInIsStale = true;
      await openSection(tester, DashSection.services);
      await searchFor(tester, 'dash-services', 'phone screen');
      await scrollAndTap(tester, 'dash-service-delete-$onTheHub');
      expect(find.text('Delete "Phone Screen Repair" for good?'), findsOneWidget);
      expect(find.byKey(const Key('dash-delete-service-permanent')), findsOneWidget);
      expect(
        textOf(tester, 'dash-delete-service-preview'),
        'This would remove 18 messages, 3 conversations, 3 bookmarks and 1 service.',
      );
      expect(textOf(tester, 'dash-delete-service-type-this'), 'Phone Screen Repair');
      expect(mainButtonIsOn(tester, 'dash-delete-service-confirm'), isFalse);
      await typeIn(tester, 'dash-delete-service-reason', why);
      await typeIn(tester, 'dash-delete-service-typed', 'Phone Screen Repair');
      await tapInSheet(tester, 'dash-delete-service-confirm');
      // The server wants a password typed in the last few minutes.
      expect(find.text(keepLastTwo(freshSignInSentence)), findsOneWidget);
      await tapInSheet(tester, 'dash-delete-service-sign-in-again');
      await tapInSheet(tester, 'dash-delete-service-confirm');
      expect(find.text('Removed 18 messages, 3 conversations, 3 bookmarks and 1 service.'), findsOneWidget);
      await tapInSheet(tester, 'dash-delete-service-done');
      expect(find.byKey(const Key('dash-services-empty')), findsOneWidget);
    });
  });

  group('Looking For posts on a phone', () {
    testOnPhone('the list and its filters; only an open post is offered Close', (WidgetTester tester) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.requests);
      expect(find.byKey(const Key('dash-requests')), findsOneWidget);
      expect(find.text('Show 14 more'), findsOneWidget, reason: '22 made-up posts, the first 8 showing');
      expect(chipWords(tester, 'dash-request-status-$openPost'), 'Open');
      expect(find.text(r'$15 · Rides · Lander College · from moshe.kaplowitz'), findsOneWidget);
      expect(find.byKey(const Key('dash-request-close-$openPost')), findsOneWidget);

      await scrollAndTap(tester, 'dash-requests-settled');
      expect(chipWords(tester, 'dash-request-status-$settledPost'), 'Settled');
      expect(find.byKey(const Key('dash-request-close-$settledPost')), findsNothing);
      expect(find.byKey(const Key('dash-request-delete-$settledPost')), findsOneWidget);

      await scrollAndTap(tester, 'dash-requests-closed');
      expect(find.textContaining('left the board'), findsWidgets);
    });

    testOnPhone('Close asks first and removes nothing; Delete for good wants the title typed', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.requests);
      await searchFor(tester, 'dash-requests', 'monsey');
      await scrollAndTap(tester, 'dash-request-close-$openPost');
      expect(find.text('Close "Ride to Monsey this Thursday night"?'), findsOneWidget);
      expect(
        find.text('Nothing is removed: its offers and chats are kept. It cannot be opened again from here.'),
        findsOneWidget,
      );
      await typeIn(tester, 'dash-close-request-reason', why);
      await tapInSheet(tester, 'dash-close-request-confirm');
      expect(chipWords(tester, 'dash-request-status-$openPost'), 'Closed');
      expect(find.byKey(const Key('dash-request-close-$openPost')), findsNothing, reason: 'closed already');

      await toastGone(tester);
      await scrollAndTap(tester, 'dash-request-delete-$openPost');
      expect(find.text('Delete "Ride to Monsey this Thursday night" for good?'), findsOneWidget);
      expect(textOf(tester, 'dash-delete-request-preview'), 'This would remove 1 request.');
      await typeIn(tester, 'dash-delete-request-reason', why);
      await typeIn(tester, 'dash-delete-request-typed', 'Ride to Monsey');
      expect(
        mainButtonIsOn(tester, 'dash-delete-request-confirm'),
        isFalse,
        reason: 'part of the title is not the title',
      );
      await typeIn(tester, 'dash-delete-request-typed', 'Ride to Monsey this Thursday night');
      await tapInSheet(tester, 'dash-delete-request-confirm');
      expect(find.text('Removed 1 request.'), findsOneWidget);
      await tapInSheet(tester, 'dash-delete-request-done');
      expect(find.byKey(const Key('dash-requests-empty')), findsOneWidget);
    });
  });

  group('in a laptop window', () {
    testOnDesktop('Services is a table after Listings in the rail: status menu, college menu, row actions', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      final double listings = tester.getTopLeft(find.byKey(const Key('dash-nav-listings'))).dy;
      final double services = tester.getTopLeft(find.byKey(const Key('dash-nav-services'))).dy;
      final double requests = tester.getTopLeft(find.byKey(const Key('dash-nav-requests'))).dy;
      final double review = tester.getTopLeft(find.byKey(const Key('dash-nav-review'))).dy;
      expect(listings < services && services < requests && requests < review, isTrue);

      await go(tester, DeskSection.services);
      expect(pageTitle(tester), 'Services');
      expect(find.byType(DeskTable<ServiceRow>), findsOneWidget);
      expect(find.text('Show 42 more'), findsNothing, reason: 'a table lists everything the server sent');
      // The turned-down one says why in its own row.
      expect(
        find.descendant(
          of: find.byKey(const Key('dash-service-$turnedDown'), skipOffstage: false),
          matching: find.text('Turned down: The description needs more detail.', skipOffstage: false),
        ),
        findsOneWidget,
      );

      await click(tester, 'dash-services-kind-menu');
      await click(tester, 'dash-services-unlisted');
      expect(find.text('7 services'), findsOneWidget, reason: 'the demo owner\'s own one among them');
      expect(find.byKey(const Key('dash-service-restore-$takenDown')), findsOneWidget);
      await click(tester, 'dash-service-restore-$takenDown');
      expect(find.text('"Suit Alterations" is back on the Service Hub.'), findsOneWidget);
      expect(find.text('6 services'), findsOneWidget, reason: 'the list was read again');
    });

    testOnDesktop('taking down and deleting a service go through dialogs, with the same words as the phone', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.services);
      await searchFor(tester, 'dash-services', 'phone screen');
      expect(find.text('1 service'), findsOneWidget);
      await click(tester, 'dash-service-unlist-$onTheHub');
      expect(find.text('Take "Phone Screen Repair" down?'), findsOneWidget);
      await typeIn(tester, 'dash-unlist-service-reason', why);
      await click(tester, 'dash-unlist-service-confirm');
      expect(chipWords(tester, 'dash-service-status-$onTheHub'), 'Taken down');
      await toastGone(tester);

      await click(tester, 'dash-service-delete-$onTheHub');
      expect(find.text('Delete "Phone Screen Repair" for good?'), findsOneWidget);
      // Taken down already, so the sheet does not suggest taking it down instead.
      expect(find.textContaining('take it down instead'), findsNothing);
      expect(deskButtonIsOn(tester, 'dash-delete-service-confirm'), isFalse);
      await typeIn(tester, 'dash-delete-service-reason', why);
      await typeIn(tester, 'dash-delete-service-typed', 'Phone Screen Repair');
      expect(deskButtonIsOn(tester, 'dash-delete-service-confirm'), isTrue);
      await click(tester, 'dash-delete-service-confirm');
      expect(find.text('Removed 18 messages, 3 conversations, 3 bookmarks and 1 service.'), findsOneWidget);
      await click(tester, 'dash-delete-service-done');
      expect(find.byKey(const Key('dash-services-empty')), findsOneWidget);
    });

    testOnDesktop(
      'Looking For is a table too: segments for its kinds, Close in a dialog, Delete with the title typed',
      (WidgetTester tester) async {
        await openDeveloperDesktop(tester);
        await go(tester, DeskSection.requests);
        expect(pageTitle(tester), 'Looking For');
        expect(find.byType(DeskTable<RequestRow>), findsOneWidget);
        expect(find.text('22 posts'), findsOneWidget);
        final Finder row = find.byKey(const Key('dash-request-$openPost'));
        expect(find.descendant(of: row, matching: find.text('Rides · from moshe.kaplowitz')), findsOneWidget);
        expect(find.descendant(of: row, matching: find.text(r'$15')), findsOneWidget);
        expect(find.descendant(of: row, matching: find.text('leaves in 13 days')), findsOneWidget);

        await click(tester, 'dash-requests-settled');
        expect(find.text('4 posts'), findsOneWidget);
        expect(find.byKey(const Key('dash-request-close-$settledPost')), findsNothing);
        await click(tester, 'dash-requests-any');

        await click(tester, 'dash-request-close-$openPost');
        expect(find.text('Close "Ride to Monsey this Thursday night"?'), findsOneWidget);
        await typeIn(tester, 'dash-close-request-reason', why);
        await click(tester, 'dash-close-request-confirm');
        expect(chipWords(tester, 'dash-request-status-$openPost'), 'Closed');
        await toastGone(tester);

        await click(tester, 'dash-request-delete-$openPost');
        await typeIn(tester, 'dash-delete-request-reason', why);
        await typeIn(tester, 'dash-delete-request-typed', 'Ride to Monsey this Thursday night');
        await click(tester, 'dash-delete-request-confirm');
        await click(tester, 'dash-delete-request-done');
        expect(find.text('21 posts'), findsOneWidget);

        await toastGone(tester);
        await go(tester, DeskSection.log);
        expect(find.text('Closed a Looking For post'), findsOneWidget);
        expect(find.text('Deleted a Looking For post'), findsOneWidget);
      },
    );

    testOnDesktop('both tables fit a small laptop window', (WidgetTester tester) async {
      await openDeveloperDesktop(tester, size: const Size(1024, 768));
      await go(tester, DeskSection.services);
      expect(tester.takeException(), isNull);
      await go(tester, DeskSection.requests);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('dash-request-delete-$openPost')), findsOneWidget);
    });
  });
}
