// The ratings ABOUT the signed-in student (features/account/presentation/ratings_about_me_screen.dart), opened from
// their rating on the Account page (rules approved 2026-12-14): their rating in all, each rating's stars with their
// word, its text, its date and what it was for, no names, where ratings come from said plainly, and Report, which
// asks first ("Reported" once sent, the row keeping its height); its laptop layout; and each made-up rating with a
// request of its own. Also the Looking For settle page's side of one voice: its optional text, the line saying a new
// rating replaces the earlier one, and a settle that goes through with no rating when staff removed the earlier one.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/util/words.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/rating_line.dart';
import 'package:lcm/features/account/presentation/ratings_about_me_screen.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/auth/data/ratings_about_me.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/core/demo/demo_simulation.dart';

import '../../support/accounts.dart';
import '../../support/dashboard_driver.dart' show openAddress, rowIds, testOnDesktop, useWindow;
import '../../support/pump_app.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(keyed(key));
  await tester.pumpAndSettle();
  await tester.tap(keyed(key));
  await tester.pumpAndSettle();
}

/// The ratings the page lists, top to bottom.
List<String> listed(WidgetTester tester) =>
    rowIds(tester, 'my-rating-', without: <String>['report', 'reported', 'for-']);

void main() {
  testOnPhone('Account → the rating → the ratings about you: in all, each one, what it was for, no names', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    // Near the top of the page, under the name: on the screen as the page opens.
    await tester.tap(keyed('account-rating-open'));
    await tester.pumpAndSettle();
    expect(find.byType(RatingsAboutMeScreen), findsOneWidget);
    expect(titlePill(myRatingsTitle), findsOneWidget);
    final Finder summary = find.descendant(of: keyed('my-ratings-summary'), matching: find.byType(RatingLine));
    expect(tester.widget<RatingLine>(summary).words, '4.7 from 3 students');
    final List<String> ids = listed(tester);
    expect(ids, hasLength(3));
    // Newest first: the boxes, then the airport ride, then the calculator.
    expect(
      find.text('For the Looking For post “Help carrying boxes to the dorm”', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.text(keepLastTwo('Helped me move two boxes up four flights. Very kind.'), skipOffstage: false),
      findsOneWidget,
    );
    expect(tester.getTopLeft(find.textContaining('Help carrying boxes', skipOffstage: false).first).dy,
        lessThan(tester.getTopLeft(find.textContaining('Borrow a graphing calculator', skipOffstage: false).first).dy));
    // No names in the list; the page says plainly where each rating comes from, and promises nothing more.
    for (final String name in <String>['Moshe Kaplowitz', 'moshe.kaplowitz', 'Shmuel Tessler', 'Avi Lerner']) {
      expect(find.textContaining(name, skipOffstage: false), findsNothing, reason: name);
    }
    expect(find.text(myRatingsNoteWords, skipOffstage: false), findsOneWidget);
    expect(find.textContaining('Nobody but', skipOffstage: false), findsNothing);

    final double before = tester.getSize(keyed('my-rating-${ids.first}')).height;
    await tapKey(tester, 'my-rating-report-${ids.first}');
    expect(find.text(reportRatingQuestion), findsOneWidget);
    await tester.tap(keyed('my-rating-report-confirm'));
    await tester.pumpAndSettle();
    expect(keyed('my-rating-reported-${ids.first}'), findsOneWidget);
    expect(tester.getSize(keyed('my-rating-${ids.first}')).height, before, reason: 'the row keeps its height');
    expect(containerOf(tester).read(ratingsStoreProvider.notifier).byId(ids.first)!.reportedAt, isNotNull);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testOnPhone('a student nobody rated: the list says so, and how a rating comes', (WidgetTester tester) async {
    final StoredAccount sara = testAccount();
    await pumpApp(tester, sessionId: sara.account.id, stored: storedAccounts(<StoredAccount>[sara]));
    await openAddress(tester, RoutePaths.myRatings);
    // Said once, where the rating would be; no empty list under it.
    expect(find.text(myRatingsEmptyWords), findsOneWidget);
    expect(find.descendant(of: keyed('my-ratings-summary'), matching: find.text(myRatingsEmptyWords)), findsOneWidget);
    expect(find.text(myRatingsNoteWords), findsOneWidget);
  });

  testOnDesktop('in a laptop\'s window: the rating in a panel, the ratings in a table beside it, each its own post', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoOwnerId);
    await useWindow(tester, const Size(1440, 900));
    await openAddress(tester, RoutePaths.myRatings);
    expect(keyed('my-ratings-table'), findsOneWidget);
    final Rect summary = tester.getRect(keyed('my-ratings-summary'));
    final Rect table = tester.getRect(keyed('my-ratings-table'));
    expect(summary.right, lessThan(table.left), reason: 'side by side');
    expect(table.width, greaterThan(600));
    // The demo business owner's five ratings, each for a request of its own.
    final List<String> ids = listed(tester);
    expect(ids, hasLength(5));
    // The For column holds what each was for and its title, in quotes: "Looking For post “...”".
    final Set<String> fors = <String>{
      for (final String id in ids)
        tester.widget<DeskClip>(find.descendant(of: keyed('my-rating-for-$id'), matching: find.byType(DeskClip))).text,
    };
    expect(fors, hasLength(5));
    expect(fors.every((String f) => f.startsWith('Looking For post “') && f.endsWith('”')), isTrue, reason: '$fors');
    await tapKey(tester, 'my-rating-report-${ids.first}');
    expect(find.text(reportRatingQuestion), findsOneWidget);
    // The question quotes the rating it is about: its stars in words and its date.
    expect(find.descendant(of: keyed('confirm-quote'), matching: find.textContaining('stars, ')), findsOneWidget);
    await tapKey(tester, 'my-rating-report-confirm');
    expect(keyed('my-rating-reported-${ids.first}'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testOnPhone('the list says it plainly when it cannot load, and offers Try again', (WidgetTester tester) async {
    await pumpApp(
      tester,
      signedIn: true,
      overrides: [ratingsAboutMeApiProvider.overrideWithValue(_Failing())],
    );
    await openAddress(tester, RoutePaths.myRatings);
    expect(keyed('my-ratings-problem'), findsOneWidget);
    expect(keyed('my-ratings-retry'), findsOneWidget);
  });

  testOnPhone('settling with a student rated before says the new rating replaces the earlier one; the words are kept',
      (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    final BountyWrites writes = containerOf(tester).read(bountyWritesProvider);
    final Outcome posted = writes.post(
      const BountyDraft(title: 'Ride to the train', kind: BountyKind.item, categoryId: 'other', details: 'Sunday morning.', budget: '5'),
    );
    final String id = (posted as Succeeded).id!;
    // A simulated student claims it a few seconds later.
    await tester.pump(simulatedClaimDelay);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    final Bounty b = containerOf(tester).read(allBountiesProvider).singleWhere((Bounty b) => b.id == id);
    final String helper = b.claims.single.claimantId;
    // Yoni rated that student once before.
    containerOf(tester).read(ratingsStoreProvider.notifier).add(
          Rating(raterId: demoStudentId, ratedId: helper, stars: 3, bountyId: 'lf-before', at: appTestNow),
        );
    await openAddress(tester, RoutePaths.settleBounty(id));
    expect(keyed('settle-replaces'), findsNothing, reason: 'nobody chosen yet');
    await tapKey(tester, 'settle-claimant-$helper');
    expect(keyed('settle-replaces'), findsOneWidget);
    await tapKey(tester, 'settle-star-5');
    await tester.enterText(keyed('settle-text'), 'On time and friendly.');
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(keyed('settle-text-count')).data, '21 of 300');
    await tapKey(tester, 'settle-submit');
    final Rating now = containerOf(tester).read(ratingsStoreProvider.notifier).between(demoStudentId, helper)!;
    expect(now.stars, 5);
    expect(now.body, 'On time and friendly.');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testOnPhone('settling with a student whose earlier rating staff removed goes through, adding no rating', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    final BountyWrites writes = containerOf(tester).read(bountyWritesProvider);
    final Outcome posted = writes.post(
      const BountyDraft(title: 'Ride to the train', kind: BountyKind.item, categoryId: 'other', details: 'Sunday morning.', budget: '5'),
    );
    final String id = (posted as Succeeded).id!;
    await tester.pump(simulatedClaimDelay);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    final Bounty b = containerOf(tester).read(allBountiesProvider).singleWhere((Bounty b) => b.id == id);
    final String helper = b.claims.single.claimantId;
    // Yoni rated that student once before, and staff removed it.
    final RatingsStore store = containerOf(tester).read(ratingsStoreProvider.notifier)
      ..add(Rating(raterId: demoStudentId, ratedId: helper, stars: 1, bountyId: 'lf-before', at: appTestNow));
    store.remove(personRatingId(demoStudentId, helper), reason: 'Rude words.', by: 'lander.staff', at: appTestNow);
    final int before = starsFor(helper, containerOf(tester).read(ratingsStoreProvider)).length;

    await openAddress(tester, RoutePaths.settleBounty(id));
    await tapKey(tester, 'settle-claimant-$helper');
    // The page says so, with staff's reason, and asks for no stars.
    expect(tester.widget<Text>(keyed('settle-rating-removed')).data, contains('Rude words.'));
    expect(keyed('settle-star-5'), findsNothing);
    await tapKey(tester, 'settle-submit');
    final Bounty settled = containerOf(tester).read(allBountiesProvider).singleWhere((Bounty b) => b.id == id);
    expect(settled.status, BountyStatus.settled);
    expect(settled.stars, isNull);
    // No rating added; the removed one stays removed.
    expect(starsFor(helper, containerOf(tester).read(ratingsStoreProvider)), hasLength(before));
    expect(store.between(demoStudentId, helper)!.removed, isTrue);
    expect(find.text('Settled with ${b.claims.single.claimantName}. No rating was added.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}

class _Failing implements RatingsAboutMeApi {
  @override
  Future<RatingsAboutMeAnswer> load({String? cursor}) async =>
      const RatingsAboutMeNotLoaded(RatingsProblem('LCM did not answer. Try again in a moment.', canRetry: true));

  @override
  Future<Outcome> report(String ratingId) async => const Failed(FailureReason.serviceDown);
}
