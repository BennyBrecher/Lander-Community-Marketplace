// The notices of export F in the PRACTICE copy (spec 5.6), and the pages they lead to, on a phone and in a laptop's
// window: a Looking For post about to end (Settings' clock brings it there), LCM staff taking a student's post down,
// putting it back or removing it for good on the practice dashboard (a service with its ratings, a deleted student with
// all their posts), and what staff decide about a rating the student reported. Their words are the ones the server
// build uses. Everything is done to the practice copy's own posts.
//
// The clock of these tests stands still at noon on 29 September 2026 (support/pump_app.dart).
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/util/words.dart' show keepLastTwo;
import 'package:lcm/core/widgets/badge.dart';
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/demo_admin_seed.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_category.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/demo_service_ratings.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/my_business_words.dart';
import 'package:lcm/features/businesses/presentation/business_dashboard_cards.dart';
import 'package:lcm/features/listings/data/demo_listings.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meals_api.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/data/post_notifications.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';

import '../../support/dashboard_driver.dart';
import '../../support/developer_entry.dart';
import '../../support/pump_app.dart';

/// The demo student's shelf, which stands on Home from the start.
const String shelf = 'Bookshelf, 3-tier, white';
const String shelfId = 'o8';
const String shelfRow = 'student-o8';

/// The reason staff type for taking a student's post away (addendum A5), and a row's second line with it.
const String why = 'The photos are not of this item.';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// One test on a phone and one in a laptop's window.
void onBoth(String name, Future<void> Function(WidgetTester tester, bool laptop) body) {
  testOnPhone('$name, phone', (WidgetTester tester) => body(tester, false));
  testOnDesktop('$name, laptop', (WidgetTester tester) => body(tester, true));
}

Future<void> openAs(WidgetTester tester, bool laptop, {String id = demoStudentId}) async {
  await pumpApp(tester, sessionId: id);
  if (laptop) await useWindow(tester, laptopWindow);
  containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
  await tester.pumpAndSettle();
}

/// Someone else signs in on the same phone or browser.
Future<void> become(WidgetTester tester, String id) async {
  expect(containerOf(tester).read(sessionProvider.notifier).signInAs(id), isTrue);
  await tester.pumpAndSettle();
}

/// What the dashboard did, by its own stand-in, as the developer.
Future<void> asDeveloper(WidgetTester tester, Future<AdminProblem?> Function() act) async {
  await become(tester, demoDeveloperId);
  expect(await act(), isNull);
  await become(tester, demoStudentId);
}

List<AppNotification> notesFor(WidgetTester tester, String id) => <AppNotification>[
      for (final AppNotification n in containerOf(tester).read(notificationsStoreProvider))
        if (n.recipientId == id) n,
    ];

/// The two lines, the page and the switch of [id]'s newest notice.
(String, String, String, NotificationKind) newestFor(WidgetTester tester, String id) {
  final AppNotification n = notesFor(tester, id).last;
  return (n.title, n.body, n.route, n.kind);
}

/// The second line [words] as the bell draws it: one with a reason holds its last two words together.
Finder bodyInBell(String words) =>
    find.byWidgetPredicate((Widget w) => w is Text && w.data?.replaceAll('\u00A0', ' ') == words);

/// Opens the bell's page and expects a row with these two lines, and returns that notice.
Future<AppNotification> expectInBell(WidgetTester tester, String first, String second) async {
  await openAddress(tester, RoutePaths.notifications);
  expect(find.text(first), findsOneWidget);
  expect(bodyInBell(second), findsOneWidget);
  return notesFor(tester, demoStudentId)
      .lastWhere((AppNotification n) => n.title == first && n.body == second);
}

/// Presses the bell's row of [n].
Future<void> openNote(WidgetTester tester, AppNotification n) async {
  await tester.tap(find.byKey(Key('notification-${n.id}')).last);
  await tester.pumpAndSettle();
}

/// Posts a request as the student signed in, and gives its id.
String post(WidgetTester tester, {String title = 'Shofar for Elul'}) {
  final Outcome posted = containerOf(tester).read(bountyWritesProvider).post(
        BountyDraft(
          kind: BountyKind.item,
          title: title,
          details: "A ram's horn that is kosher.",
          budget: '40',
          categoryId: BountySlug.hats,
        ),
      );
  return (posted as Succeeded).id!;
}

Bounty bounty(WidgetTester tester, String id) =>
    containerOf(tester).read(allBountiesProvider).singleWhere((Bounty b) => b.id == id);

/// The practice clock now shows [days] after the tests' noon.
Future<void> daysOn(WidgetTester tester, double days) async {
  containerOf(tester)
      .read(demoClockOffsetProvider.notifier)
      .showFrom(appTestNow.add(Duration(minutes: (days * Duration.minutesPerDay).round())));
  await tester.pumpAndSettle();
}

