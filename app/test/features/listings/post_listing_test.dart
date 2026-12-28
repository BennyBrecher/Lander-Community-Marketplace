// Widget tests for posting a listing: the way in from Account, the form's live preview, the greyed button, and
// the listing that lands on Home (kept in the phone's memory: there is no backend yet).
//
// At the end, three faults seen in Safari on 2026-12-27, each on the phone and in a laptop window: a dot typed in a
// box for dollars (F2), the end-time wheels turning back without a word (F3), and the preview card of an auction
// with bids (F4).
import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/core/widgets/form_parts.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_words.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/post_listing_screen.dart';

import '../../support/dashboard_driver.dart' show laptopWindow, openAddress, testOnDesktop, useWindow;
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

/// A test on the phone and the same in a laptop window: every word and every control is the same on both.
void onBoth(String description, Future<void> Function(WidgetTester tester, bool laptop) body) {
  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
      '$description, ${laptop ? 'in a laptop window' : 'on the phone'}',
      (WidgetTester tester) => body(tester, laptop),
    );
  }
}

/// The demo student signed in, on the phone or in a laptop window, with the page at [address] open over Home.
Future<void> openOver(WidgetTester tester, String address, {required bool laptop}) async {
  await pumpApp(tester, sessionId: demoStudentId);
  if (laptop) await useWindow(tester, laptopWindow);
  await openAddress(tester, address);
}

/// The thing with [key] in the form, on the screen or not. (A panel of the phone's form that is scrolled out of sight
/// is built, but counts as "offstage" to a finder, so nothing here skips those.)
Finder inForm(String key) => find.byKey(Key(key), skipOffstage: false);

/// The words [words] inside the thing with [key].
Finder wordsIn(String key, String words) =>
    find.descendant(of: inForm(key), matching: find.text(words, skipOffstage: false), skipOffstage: false);

