// Widget tests for posting a listing: the way in from Account, the form's live preview, the greyed button, and
// the listing that lands on Home (kept in the phone's memory: there is no backend yet).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/post_listing_screen.dart';

import '../../support/pump_app.dart';
import 'home_screen_test.dart' show homeScroll;

/// The form's own scroll view.
Finder formScroll() => find.descendant(of: find.byType(PostListingScreen), matching: find.byType(Scrollable)).first;

/// Scrolls the form until [target] is fully on the screen, clear of the glass header at the top and the
/// pinned bar at the bottom, and of the soft edge beside each (the form scrolls under both, so "visible to the
/// scroll view" is not enough).
Future<void> scrollFormTo(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    // Not built yet, so it is somewhere above or below. Go back to the top, then search downwards.
    await tester.drag(formScroll(), const Offset(0, 4000), warnIfMissed: false);
    await tester.pumpAndSettle();
  }
  await tester.scrollUntilVisible(target, 300, scrollable: formScroll());
  await tester.pumpAndSettle();
  const double headerBottom = phoneSafeTop + AppMetrics.headerHeight + AppMetrics.chromeFade;
  final double barTop = phoneSize.height - phoneSafeBottom - 120 - AppMetrics.chromeFade;
  final Rect rect = tester.getRect(target);
  double nudge = 0;
  if (rect.bottom > barTop) nudge = barTop - rect.bottom - AppSpace.s24;
  if (rect.top < headerBottom) nudge = headerBottom - rect.top + AppSpace.s24;
  if (nudge != 0) {
    await tester.drag(formScroll(), Offset(0, nudge), warnIfMissed: false);
    await tester.pumpAndSettle();
  }
}

bool postEnabled(WidgetTester tester) =>
    tester.widget<MainButton>(find.byKey(const Key('post-submit'))).onPressed != null;

/// Opens the form the way a student does while the Post circle is off: Account, then "Post a listing".
Future<void> openForm(WidgetTester tester) async {
  await pumpApp(tester, signedIn: true);
  await tester.tap(find.byKey(const Key('shell-account')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('account-post')));
  await tester.pumpAndSettle();
}