void main() {
  group('a Looking For post about to end', () {
    onBoth('FA 5.6: after "Jump ahead" its owner is told, the notice opens it, and Renew puts it back up', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop);
      final String id = post(tester);
      await tester.pumpAndSettle();
      expect(
        notesFor(tester, demoStudentId).where((AppNotification n) => n.title.contains('Looking For post')),
        isEmpty,
      );

      await openAddress(tester, RoutePaths.settings);
      if (keyed('settings-demo-jump').evaluate().isEmpty) {
        await tester.scrollUntilVisible(keyed('settings-demo-jump'), 300, scrollable: find.byType(Scrollable).first);
      }
      await click(tester, 'settings-demo-jump');
      expect(newestFor(tester, demoStudentId), (
        'Your Looking For post has ended',
        'Shofar for Elul · renew it to keep it up',
        RoutePaths.bounty(id),
        NotificationKind.lookingFor,
      ));
      expect(textOf(tester, 'notification-banner-title'), 'Your Looking For post has ended');
      expect(containerOf(tester).read(openBountiesProvider).any((Bounty b) => b.id == id), isFalse);

      final AppNotification told = await expectInBell(
        tester,
        'Your Looking For post has ended',
        'Shofar for Elul · renew it to keep it up',
      );
      await openNote(tester, told);
      expect(find.text('Closed'), findsWidgets);
      expect(
        find.text('It was taken down or ran out on 29 Oct 2026, and it is off the Bounty Board. Renew puts it '
            'back for 30 days.'),
        findsOneWidget,
      );
      await click(tester, 'bounty-renew');
      expect(find.text('Renewed. It is back on the Bounty Board for 30 days.'), findsOneWidget);
      expect(bounty(tester, id).isOpen, isTrue);
      expect(bounty(tester, id).expiresAt, DateTime(2026, 11, 29, 11), reason: 'the clocks went back on 1 November');
      expect(notesFor(tester, demoStudentId).any((AppNotification n) => n.id == told.id), isFalse);
      await toastGone(tester);

      // The post's next life ends too: its owner is told again.
      containerOf(tester).read(demoClockOffsetProvider.notifier).jumpAhead();
      await tester.pumpAndSettle();
      expect(newestFor(tester, demoStudentId).$1, 'Your Looking For post has ended');
      await toastGone(tester);
    });

    onBoth('FA 5.6: inside its last three days it says how long is left, once, as the clock moves', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop);
      final String id = post(tester);
      List<AppNotification> warnings() => <AppNotification>[
            for (final AppNotification n in notesFor(tester, demoStudentId))
              if (n.route == RoutePaths.bounty(id)) n,
          ];
      await daysOn(tester, 26.9);
      expect(warnings(), isEmpty);
      for (final (double days, String words) in <(double, String)>[
        (27, 'Your Looking For post ends in 3 days'),
        (28, 'Your Looking For post ends in 2 days'),
        (29, 'Your Looking For post ends tomorrow'),
        (29.9, 'Your Looking For post ends today'),
        (30, 'Your Looking For post has ended'),
      ]) {
        await daysOn(tester, days);
        expect(warnings().map((AppNotification n) => n.title), <String>[words], reason: '$days days');
        expect(bounty(tester, id).isOpen, days < 30);
      }
      await daysOn(tester, 28);
      await toastGone(tester);
      await openNote(
        tester,
        await expectInBell(
          tester,
          'Your Looking For post ends in 2 days',
          'Shofar for Elul · renew it to keep it up',
        ),
      );
      expect(textOf(tester, 'bounty-detail-until'),
          'On the Bounty Board until 29 Oct 2026. Renew it to keep it up longer.');

      // Back at the real time nothing is about to end, and the bell says nothing of it.
      containerOf(tester).read(demoClockOffsetProvider.notifier).backToReal();
      await tester.pumpAndSettle();
      expect(warnings(), isEmpty);
    });

    onBoth('FA 5.4, M2, M3: an open post is renewed on its page and on Account, and told it stays up', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop);
      final String id = post(tester);
      await daysOn(tester, 5);
      await openAddress(tester, RoutePaths.bounty(id));
      expect(find.descendant(of: keyed('bounty-renew'), matching: find.text('Renew for 30 days')), findsOneWidget);
      await click(tester, 'bounty-renew');
      expect(find.text('Renewed. It stays on the Bounty Board for 30 days.'), findsOneWidget);
      await toastGone(tester);
      expect(textOf(tester, 'bounty-detail-until'),
          'On the Bounty Board until 3 Nov 2026. Renew it to keep it up longer.');

      await daysOn(tester, 7);
      await openAddress(tester, RoutePaths.account);
      expect(
        find.text(
          'A request stays up for 30 days, or until you settle it or take it down. Renew starts its 30 days again.',
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      await click(tester, 'account-request-renew-$id');
      expect(find.text('Renewed. It stays on the Bounty Board for 30 days.'), findsOneWidget);
      await toastGone(tester);
      expect(find.text('On the Bounty Board until 5 Nov 2026. No claims yet.', skipOffstage: false),
          findsOneWidget);
    });

    onBoth('M2: a post its owner took down is told it is back, on its page and on Account', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop);
      final String id = post(tester);
      for (final (String address, String button) in <(String, String)>[
        (RoutePaths.bounty(id), 'bounty-renew'),
        (RoutePaths.account, 'account-request-renew-$id'),
      ]) {
        expect(containerOf(tester).read(bountyWritesProvider).takeDown(id).succeeded, isTrue);
        await tester.pumpAndSettle();
        await openAddress(tester, address);
        await click(tester, button);
        expect(find.text('Renewed. It is back on the Bounty Board for 30 days.'), findsOneWidget, reason: address);
        await toastGone(tester);
      }
    });

    testOnPhone('FA 5.6: a settled, closed or removed post takes its warning with it; the Rules page sets the days', (
      WidgetTester tester,
    ) async {
      await openAs(tester, false);
      final String id = post(tester);
      bool warned() =>
          notesFor(tester, demoStudentId).any((AppNotification n) => n.body.endsWith('renew it to keep it up'));
      await daysOn(tester, 20);
      expect(warned(), isFalse);
      await become(tester, demoDeveloperId);
      await demoApi(tester).setRule(expiryWarningRuleKey, '14');
      expect(warned(), isTrue);
      await demoApi(tester).resetRule(expiryWarningRuleKey);
      expect(warned(), isFalse);
      await become(tester, demoStudentId);
      await daysOn(tester, 28);
      expect(warned(), isTrue);
      expect(containerOf(tester).read(bountyWritesProvider).takeDown(id).succeeded, isTrue);
      await tester.pumpAndSettle();
      expect(warned(), isFalse);
      await toastGone(tester);
    });
  });

  group('LCM staff and a student\'s post', () {
    onBoth('FA 5.6: a listing taken down on the dashboard: its seller is told, and its page says who did it', (
      WidgetTester tester,
      bool laptop,
    ) async {
      dashNow = appTestNow;
      laptop ? await openDeveloperDesktop(tester) : await openDeveloperPhone(tester);
      laptop ? await go(tester, DeskSection.listings) : await openSection(tester, DashSection.listings);
      await typeIn(tester, 'dash-listings-search', 'bookshelf');
      await click(tester, 'dash-listings-search-go');
      expect(find.textContaining('yoni.adler', skipOffstage: false), findsWidgets);
      await click(tester, 'dash-listing-unlist-$shelfRow');
      await typeIn(tester, 'dash-unlist-reason', why);
      await click(tester, 'dash-unlist-confirm');
      await toastGone(tester);
      expect(chipWords(tester, 'dash-listing-status-$shelfRow'), 'Unlisted');
      expect(containerOf(tester).read(browsableListingsProvider).any((Listing l) => l.id == shelfId), isFalse);

      await become(tester, demoStudentId);
      final AppNotification told = await expectInBell(tester, 'LCM staff took down your\u00A0listing', '$shelf: $why');
      expect(told.kind, NotificationKind.approvals);
      expect(told.actorId, isNull, reason: 'it names nobody on the staff');
      await openNote(tester, told);
      expect(textOf(tester, 'detail-unavailable-words'),
          'LCM staff took this listing down. It is gone for good in 30 days.');

      // Put back: up again, and the bell no longer says otherwise.
      await asDeveloper(tester, () => demoApi(tester).setListingListed(shelfRow, listed: true));
      final Listing again = containerOf(tester).read(listingByIdProvider(shelfId))!;
      expect((again.isAvailable, again.removedAt, again.takenDownByStaff), (true, null, false));
      expect(notesFor(tester, demoStudentId).any((AppNotification n) => n.title.startsWith('LCM staff')), isFalse);
    });

    onBoth('FA 5.6: a listing removed for good: the notice keeps its title and opens nothing', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop);
      await asDeveloper(
        tester,
        () async => (await demoApi(tester).deleteListing(shelfRow, shelf, reason: why)).problemOrNull,
      );
      final AppNotification told =
          await expectInBell(tester, 'LCM staff removed your\u00A0listing', '$shelf · it is gone for good. $why');
      expect(told.route, '');
      await openNote(tester, told);
      expect(find.text('LCM staff removed your\u00A0listing'), findsOneWidget,
          reason: 'the bell\'s page is still there');
      expect(containerOf(tester).read(allListingsProvider).any((Listing l) => l.id == shelfId), isFalse);
    });

    onBoth('FA 5.6: a service taken down, and its page to its owner; then removed for good', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop, id: demoDeveloperId);
      expect(await demoApi(tester).setServiceListed('student-p01', listed: false, reason: why), isNull);
      await become(tester, demoOwnerId);
      expect(newestFor(tester, demoOwnerId), (
        'LCM staff took down your\u00A0service',
        'Dorm Room Haircuts: $why',
        RoutePaths.service('p01'),
        NotificationKind.approvals,
      ));
      await openAddress(tester, RoutePaths.service('p01'));
      if (laptop) {
        expect(find.text('LCM staff took this service down'), findsOneWidget);
      } else {
        expect(find.textContaining('LCM staff took this service down. It stays in bookmarks for 30 more days'),
            findsOneWidget);
      }
      // Back and gone again: put back takes the notice away, and a delete says the last word.
      await become(tester, demoDeveloperId);
      expect(await demoApi(tester).setServiceListed('student-p01', listed: true), isNull);
      expect(containerOf(tester).read(browsableBusinessesProvider).any((Business b) => b.id == 'p01'), isTrue);
      expect(notesFor(tester, demoOwnerId).any((AppNotification n) => n.title.startsWith('LCM staff')), isFalse);
      expect(
        (await demoApi(tester).deleteService('student-p01', 'Dorm Room Haircuts', reason: why)).problemOrNull,
        isNull,
      );
      expect(newestFor(tester, demoOwnerId), (
        'LCM staff removed your\u00A0service',
        'Dorm Room Haircuts · it is gone for good. $why',
        '',
        NotificationKind.approvals,
      ));
      // Every other notice about it went with it, and so did the chats.
      expect(notesFor(tester, demoOwnerId).any((AppNotification n) => n.route.startsWith(RoutePaths.service('p01'))),
          isFalse);
      expect(containerOf(tester).read(messagesStoreProvider).any((Conversation c) => c.subject.id == 'p01'), isFalse);
      await tester.pumpAndSettle();
    });

    onBoth('FA 5.6: a Looking For post closed, renewed by its owner, and removed for good', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop);
      final String id = post(tester);
      await asDeveloper(tester, () => demoApi(tester).closeRequest('student-$id', reason: why));
      final AppNotification told =
          await expectInBell(tester, 'LCM staff closed your Looking For\u00A0post', 'Shofar for Elul: $why');
      await openNote(tester, told);
      expect(find.text('Closed'), findsWidgets);
      await click(tester, 'bounty-renew');
      await toastGone(tester);
      expect(bounty(tester, id).isOpen, isTrue);
      expect(notesFor(tester, demoStudentId).any((AppNotification n) => n.id == told.id), isFalse);

      await asDeveloper(
        tester,
        () async => (await demoApi(tester).deleteRequest('student-$id', 'Shofar for Elul', reason: why)).problemOrNull,
      );
      expect(newestFor(tester, demoStudentId), (
        'LCM staff removed your Looking For\u00A0post',
        'Shofar for Elul · it is gone for good. $why',
        '',
        NotificationKind.approvals,
      ));
      await toastGone(tester);
    });

    onBoth('CM4: a service removed for good takes its ratings with it, off the dashboard\'s Ratings page too', (
      WidgetTester tester,
      bool laptop,
    ) async {
      dashNow = appTestNow;
      laptop ? await openDeveloperDesktop(tester) : await openDeveloperPhone(tester);
      List<String> rated() => <String>[
            for (final DemoServiceRating r in containerOf(tester).read(demoServiceRatingsProvider)) r.serviceId,
          ];
      expect(rated(), contains('p01'));
      final int others = rated().where((String id) => id != 'p01').length;
      expect(
        (await demoApi(tester).deleteService('student-p01', 'Dorm Room Haircuts', reason: why)).problemOrNull,
        isNull,
      );
      await tester.pumpAndSettle();
      expect(rated(), isNot(contains('p01')));
      expect(rated(), hasLength(others), reason: 'the other services keep theirs');
      final List<RatingRow> rows = (await demoApi(tester).findRatings()).valueOrNull!.rows;
      expect(rows.where((RatingRow r) => r.serviceName == 'p01' || r.serviceName == 'Dorm Room Haircuts'), isEmpty);
      laptop ? await go(tester, DeskSection.ratings) : await openSection(tester, DashSection.ratings);
      // The reported one, which "Keep" used to be offered for.
      expect(keyed('dash-rating-keep-rating-29'), findsNothing);
      expect(find.text('p01', skipOffstage: false), findsNothing);
      expect(tester.takeException(), isNull);
    });

    onBoth('CM4: "Delete student" takes the student\'s real posts too, and the preview counts them', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop);
      final ProviderContainer c = containerOf(tester);
      // yoni's own: the listings he starts with, a Looking For post, and a service noam rated.
      final String request = post(tester);
      c.read(serviceStoreProvider.notifier).add(
            Business(
              id: 'yoni-1',
              ownerId: demoStudentId,
              ownerName: demoStudent.displayName,
              classYear: demoStudent.classYear,
              tenantId: demoStudent.tenantId,
              name: 'Shelf Assembly',
              category: BusinessCategory.tailoring,
              description: 'Put together in an evening.',
              priceNote: r'$15 a shelf',
              hours: 'Evenings',
              area: 'Dorm lobby',
              vouchCount: 0,
              status: BusinessStatus.available,
              createdAt: appTestNow,
            ),
          );
      c.read(demoServiceRatingsProvider.notifier).rate(serviceId: 'yoni-1', raterId: demoOwnerId, stars: 4);
      final int listings = c.read(allListingsProvider).where((Listing l) => l.seller.id == demoStudentId).length;
      expect(listings, greaterThan(0));
      await become(tester, demoDeveloperId);

      Future<int> onDashboard() async =>
          (await demoApi(tester).findListings()).valueOrNull!.rows
              .where((ListingRow r) => r.sellerId == demoStudentId)
              .length +
          (await demoApi(tester).findServices(query: 'Shelf Assembly')).valueOrNull!.rows.length +
          (await demoApi(tester).findRequests(query: 'Shofar for Elul')).valueOrNull!.rows.length;
      bool forStudents() =>
          c.read(allListingsProvider).any((Listing l) => l.seller.id == demoStudentId) ||
          c.read(browsableBusinessesProvider).any((Business b) => b.id == 'yoni-1') ||
          c.read(allBountiesProvider).any((Bounty b) => b.id == request);

      expect(await onDashboard(), listings + 2);
      final PurgeReport preview = (await demoApi(tester).previewDeleteStudent(demoStudentId)).valueOrNull!;
      expect(preview.counts, contains(PurgeCount('listings', listings)));
      expect(preview.counts, contains(const PurgeCount('services', 1)));
      expect(preview.counts, contains(const PurgeCount('requests', 1)));
      expect(await onDashboard(), listings + 2, reason: 'a preview keeps everything');

      final PurgeReport done =
          (await demoApi(tester).deleteStudent(demoStudentId, demoStudent.username)).valueOrNull!;
      expect(done.counts, preview.counts);
      await tester.pumpAndSettle();
      expect(await onDashboard(), 0);
      expect(forStudents(), isFalse);
      expect(c.read(demoServiceRatingsProvider).any((DemoServiceRating r) => r.serviceId == 'yoni-1'), isFalse);
      // The account goes with them, so nobody is told.
      expect(
        notesFor(tester, demoStudentId).where((AppNotification n) => n.title.startsWith('LCM staff')),
        isEmpty,
      );
      // Someone else's posts stay.
      expect(c.read(browsableBusinessesProvider).any((Business b) => b.id == 'p01'), isTrue);
      expect(tester.takeException(), isNull);
    });

    testOnPhone('FA 5.6: nobody is told of a post its owner took down, nor a developer of their own', (
      WidgetTester tester,
    ) async {
      await openAs(tester, false);
      int staffNotes(String id) =>
          notesFor(tester, id).where((AppNotification n) => n.title.startsWith('LCM staff')).length;
      expect((await containerOf(tester).read(listingWritesProvider).remove(shelfId)).succeeded, isTrue);
      await asDeveloper(tester, () => demoApi(tester).setListingListed(shelfRow, listed: false, reason: why));
      await asDeveloper(
        tester,
        () async => (await demoApi(tester).deleteListing(shelfRow, shelf, reason: why)).problemOrNull,
      );
      expect(staffNotes(demoStudentId), 0);

      // One staff had taken down is another matter: its seller knows of it, so they hear the end of it.
      const String mouse = 'Logitech MX Master 2S mouse';
      await asDeveloper(tester, () => demoApi(tester).setListingListed('student-e8', listed: false, reason: why));
      await asDeveloper(tester, () => demoApi(tester).setListingListed('student-e8', listed: false, reason: why));
      expect(staffNotes(demoStudentId), 1, reason: 'pressed twice, told once');
      await asDeveloper(
        tester,
        () async => (await demoApi(tester).deleteListing('student-e8', mouse, reason: why)).problemOrNull,
      );
      expect(notesFor(tester, demoStudentId).last.body, '$mouse · it is gone for good. $why');
      expect(staffNotes(demoStudentId), 1);

      await become(tester, demoDeveloperId);
      final String own = post(tester, title: 'A developer\'s own');
      expect(await demoApi(tester).closeRequest('student-$own', reason: why), isNull);
      expect(staffNotes(demoDeveloperId), 0);
      await toastGone(tester);
    });

    onBoth('A5.6: on Account a listing LCM staff took down says so and asks nothing; one its seller deleted does', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop);
      expect((await containerOf(tester).read(listingWritesProvider).remove('e8')).succeeded, isTrue);
      await asDeveloper(tester, () => demoApi(tester).setListingListed(shelfRow, listed: false, reason: why));
      await openAddress(tester, RoutePaths.account);
      String state(String id) => tester.widget<LcmBadge>(keyed('account-down-state-$id')).label;
      expect(state(shelfId), 'Taken down by LCM staff');
      expect(keyed('account-sale-ask-$shelfId'), findsNothing);
      expect(state('e8'), 'Deleted');
      expect(keyed('account-sale-ask-e8'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await toastGone(tester);
    });

    onBoth('A5.4: a reason of 300 characters is shown whole in the bell', (WidgetTester tester, bool laptop) async {
      await openAs(tester, laptop);
      final String long = ('The photos show another shelf. ' * 12).substring(0, 299).padRight(300, '!');
      await asDeveloper(tester, () => demoApi(tester).setListingListed(shelfRow, listed: false, reason: long));
      final AppNotification told =
          await expectInBell(tester, 'LCM staff took down your\u00A0listing', newestFor(tester, demoStudentId).$2);
      expect(told.body, '$shelf: $long');
      final RenderParagraph drawn = tester.renderObject<RenderParagraph>(
        find.descendant(of: bodyInBell(told.body), matching: find.byType(RichText)),
      );
      expect((drawn.maxLines, drawn.didExceedMaxLines), (null, false));
      // Read, it is still whole.
      containerOf(tester).read(notificationsStoreProvider.notifier).markRead(told.id);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(bodyInBell(told.body)).maxLines, isNull);
    });

    testOnPhone('the switch "Staff decisions" holds the banner and the count back, not the notice', (
      WidgetTester tester,
    ) async {
      await openAs(tester, false);
      containerOf(tester).read(notificationSwitchProvider(NotificationKind.approvals).notifier).set(on: false);
      final int before = containerOf(tester).read(unreadNotificationCountProvider);
      await asDeveloper(tester, () => demoApi(tester).setListingListed(shelfRow, listed: false, reason: why));
      expect(containerOf(tester).read(unreadNotificationCountProvider), before);
      expect(newestFor(tester, demoStudentId).$1, 'LCM staff took down your\u00A0listing');
    });
  });

  group('an auction', () {
    const String asked = 'This auction has bids. Use Cancel auction, which tells its bidders.';

    void putAuction(WidgetTester tester, {int bids = 2}) =>
        containerOf(tester).read(postedListingsProvider.notifier).add(
              Listing(
                id: 'new-1',
                title: 'Brass lamp',
                price: 20,
                categorySlug: 'other',
                condition: ListingCondition.good,
                description: 'Solid brass.',
                seller: currentStudent,
                pickupSpot: '',
                postedAt: appTestNow,
                photoCount: 1,
                auction: Auction(
                  currentBid: 25,
                  bidCount: bids,
                  endsAt: appTestNow.add(const Duration(days: 2)),
                ),
              ),
            );

    onBoth('FA 5.6: with bids it is not unlisted, in the server\'s words; canceled, its seller and bidders are told', (
      WidgetTester tester,
      bool laptop,
    ) async {
      // Noam bids on it.
      await openAs(tester, laptop, id: demoOwnerId);
      putAuction(tester);
      expect(
        (await containerOf(tester).read(listingWritesProvider).bid('new-1', 30, seenTopBid: 25)).succeeded,
        isTrue,
      );
      await become(tester, demoDeveloperId);
      await openDeveloperEntry(tester);
      laptop ? await go(tester, DeskSection.listings) : await openSection(tester, DashSection.listings);
      // The invented auction and the student's own are refused alike.
      for (final (String words, String row) in <(String, String)>[
        ('headphones', 'item-7'),
        ('brass lamp', 'student-new-1'),
      ]) {
        await typeIn(tester, 'dash-listings-search', words);
        await click(tester, 'dash-listings-search-go');
        await click(tester, 'dash-listing-unlist-$row');
        await typeIn(tester, 'dash-unlist-reason', why);
        await click(tester, 'dash-unlist-confirm');
        expect(find.text(keepLastTwo(asked)), findsOneWidget);
        await click(tester, 'dash-unlist-cancel');
        expect(chipWords(tester, 'dash-listing-status-$row'), 'Up');
      }
      expect((await demoApi(tester).previewDeleteListing('item-7')).problemOrNull!.sentence,
          'This auction has bids. Cancel it first, which tells its bidders, or wait until it has closed.');

      await click(tester, 'dash-listing-cancel-auction-student-new-1');
      await typeIn(tester, 'dash-cancel-auction-reason', 'The seller asked us to.');
      await click(tester, 'dash-cancel-auction-confirm');
      await toastGone(tester);
      expect(newestFor(tester, demoOwnerId), (
        'An auction you bid on was canceled',
        'Brass lamp · your bid no longer counts',
        RoutePaths.listing('new-1'),
        NotificationKind.auctions,
      ));
      await become(tester, demoStudentId);
      expect(newestFor(tester, demoStudentId), (
        'LCM staff canceled your auction',
        'Brass lamp · its bidders were told. The seller asked us to.',
        RoutePaths.listing('new-1'),
        NotificationKind.auctions,
      ));
      await openAddress(tester, RoutePaths.listing('new-1'));
      expect(textOf(tester, 'detail-unavailable-words'), startsWith('LCM staff canceled this auction'));
      expect(
        notesFor(tester, demoStudentId).any((AppNotification n) => n.title == 'LCM staff took down your\u00A0listing'),
        isFalse,
        reason: 'told once',
      );
    });

    testOnPhone('A4.4: canceled and then deleted, its seller reads the delete\'s own reason; no bidder reads one', (
      WidgetTester tester,
    ) async {
      await openAs(tester, false, id: demoOwnerId);
      putAuction(tester);
      expect(
        (await containerOf(tester).read(listingWritesProvider).bid('new-1', 30, seenTopBid: 25)).succeeded,
        isTrue,
      );
      const String private = 'The seller is under review.';
      await become(tester, demoDeveloperId);
      expect(await demoApi(tester).cancelAuction('student-new-1', private, sellerReadsReason: true), isNull);
      expect(newestFor(tester, demoStudentId).$2, 'Brass lamp · its bidders were told. $private');
      final int bidders = notesFor(tester, demoOwnerId).length;
      expect((await demoApi(tester).deleteListing('student-new-1', 'Brass lamp', reason: why)).problemOrNull, isNull);
      expect(newestFor(tester, demoStudentId), (
        'LCM staff removed your\u00A0listing',
        'Brass lamp · it is gone for good. $why',
        '',
        NotificationKind.approvals,
      ));
      expect(notesFor(tester, demoStudentId).any((AppNotification n) => n.body.contains(private)), isFalse);
      expect(notesFor(tester, demoOwnerId), hasLength(bidders - 1), reason: 'theirs went with the listing');
      for (final AppNotification n in containerOf(tester).read(notificationsStoreProvider)) {
        if (n.recipientId != demoStudentId) {
          expect(n.body, allOf(isNot(contains(private)), isNot(contains(why))));
        }
      }
      await toastGone(tester);
    });

    testOnPhone('A4.3: a cancel whose sheet promised it private, and one by closing the account, give no reason', (
      WidgetTester tester,
    ) async {
      await openAs(tester, false, id: demoDeveloperId);
      putAuction(tester);
      expect(await demoApi(tester).cancelAuction('student-new-1', 'Under review.', sellerReadsReason: false), isNull);
      expect(newestFor(tester, demoStudentId).$2, 'Brass lamp · its bidders were told');
      putAuction(tester);
      expect(await demoApi(tester).setStudentClosed(demoStudentId, closed: true), isNull);
      expect(newestFor(tester, demoStudentId).$1, 'LCM staff canceled your auction');
      expect(newestFor(tester, demoStudentId).$2, 'Brass lamp · its bidders were told');
      await toastGone(tester);
    });

    testOnPhone('CM4: a student whose auction has bids is not deleted, in the server\'s words, until it is canceled', (
      WidgetTester tester,
    ) async {
      await openAs(tester, false, id: demoDeveloperId);
      putAuction(tester);
      const String words = 'This student has an open auction with bids. Cancel it first, which tells its bidders, or '
          'wait until it has closed.';
      expect((await demoApi(tester).previewDeleteStudent(demoStudentId)).problemOrNull!.sentence, words);
      expect(
        (await demoApi(tester).deleteStudent(demoStudentId, demoStudent.username)).problemOrNull!.sentence,
        words,
      );
      expect(containerOf(tester).read(listingByIdProvider('new-1')), isNotNull);
      expect(
        await demoApi(tester).cancelAuction('student-new-1', 'The seller asked us to.', sellerReadsReason: true),
        isNull,
      );
      expect((await demoApi(tester).deleteStudent(demoStudentId, demoStudent.username)).problemOrNull, isNull);
      expect(containerOf(tester).read(allListingsProvider).any((Listing l) => l.id == 'new-1'), isFalse);
      await tester.pumpAndSettle();
    });

    testOnPhone('FA 5.6: one nobody bid on is unlisted like any listing; a student who bookmarked it is told', (
      WidgetTester tester,
    ) async {
      await openAs(tester, false);
      putAuction(tester, bids: 0);
      await become(tester, demoOwnerId);
      containerOf(tester).read(savedListingIdsProvider.notifier).toggle('new-1');
      await tester.pumpAndSettle();
      await asDeveloper(tester, () => demoApi(tester).setListingListed('student-new-1', listed: false, reason: why));
      expect(newestFor(tester, demoStudentId).$1, 'LCM staff took down your\u00A0listing');
      expect(newestFor(tester, demoOwnerId).$1, 'An auction you follow was canceled');
      expect(containerOf(tester).read(listingByIdProvider('new-1'))!.auction!.state, AuctionState.canceled);
      await openAddress(tester, RoutePaths.listing('new-1'));
      expect(textOf(tester, 'detail-unavailable-words'),
          'LCM staff took this listing down. It is gone for good in 30 days.');
      await become(tester, demoDeveloperId);
      expect((await demoApi(tester).setListingListed('student-new-1', listed: true))!.sentence,
          'An unlisted auction cannot be put back: its auction is over. The seller can post it again.');
      await toastGone(tester);
    });
  });

  group('a service off the hub, on its owner\'s business dashboard', () {
    onBoth('M5: LCM staff took it down: the dashboard says so; one its owner unlisted reads as before', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop, id: demoDeveloperId);
      expect(await demoApi(tester).setServiceListed('student-p01', listed: false, reason: why), isNull);
      await become(tester, demoOwnerId);
      await openAddress(tester, RoutePaths.business);
      laptop ? await goBiz(tester, BizSection.services) : await openBizSection(tester, BizSection.services);
      expect(
        textOf(tester, 'biz-service-means-p01'),
        'LCM staff took this service down. Students who bookmarked it can open it for 30 more days; then it is '
        'deleted for good.',
      );
      expect(textOf(tester, 'biz-service-means-p04'), startsWith('Unlisted since 17 Sep 2026. Students who'));
      expect(tester.takeException(), isNull);

      // "Needs you" names who did it too, and still not for the one its owner unlisted.
      final List<String> needs = <String>[
        for (final MyNeed n in needsOf(containerOf(tester).read(myBusinessProvider)!.businessOrNull!, appTestNow))
          if (n.kind == MyNeedKind.unlisted) n.words.replaceAll('\u00A0', ' '),
      ];
      expect(needs, unorderedEquals(<String>[
        'LCM staff took Dorm Room Haircuts down: 30 days left, then it is deleted for good.',
        'Finals Week Coffee Runs is unlisted: 18 days left, then it is deleted for good.',
      ]));

      // Put back, and unlisted by its owner this time: the words are the owner's own again.
      await become(tester, demoDeveloperId);
      expect(await demoApi(tester).setServiceListed('student-p01', listed: true), isNull);
      await become(tester, demoOwnerId);
      expect(await containerOf(tester).read(myBusinessApiProvider).delist('p01'), isNull);
      containerOf(tester).read(appRouterProvider).go(RoutePaths.home);
      await tester.pumpAndSettle();
      await openAddress(tester, RoutePaths.business);
      laptop ? await goBiz(tester, BizSection.services) : await openBizSection(tester, BizSection.services);
      expect(textOf(tester, 'biz-service-means-p01'), startsWith('Unlisted since 29 Sep 2026. Students who'));
      await toastGone(tester);
    });
  });

  group('the student\'s only service taken down', () {
    onBoth('Account says there is none listed now and where it is; the bell has no tick beside it', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop);
      await openAddress(tester, RoutePaths.account);
      /// The quiet row's words, once the page is scrolled down to it.
      Future<String> quiet() async {
        final Finder row = find.byKey(const Key('account-no-services'));
        await tester.scrollUntilVisible(row, 240,
            scrollable: find.descendant(of: find.byType(AccountScreen), matching: find.byType(Scrollable)).first);
        await tester.pumpAndSettle();
        final RichText words = tester.widget(find.descendant(of: row, matching: find.byType(RichText)));
        return words.text.toPlainText().replaceAll('\u00A0', ' ');
      }

      expect(await quiet(), 'No services yet. Yours will show here.');

      containerOf(tester).read(serviceStoreProvider.notifier).add(
            Business(
              id: 'mine-1',
              name: 'Desk Repairs',
              category: BusinessCategory.barbers,
              ownerId: demoStudentId,
              ownerName: demoStudent.displayName,
              tenantId: demoStudent.tenantId,
              description: 'I fix desks.',
              priceNote: r'$10',
              hours: 'Evenings',
              area: 'Dorm lobby',
              vouchCount: 0,
              createdAt: appTestNow.subtract(const Duration(days: 3)),
            ),
          );
      await tester.pumpAndSettle();
      await asDeveloper(tester, () => demoApi(tester).setServiceListed('student-mine-1', listed: false, reason: why));
      await toastGone(tester);
      await openAddress(tester, RoutePaths.account);
      expect(await quiet(), 'No listed services right now. The Business dashboard shows what is unlisted.');
      expect(textOf(tester, 'account-business-dashboard-summary'), startsWith('1 unlisted.'));

      final AppNotification told =
          await expectInBell(tester, 'LCM staff took down your\u00A0service', 'Desk Repairs: $why');
      final Finder row = find.byKey(Key('notification-${told.id}'));
      expect(find.descendant(of: row, matching: find.byIcon(AppIcons.takeDown)), findsOneWidget);
      expect(find.descendant(of: row, matching: find.byIcon(AppIcons.approve)), findsNothing);
      expect(tester.takeException(), isNull);
      await toastGone(tester);
    });

    test('the bell\'s icon: every notice of a post taken down or removed, and no other staff decision', () {
      AppNotification said(String title, {NotificationKind kind = NotificationKind.approvals}) => AppNotification(
            id: '1',
            recipientId: demoStudentId,
            kind: kind,
            title: title,
            body: 'Oak desk',
            route: '',
            at: appTestNow,
          );
      for (final NoticePost? post in <NoticePost?>[...NoticePost.values, null]) {
        expect(noticeIcon(said(staffTookDownWords(post, 'Oak desk').first)), AppIcons.takeDown);
        expect(noticeIcon(said(staffDeletedWords(post, 'Oak desk').first)), AppIcons.takeDown);
      }
      expect(noticeIcon(said(serviceApprovedTitle)), AppIcons.approve);
      // The notice a restore takes back is known by its words, whose last two are held together.
      for (final String title in <String>[
        'LCM staff took down your\u00A0listing',
        'LCM staff took down your\u00A0service',
        'LCM staff closed your Looking For\u00A0post',
      ]) {
        expect(isStaffTookDown(said(title), ''), isTrue, reason: title);
        expect(isStaffAgainstPost(said(title)), isTrue, reason: title);
      }
      expect(isStaffTookDown(said('LCM staff removed your\u00A0listing'), ''), isFalse);
      expect(isStaffAgainstPost(said('LCM staff removed your\u00A0listing')), isTrue);
      expect(noticeIcon(said('LCM staff canceled your auction', kind: NotificationKind.auctions)), AppIcons.bids);
    });
  });

  group('deleting a service for good, on the practice dashboard', () {
    testOnPhone('the preview counts its bookmarks and its ratings, as the server does, and so does the delete', (
      WidgetTester tester,
    ) async {
      await openAs(tester, false, id: demoDeveloperId);
      final int ratings = containerOf(tester)
          .read(demoServiceRatingsProvider)
          .where((DemoServiceRating r) => r.serviceId == 'p01')
          .length;
      final int bookmarks = notesFor(tester, demoOwnerId)
          .where((AppNotification n) =>
              n.kind == NotificationKind.bookmarks && n.route == RoutePaths.service('p01'))
          .length;
      expect(ratings, greaterThan(0));
      expect(bookmarks, greaterThan(0));
      final List<PurgeCount> counts =
          (await demoApi(tester).previewDeleteService('student-p01')).valueOrNull!.counts;
      expect(<String>[for (final PurgeCount c in counts) c.what],
          <String>['messages', 'conversations', 'bookmarks', 'ratings', 'services']);
      expect(counts, containsAll(<PurgeCount>[PurgeCount('bookmarks', bookmarks), PurgeCount('ratings', ratings)]));
      expect(
        (await demoApi(tester).deleteService('student-p01', 'Dorm Room Haircuts', reason: why)).valueOrNull!.counts,
        counts,
      );
      await toastGone(tester);
    });
  });

  group('a rating the student reported', () {
    /// The one the demo owner reported, of his Dorm Room Haircuts (features/businesses/data/demo_service_ratings.dart).
    const String reported = 'rating-29';
    const String service = 'Dorm Room Haircuts';

    onBoth('FA 5.6: kept, by the dashboard\'s Keep: its reporter is told, and the notice opens the ratings', (
      WidgetTester tester,
      bool laptop,
    ) async {
      dashNow = appTestNow;
      laptop ? await openDeveloperDesktop(tester) : await openDeveloperPhone(tester);
      laptop ? await go(tester, DeskSection.ratings) : await openSection(tester, DashSection.ratings);
      await click(tester, 'dash-rating-keep-$reported');
      await toastGone(tester);
      expect(newestFor(tester, demoOwnerId), (
        'Staff kept the rating you reported',
        service,
        RoutePaths.serviceRatings('p01'),
        NotificationKind.ratings,
      ));
      await become(tester, demoOwnerId);
      await openAddress(tester, RoutePaths.notifications);
      expect(find.text('Staff kept the rating you reported'), findsOneWidget);
      await openNote(tester, notesFor(tester, demoOwnerId).last);
      expect(find.text(service), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testOnPhone('FA 5.6: removed, then put back: the bell says what is true, and never who wrote it or why', (
      WidgetTester tester,
    ) async {
      await openAs(tester, false, id: demoDeveloperId);
      expect(await demoApi(tester).removeRating(reported, 'It names a student.'), isNull);
      final List<AppNotification> told = notesFor(tester, demoOwnerId);
      expect((told.last.title, told.last.body), ('Staff removed the rating you reported', service));
      expect(await demoApi(tester).restoreRating(reported), isNull);
      final List<String> titles = <String>[for (final AppNotification n in notesFor(tester, demoOwnerId)) n.title];
      expect(titles, isNot(contains('Staff removed the rating you reported')));
      expect(titles.last, 'Staff kept the rating you reported');
      expect(notesFor(tester, demoOwnerId).any((AppNotification n) => n.body.contains('names a student')), isFalse);
      // The report is decided: there is nothing left to keep.
      expect((await demoApi(tester).keepRating(reported))!.sentence, 'This rating has no open report.');
    });

    testOnPhone('FA 5.6: a rating of the student: "A rating about you", which opens the ratings about them', (
      WidgetTester tester,
    ) async {
      await openAs(tester, false);
      final RatingsStore ratings = containerOf(tester).read(ratingsStoreProvider.notifier);
      final Rating mine = containerOf(tester)
          .read(ratingsStoreProvider)
          .firstWhere((Rating r) => r.ratedId == demoStudentId && !r.removed);
      expect(ratings.report(mine.id, reporterId: demoStudentId, at: appTestNow), isTrue);
      await asDeveloper(tester, () => demoApi(tester).keepRating(mine.id));
      final AppNotification told =
          await expectInBell(tester, 'Staff kept the rating you reported', 'A rating about you');
      expect(told.route, RoutePaths.myRatings);

      // Reported again and removed: the writer has their own notice; put back, "kept" stands in for "removed".
      expect(ratings.report(mine.id, reporterId: demoStudentId, at: appTestNow), isTrue);
      await asDeveloper(tester, () => demoApi(tester).removeRating(mine.id, 'Not about a sale.'));
      expect(newestFor(tester, demoStudentId).$1, 'Staff removed the rating you reported');
      await asDeveloper(tester, () => demoApi(tester).restoreRating(mine.id));
      expect(newestFor(tester, demoStudentId).$1, 'Staff kept the rating you reported');
      expect(containerOf(tester).read(ratingsStoreProvider.notifier).byId(mine.id)!.reportedAt, isNull);
      // One nobody reported is decided without a word to the rated student.
      final int before = notesFor(tester, demoStudentId).length;
      await asDeveloper(tester, () => demoApi(tester).removeRating(mine.id, 'Not about a sale.'));
      expect(notesFor(tester, demoStudentId), hasLength(before));
    });
  });

  testOnPhone('A4.5: a rating put back takes its writer\'s notice, and the reason in it, away', (
    WidgetTester tester,
  ) async {
    await openAs(tester, false, id: demoDeveloperId);
    containerOf(tester)
        .read(demoServiceRatingsProvider.notifier)
        .rate(serviceId: 'b01', raterId: demoStudentId, stars: 2);
    final DemoServiceRating mine = containerOf(tester)
        .read(demoServiceRatingsProvider)
        .firstWhere((DemoServiceRating r) => r.raterId == demoStudentId && r.serviceId == 'b01');
    final int before = notesFor(tester, demoStudentId).length;
    expect(await demoApi(tester).removeRating(mine.id, 'It names a student'), isNull);
    final (String first, String second, String page, _) = newestFor(tester, demoStudentId);
    expect((first, page), ('Staff removed your rating', RoutePaths.serviceRatings(mine.serviceId)));
    expect(second, endsWith(': It names a student.'), reason: 'one full stop, though staff typed none');
    expect(await demoApi(tester).restoreRating(mine.id), isNull);
    expect(notesFor(tester, demoStudentId), hasLength(before));
  });

  group('a chat about something that is gone', () {
    onBoth('FA 4.8: 30 days after its listing was taken down the chat\'s title says so, and the chat stays', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop);
      final Conversation chat = containerOf(tester)
          .read(chatArchiveProvider)
          .all
          .firstWhere((Conversation c) => c.subject.kind == ChatSubjectKind.item && c.subject.title.contains('fridge'));
      await openAddress(tester, RoutePaths.chat(chat.id));
      expect(find.text('Item · ${chat.subject.title}'), findsWidgets);
      containerOf(tester).read(demoClockOffsetProvider.notifier).jumpAhead();
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: keyed('chat-subject'), matching: find.text('Item no longer available')),
        findsOneWidget,
      );
      containerOf(tester).read(appRouterProvider).go(RoutePaths.chats);
      await tester.pumpAndSettle();
      expect(find.text('Item no longer available', skipOffstage: false), findsWidgets);
      expect(tester.takeException(), isNull);
      await toastGone(tester);
    });

    onBoth('M6a: 30 days after a meal\'s release time its chat\'s title says so, and the chat stays', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await openAs(tester, laptop);
      final MealsApi meals = containerOf(tester).read(mealsApiProvider);
      final MealOffer lunch = (await meals.today()).value!.offers.first;
      expect(await meals.claim(lunch.id), isA<Succeeded>());
      final String chat = (await meals.today()).value!.myClaims.single.conversationId!;
      await tester.pumpAndSettle();
      await openAddress(tester, RoutePaths.chat(chat));
      Finder title(String words) =>
          find.descendant(of: keyed('chat-subject'), matching: find.text(words, skipOffstage: false));
      expect(title('Meal · Lunch, Tue 29 Sep'), findsOneWidget);

      // Its release time is 4:30 PM, so at noon 30 days on it is not past them yet.
      await daysOn(tester, 30);
      expect(title('Meal · Lunch, Tue 29 Sep'), findsOneWidget);
      await daysOn(tester, 30.25);
      expect(title('Meal no longer available'), findsOneWidget);
      containerOf(tester).read(appRouterProvider).go(RoutePaths.chats);
      await tester.pumpAndSettle();
      expect(textOf(tester, 'chat-subject-$chat'), 'Meal no longer available');

      // The clock set back brings its name back; a jump ahead in Settings takes it away again.
      containerOf(tester).read(demoClockOffsetProvider.notifier).backToReal();
      await tester.pumpAndSettle();
      expect(textOf(tester, 'chat-subject-$chat'), 'Meal · Lunch, Tue 29 Sep');
      containerOf(tester).read(demoClockOffsetProvider.notifier).jumpAhead();
      await tester.pumpAndSettle();
      expect(textOf(tester, 'chat-subject-$chat'), 'Meal no longer available');
      expect(tester.takeException(), isNull);
      await toastGone(tester);
    });
  });
}