/// Brings [target] to the middle of the form and taps it: there it is clear of the header and of the bar at the foot,
/// on the phone and in a laptop window alike.
Future<void> tapInForm(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Types [words] in the form's box with [key].
Future<void> typeInForm(WidgetTester tester, String key, String words) async {
  await Scrollable.ensureVisible(tester.element(inForm(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.enterText(inForm(key), words);
  await tester.pumpAndSettle();
}

/// What the form's box with [key] holds.
String typedInForm(WidgetTester tester, String key) => tester
    .widget<EditableText>(
      find.descendant(
        of: inForm(key),
        matching: find.byType(EditableText, skipOffstage: false),
        skipOffstage: false,
      ),
    )
    .controller
    .text;

/// The red sentence with [key], or null when it does not show.
String? redLine(WidgetTester tester, String key) =>
    inForm(key).evaluate().isEmpty ? null : tester.widget<ErrorLine>(inForm(key)).message;

/// Chooses [format] ("Price", "Free" or "Auction") on the form's switch. (The switch draws each word twice, one of
/// them out of sight, so the word is looked for once the switch is on the screen.)
Future<void> chooseSaleKind(WidgetTester tester, String format) async {
  await Scrollable.ensureVisible(tester.element(inForm('post-sale-kind')), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: find.byKey(const Key('post-sale-kind')), matching: find.text(format)));
  await tester.pumpAndSettle();
}

/// Opens a new listing's form with a title and a category, and the sale format [format] chosen.
Future<void> openFormAs(WidgetTester tester, String format, {required bool laptop}) async {
  await openOver(tester, RoutePaths.postListing, laptop: laptop);
  await typeInForm(tester, 'post-title', 'Two folding chairs');
  await tapInForm(tester, inForm('post-category-other'));
  await chooseSaleKind(tester, format);
}

/// One wheel of the end-time wheels: 0 the day, 1 the hour, 2 the minute, 3 AM or PM.
Finder endWheel(int index) =>
    find.descendant(of: inForm('post-end-wheels'), matching: find.byType(CupertinoPicker)).at(index);

/// Turns the end-time wheel [index] by [rows] rows (down the list is later), as a finger does: it drags until the row
/// it wants is in the middle, lets go, and the wheels settle. A wheel that has no such row is dragged [most] times 4
/// points against its end, and springs back when let go.
Future<void> turnEndWheel(WidgetTester tester, int index, int rows, {int most = 200}) async {
  final FixedExtentScrollController wheel = tester.widget<CupertinoPicker>(endWheel(index)).scrollController!;
  final int wanted = wheel.selectedItem + rows;
  final TestGesture finger = await tester.startGesture(tester.getCenter(endWheel(index)));
  for (int moves = 0; wheel.selectedItem != wanted && moves < most; moves++) {
    await finger.moveBy(Offset(0, -rows.sign * 4.0));
  }
  await finger.up();
  await tester.pumpAndSettle();
}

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

  // ─── M1: the increase starts at $1 ──────────────────────────────────────────

  onBoth('M1: the minimum bid increase starts at 1, shows 1 when emptied, and is posted as \$1', (
    WidgetTester tester,
    bool laptop,
  ) async {
    await openFormAs(tester, 'Auction', laptop: laptop);
    expect(typedInForm(tester, 'post-increase'), '1');
    await typeInForm(tester, 'post-increase', '');
    expect(tester.widget<FormTextBox>(inForm('post-increase')).placeholder, '1');
    await typeInForm(tester, 'post-increase', '1');
    await typeInForm(tester, 'post-price', '20');
    await tester.tap(find.byKey(const Key('post-submit')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(postedListingsProvider).single.auction!.minIncrease, 1);
    expect(tester.takeException(), isNull);
  });

  // ─── F2: a dot in a box for dollars ─────────────────────────────────────────

  onBoth('F2: a dot typed in Starting bid or Minimum bid increase is shown and said at once, and nothing is posted', (
    WidgetTester tester,
    bool laptop,
  ) async {
    await openFormAs(tester, 'Auction', laptop: laptop);
    expect(redLine(tester, 'post-error-price'), isNull);

    // 5.50 used to become 550. Now the box shows it and the sentence is there before any press of the button.
    await typeInForm(tester, 'post-price', '5.50');
    expect(typedInForm(tester, 'post-price'), '5.50');
    expect(redLine(tester, 'post-error-price'), 'Whole dollars only, no cents.');
    expect(redLine(tester, 'post-error-increase'), isNull);
    await typeInForm(tester, 'post-increase', '2.5');
    expect(typedInForm(tester, 'post-increase'), '2.5');
    expect(redLine(tester, 'post-error-increase'), 'Whole dollars only, no cents.');
    // The box is outlined in red, as any wrong field is.
    expect(tester.widget<FormTextBox>(inForm('post-price')).error, isTrue);
    expect(tester.widget<FormTextBox>(inForm('post-increase')).error, isTrue);

    // The button sends nothing.
    await tester.tap(find.byKey(const Key('post-submit')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(postedListingsProvider), isEmpty);
    expect(find.byType(PostListingScreen), findsOneWidget);
    expect(redLine(tester, 'post-error-price'), 'Whole dollars only, no cents.');
    expect(redLine(tester, 'post-error-increase'), 'Whole dollars only, no cents.');

    // Letters and a minus sign still do not go in.
    await typeInForm(tester, 'post-price', '-5x');
    expect(typedInForm(tester, 'post-price'), '5');
    expect(redLine(tester, 'post-error-price'), isNull);
    await typeInForm(tester, 'post-increase', '2');
    expect(redLine(tester, 'post-error-increase'), isNull);
    expect(tester.widget<FormTextBox>(inForm('post-increase')).error, isFalse);

    // Digits alone in both: it posts, at $5 in steps of $2.
    await tester.tap(find.byKey(const Key('post-submit')));
    await tester.pumpAndSettle();
    final Auction posted = containerOf(tester).read(postedListingsProvider).single.auction!;
    expect(posted.currentBid, 5);
    expect(posted.minIncrease, 2);
    expect(tester.takeException(), isNull);
  });

  onBoth('F2: the Price box has the same rule: 12.5 is shown, said at once, and not posted', (
    WidgetTester tester,
    bool laptop,
  ) async {
    await openFormAs(tester, 'Price', laptop: laptop);
    await typeInForm(tester, 'post-price', '12.5');
    expect(typedInForm(tester, 'post-price'), '12.5');
    expect(redLine(tester, 'post-error-price'), 'Whole dollars only, no cents.');
    await tester.tap(find.byKey(const Key('post-submit')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(postedListingsProvider), isEmpty);

    // Free asks for no price: what the box held is not held against it.
    await chooseSaleKind(tester, 'Free');
    expect(find.text('Ready to post. It will show on Home at once.'), findsOneWidget);
    await chooseSaleKind(tester, 'Price');
    expect(redLine(tester, 'post-error-price'), 'Whole dollars only, no cents.');
    // A comma stands between thousands ("1,400" for a month's rent): it is left out as it is typed, as it always
    // was, and nothing is said.
    await typeInForm(tester, 'post-price', '1,400');
    expect(typedInForm(tester, 'post-price'), '1400');
    expect(redLine(tester, 'post-error-price'), isNull);
    await typeInForm(tester, 'post-price', '12');
    expect(redLine(tester, 'post-error-price'), isNull);
    await tester.tap(find.byKey(const Key('post-submit')));
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(postedListingsProvider).single.price, 12);
  });

  // ─── F3: the end-time wheels ────────────────────────────────────────────────

  onBoth('F3: wheels let go on a time outside the limits turn back and say why, until the next allowed choice', (
    WidgetTester tester,
    bool laptop,
  ) async {
    const String sentence = 'Choose an end time between 1 hour and 1 week from now.';
    String? endWords() => tester.widget<Text>(inForm('post-end-words')).data;
    String endsAt(Duration fromNow) => 'Bidding ends ${endTimeWords(appTestNow.add(fromNow), appTestNow)}';

    await openFormAs(tester, 'Auction', laptop: laptop);
    await tapInForm(tester, inForm('post-end-pick'));
    expect(inForm('post-end-wheels'), findsOneWidget);
    // They open on "1 day": tomorrow at noon.
    expect(endWords(), endsAt(const Duration(days: 1)));
    expect(redLine(tester, 'post-end-refused'), isNull);

    // An allowed turn says nothing. Tomorrow 11 AM is across noon, where the AM/PM wheel follows by itself.
    await turnEndWheel(tester, 1, -1);
    expect(endWords(), endsAt(const Duration(hours: 23)));
    expect(redLine(tester, 'post-end-refused'), isNull);

    // A day back is today at 11 AM, which is past: the wheels turn back to the soonest allowed time, an hour from
    // now, and the form says why.
    await turnEndWheel(tester, 0, -1);
    expect(endWords(), endsAt(const Duration(hours: 1)));
    expect(redLine(tester, 'post-end-refused'), sentence);
    // It is the form's own line for a wrong field, and it is not a second copy of the field's sentence.
    expect(redLine(tester, 'post-error-endTime'), isNull);

    // Refused again (today at noon is now): the sentence stays.
    await turnEndWheel(tester, 1, -1);
    expect(endWords(), endsAt(const Duration(hours: 1)));
    expect(redLine(tester, 'post-end-refused'), sentence);

    // The day wheel has no day before today: pulled that way and let go, it has chosen nothing, and the sentence
    // stays.
    await turnEndWheel(tester, 0, -1, most: 20);
    expect(endWords(), endsAt(const Duration(hours: 1)));
    expect(redLine(tester, 'post-end-refused'), sentence);

    // The next allowed choice: tomorrow at 1 PM. The sentence goes.
    await turnEndWheel(tester, 0, 1);
    expect(endWords(), endsAt(const Duration(days: 1, hours: 1)));
    expect(redLine(tester, 'post-end-refused'), isNull);

    // The other limit: the last day at 1 PM is more than a week away. Back to the latest allowed time (a week less
    // one step of the wheels), and the sentence again.
    await turnEndWheel(tester, 0, 6);
    expect(endWords(), endsAt(const Duration(days: 7) - const Duration(minutes: 5)));
    expect(redLine(tester, 'post-end-refused'), sentence);

    // A quick choice is an allowed choice too: the wheels close and the sentence goes with them.
    await tapInForm(tester, inForm('post-length-threeDays'));
    expect(inForm('post-end-wheels'), findsNothing);
    expect(redLine(tester, 'post-end-refused'), isNull);
    expect(endWords(), endsAt(const Duration(days: 3)));
    expect(tester.takeException(), isNull);
  });

  testOnPhone('F3: the wheels\' sentence is brought into view when it comes up behind the bar at the form\'s foot', (
    WidgetTester tester,
  ) async {
    await openFormAs(tester, 'Auction', laptop: false);
    await tapInForm(tester, inForm('post-end-pick'));
    // Where the form's words stop being readable: the bar's top, less the soft edge above it.
    double fold() => tester.getRect(find.byType(FormSubmitBar)).top - AppMetrics.chromeFade;
    // The page is moved so that "Bidding ends …" is the last line above the fold: the wheels are whole on the screen,
    // and a line added under them is not.
    final ScrollPosition page = tester.state<ScrollableState>(formScroll()).position;
    page.jumpTo(page.pixels + tester.getRect(inForm('post-end-words')).bottom - fold());
    await tester.pumpAndSettle();
    expect(tester.getRect(inForm('post-end-words')).bottom, closeTo(fold(), 1));

    await turnEndWheel(tester, 0, -1);
    await turnEndWheel(tester, 1, -1);
    final Rect line = tester.getRect(inForm('post-end-refused'));
    expect(line.bottom, lessThanOrEqualTo(fold()), reason: 'the sentence is whole above the bar');
    final Rect wheels = tester.getRect(inForm('post-end-wheels'));
    expect(wheels.top, greaterThanOrEqualTo(phoneSafeTop + AppMetrics.headerHeight), reason: 'the wheels still show');
  });

  // ─── F4: the preview card of an auction with bids ───────────────────────────

  onBoth('F4: the preview of an auction with bids shows its top bid and its bids, not what it started at', (
    WidgetTester tester,
    bool laptop,
  ) async {
    await pumpApp(tester, sessionId: demoStudentId);
    if (laptop) await useWindow(tester, laptopWindow);
    // The student's own auction: started at $5, now at $8 after two bids.
    final Listing fan = Listing(
      id: 'new-1',
      title: 'Desk fan',
      price: 5,
      categorySlug: 'other',
      condition: ListingCondition.good,
      description: 'Quiet.',
      seller: containerOf(tester).read(currentStudentProvider),
      pickupSpot: 'Lander lobby',
      postedAt: appTestNow,
      photoCount: 0,
      auction: Auction(currentBid: 8, bidCount: 2, endsAt: appTestNow.add(const Duration(days: 1)), minIncrease: 1),
    );
    containerOf(tester).read(postedListingsProvider.notifier).add(fan);
    await tester.pump();
    await openAddress(tester, RoutePaths.editListing('new-1'));
    String? words(String key) => tester.widget<Text>(inForm(key)).data;

    // The form's box still holds what it started at; the card shows where it stands.
    expect(typedInForm(tester, 'post-price'), '5');
    expect(words('post-preview-top-bid'), 'Top bid \$8');
    expect(words('post-preview-bid-count'), '2 bids');
    expect(inForm('post-preview-starting-bid'), findsNothing);
    expect(find.textContaining('Starts at', skipOffstage: false), findsNothing);
    expect(wordsIn('post-preview', '\$5'), findsNothing);

    // A bid lands while the form is open: the card follows the store.
    containerOf(tester).read(postedListingsProvider.notifier).add(fan.copyWith(auction: fan.auction!.withBid(9)));
    await tester.pump();
    expect(words('post-preview-top-bid'), 'Top bid \$9');
    expect(words('post-preview-bid-count'), '3 bids');
    expect(tester.takeException(), isNull);
  });

  onBoth('F4: the preview of an auction nobody has bid on is as it was', (WidgetTester tester, bool laptop) async {
    await openFormAs(tester, 'Auction', laptop: laptop);
    await typeInForm(tester, 'post-price', '5');
    expect(inForm('post-preview-top-bid'), findsNothing);
    expect(inForm('post-preview-bid-count'), findsNothing);
    // The laptop's card says what it starts at; the phone's shows the plain amount.
    expect(wordsIn('post-preview', laptop ? 'Starts at \$5' : '\$5'), findsOneWidget);
  });
}