void main() {
  testOnPhone('Post a listing opens the form over the tabs, with Cancel, what is still needed, and the button', (
    WidgetTester tester,
  ) async {
    await openForm(tester);
    expect(titlePill('New listing'), findsOneWidget);
    expect(find.byKey(const Key('post-cancel')), findsOneWidget);
    // SRS slice 2 (4.1.1): the button is never grey; pressing it with something missing names each wrong field.
    expect(postEnabled(tester), isTrue);
    expect(find.text('Still needed: a title, a category and a price, or Free.'), findsOneWidget);
    // There is nothing to delete on a new listing.
    expect(find.byKey(const Key('post-delete')), findsNothing);
    expect(find.byKey(const Key('shell-tab-bar')).hitTestable(), findsNothing);
    // The preview card is there before anything is typed, saying "Your title" and "Price".
    final Finder preview = find.byKey(const Key('post-preview'));
    expect(find.descendant(of: preview, matching: find.text('Your title')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.text('Price')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.text('Free')), findsNothing);
    // A preview cannot be saved, so it carries no bookmark disc that looks tappable.
    expect(find.descendant(of: preview, matching: find.byIcon(AppIcons.savedOff)), findsNothing);
    expect(find.descendant(of: preview, matching: find.byIcon(AppIcons.savedOn)), findsNothing);

    await tester.tap(find.byKey(const Key('post-cancel')));
    await tester.pumpAndSettle();
    expect(titlePill('Account'), findsOneWidget);
  });

  testOnPhone('the preview card redraws as the title and category change', (WidgetTester tester) async {
    await openForm(tester);
    final Finder preview = find.byKey(const Key('post-preview'));
    await tester.enterText(find.byKey(const Key('post-title')), 'Desk lamp, barely used');
    await tester.pumpAndSettle();
    // (The test font draws every letter as a wide square, so the narrow preview line ends the title early with
    // "…"; on the phone it shows whole. The start of it is enough to show the preview redrew.)
    expect(find.descendant(of: preview, matching: find.textContaining('Desk lamp')), findsOneWidget);
    // No category chosen yet, so the small line names only the condition: it never claims "OTHER" while the
    // hint below still asks for a category.
    expect(find.descendant(of: preview, matching: find.text('GOOD')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.textContaining('OTHER')), findsNothing);
    expect(find.textContaining('a category'), findsOneWidget);

    await scrollFormTo(tester, find.byKey(const Key('post-category-home-furniture-kitchen')));
    await tester.tap(find.byKey(const Key('post-category-home-furniture-kitchen')));
    await tester.pumpAndSettle();
    await scrollFormTo(tester, find.byKey(const Key('post-condition-likeNew')));
    await tester.tap(find.byKey(const Key('post-condition-likeNew')));
    await tester.pumpAndSettle();
    await scrollFormTo(tester, preview);
    // The small line names the top-level category by its catalog name, "HOME, FURNITURE & KITCHEN", and the
    // condition on a line of its own under it (2026-12-17: the two used to be one line that ran off the column's
    // edge). The test font's wide letters leave room for the name's first words only; the phone's font shows all of
    // it (preview_kicker_test.dart).
    expect(find.descendant(of: preview, matching: find.textContaining('HOME')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.text('LIKE NEW')), findsOneWidget);
    expect(find.text('Still needed: a price, or Free.'), findsOneWidget);
  });

  testOnPhone('the line says Ready once title, category and price are filled, and posting opens the listing', (
    WidgetTester tester,
  ) async {
    await openForm(tester);
    await tester.enterText(find.byKey(const Key('post-title')), 'Desk lamp, barely used');
    await scrollFormTo(tester, find.byKey(const Key('post-category-home-furniture-kitchen')));
    await tester.tap(find.byKey(const Key('post-category-home-furniture-kitchen')));
    await tester.pumpAndSettle();
    // The optional second picker: the kinds of Home, furniture & kitchen.
    await scrollFormTo(tester, find.byKey(const Key('post-type-appliances')));
    await tester.tap(find.byKey(const Key('post-type-appliances')));
    await tester.pumpAndSettle();
    expect(find.text('Still needed: a price, or Free.'), findsOneWidget);
    await scrollFormTo(tester, find.byKey(const Key('post-price')));
    await tester.enterText(find.byKey(const Key('post-price')), '14');
    await tester.pumpAndSettle();
    expect(postEnabled(tester), isTrue);
    expect(find.text('Ready to post. It will show on Home at once.'), findsOneWidget);
    await scrollFormTo(tester, find.byKey(const Key('post-pickup-Dorm lobby, 150th St')));
    await tester.tap(find.byKey(const Key('post-pickup-Dorm lobby, 150th St')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('post-submit')));
    await tester.pumpAndSettle();
    // The form gave way to the new listing's own page.
    expect(titlePill('New listing'), findsNothing);
    expect(find.byKey(const Key('detail-title')), findsOneWidget);
    expect(find.text('Desk lamp, barely used'), findsOneWidget);
    expect(find.text('\$14'), findsOneWidget);
    expect(find.text('This is your listing'), findsOneWidget);

    final Listing posted = containerOf(tester).read(postedListingsProvider).single;
    expect(posted.id, 'new-1');
    expect(posted.categorySlug, 'appliances');
    expect(posted.pickupSpot, 'Dorm lobby, 150th St');
    expect(posted.seller, containerOf(tester).read(currentStudentProvider));
    expect(posted.postedAt, appTestNow);
    expect(containerOf(tester).read(listingByIdProvider('new-1')), posted);

    // Back on Home (past the Account page the form was opened from) it is the newest thing in its category's
    // row (its own listings stay out of the recommendation rows).
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();
    expect(titlePill('Account'), findsOneWidget);
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('home-row-home-furniture-kitchen')),
      300,
      scrollable: homeScroll(),
    );
    expect(find.byKey(const Key('card-home-furniture-kitchen-new-1')), findsOneWidget);
    expect(find.byKey(const Key('card-history-new-1')), findsNothing);
  });

  testOnPhone('Free stands in for a price, and an auction asks for a starting bid and a length', (
    WidgetTester tester,
  ) async {
    await openForm(tester);
    await tester.enterText(find.byKey(const Key('post-title')), 'Two folding chairs');
    await scrollFormTo(tester, find.byKey(const Key('post-category-other')));
    await tester.tap(find.byKey(const Key('post-category-other')));
    await tester.pumpAndSettle();
    // SRS slice 2: Free is one of the three segments (Price · Free · Auction), not a switch under the price.
    await scrollFormTo(tester, find.byKey(const Key('post-sale-kind')));
    await tester.tap(find.descendant(of: find.byKey(const Key('post-sale-kind')), matching: find.text('Free')));
    await tester.pumpAndSettle();
    expect(find.text('Ready to post. It will show on Home at once.'), findsOneWidget);
    await scrollFormTo(tester, find.byKey(const Key('post-preview')));
    expect(find.descendant(of: find.byKey(const Key('post-preview')), matching: find.text('Free')), findsOneWidget);

    // Switch to an auction: a starting bid is needed, and the length chips appear.
    await scrollFormTo(tester, find.byKey(const Key('post-sale-kind')));
    await tester.tap(find.descendant(of: find.byKey(const Key('post-sale-kind')), matching: find.text('Auction')));
    await tester.pumpAndSettle();
    expect(find.text('Still needed: a starting bid.'), findsOneWidget);
    expect(find.text('Starting bid  Required', findRichText: true), findsOneWidget);
    expect(find.byKey(const Key('post-free-note')), findsNothing);
    await scrollFormTo(tester, find.byKey(const Key('post-length-threeDays')));
    await tester.tap(find.byKey(const Key('post-length-threeDays')));
    await scrollFormTo(tester, find.byKey(const Key('post-price')));
    await tester.enterText(find.byKey(const Key('post-price')), '20');
    await tester.pumpAndSettle();
    expect(find.text('Ready to post. It will show on Home at once.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('post-submit')));
    await tester.pumpAndSettle();
    final Listing posted = containerOf(tester).read(postedListingsProvider).single;
    expect(posted.auction, isNotNull);
    expect(posted.auction!.currentBid, 20);
    expect(posted.auction!.endsAt, appTestNow.add(const Duration(days: 3)));
    expect(find.text('Place bid'), findsNothing); // it is the student's own
    expect(find.text('2d 23h'), findsNothing);
    expect(find.text('3d 0h'), findsOneWidget);
  });

  testOnPhone('a textbook asks for its course, and the cover in the preview letters it', (
    WidgetTester tester,
  ) async {
    await openForm(tester);
    await scrollFormTo(tester, find.byKey(const Key('post-category-textbooks-course-materials')));
    await tester.tap(find.byKey(const Key('post-category-textbooks-course-materials')));
    await tester.pumpAndSettle();
    await scrollFormTo(tester, find.byKey(const Key('post-course')));
    await tester.enterText(find.byKey(const Key('post-course')), 'mcon 357');
    await scrollFormTo(tester, find.byKey(const Key('post-title')));
    await tester.enterText(find.byKey(const Key('post-title')), 'Software Engineering');
    await scrollFormTo(tester, find.byKey(const Key('post-price')));
    await tester.enterText(find.byKey(const Key('post-price')), '30');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('post-submit')));
    await tester.pumpAndSettle();
    final Listing posted = containerOf(tester).read(postedListingsProvider).single;
    expect(posted.course, 'MCON 357');
    expect(find.text('MCON 357'), findsOneWidget); // in the facts
  });

  testOnPhone('every chip and box on the form is at least 44 points to tap', (WidgetTester tester) async {
    await openForm(tester);
    for (final Key key in const <Key>[
      Key('post-category-textbooks-course-materials'),
      Key('post-condition-fair'),
      Key('post-title'),
      Key('post-cancel'),
      Key('post-submit'),
    ]) {
      await scrollFormTo(tester, find.byKey(key));
      final Size size = tester.getSize(find.byKey(key));
      expect(size.height, greaterThanOrEqualTo(AppMetrics.minTapTarget), reason: '$key');
      expect(size.width, greaterThanOrEqualTo(AppMetrics.minTapTarget), reason: '$key');
    }
  });
}
