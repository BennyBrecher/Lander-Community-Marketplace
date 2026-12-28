// Widget tests for the Account page: the profile (picture or initials, name or username, college, major), the
// items section the router hands in (counts, My listings with Edit), DETAILS, and Sign out that asks first.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/email_text.dart';
import 'package:lcm/core/widgets/whole_word_text.dart';
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/my_items_section.dart';
import 'package:lcm/features/listings/presentation/post_listing_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/accounts.dart';
import '../../support/pump_app.dart';
import '../listings/listing_photo_test.dart' show testPhotoBytes;

Future<void> openAccount(
  WidgetTester tester, {
  Map<String, Object> stored = const <String, Object>{},
  String? sessionId,
}) async {
  await pumpApp(tester, signedIn: sessionId == null, sessionId: sessionId, stored: stored);
  await tester.tap(find.byKey(const Key('shell-account')));
  await tester.pumpAndSettle();
}

Finder accountScroll() => find.descendant(of: find.byType(AccountScreen), matching: find.byType(Scrollable)).first;

Future<void> scrollAccountTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 300, scrollable: accountScroll());
  // The last step of scrollUntilVisible jumps the page without drawing a frame; draw it, so a tap that follows
  // lands where the widget now is.
  await tester.pumpAndSettle();
  // "Visible" to the scroll view includes the strip under the glass header, where a tap would land on the header.
  // Since slice 3 the page is long enough for that to happen, so a target left up there is brought down below it.
  const double headerBottom = phoneSafeTop + AppMetrics.headerHeight + AppMetrics.chromeFade;
  final double top = tester.getRect(target).top;
  if (top < headerBottom) {
    await tester.drag(accountScroll(), Offset(0, headerBottom - top + AppSpace.s24), warnIfMissed: false);
    await tester.pumpAndSettle();
  }
}

/// The school email [email] on the page: one line, or two broken after its "@" when it does not fit (email_text.dart).
Finder _email(String email) => find.byWidgetPredicate((Widget w) => w is EmailText && w.email == email);

void main() {
  testOnPhone('the profile: initials disc, name and username, major and year, the verified chip with its words, '
      'and DETAILS with the college and email', (WidgetTester tester) async {
    await openAccount(tester);
    expect(find.text('Yoni Adler'), findsOneWidget);
    expect(find.text('@${demoStudent.username}'), findsOneWidget);
    expect(find.text('Computer Science · Class of 2027'), findsOneWidget);
    expect(find.text('Verified Lander student'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('account-verified')), matching: find.byIcon(AppIcons.verified)),
        findsOneWidget);
    // The name is centred under the 96 disc.
    final Rect name = tester.getRect(find.byKey(const Key('account-name')));
    expect(name.center.dx, closeTo(phoneSize.width / 2, 1));
    await scrollAccountTo(tester, find.byKey(const Key('account-email')));
    expect(_email(testEmail), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('account-college')), matching: find.text('Lander College')),
        findsOneWidget);
  });

  testOnPhone('a new student made by the wizard: their username as the name, their picture, no class year', (
    WidgetTester tester,
  ) async {
    final StoredAccount sara = testAccount(username: 'sara_k', photo: testPhotoBytes);
    await openAccount(tester, sessionId: sara.account.id, stored: storedAccounts(<StoredAccount>[sara]));
    expect(tester.widget<Text>(find.byKey(const Key('account-name'))).data, 'sara_k');
    // No real name, so no second "@sara_k" line under it.
    expect(find.byKey(const Key('account-username')), findsNothing);
    expect(find.text('Biology'), findsWidgets);
    expect(find.textContaining('Class of'), findsNothing);
    expect(
      find.descendant(of: find.byKey(const Key('account-avatar')), matching: find.byKey(const Key('avatar-photo'))),
      findsOneWidget,
    );
    // Nothing of Yoni's is "mine": the items section counts this student's own listings, none yet.
    expect(find.byKey(const Key('account-no-listings')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('account-stat-listings')), matching: find.text('0')),
        findsOneWidget);
    await scrollAccountTo(tester, find.byKey(const Key('account-email')));
    expect(find.text('Class year'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testOnPhone('the page is a frame: the items section it shows is the one the router handed in', (
    WidgetTester tester,
  ) async {
    await openAccount(tester);
    final AccountScreen page = tester.widget<AccountScreen>(find.byType(AccountScreen));
    expect(page.itemsSection, isA<MyItemsSection>());
    expect(find.byType(MyItemsSection), findsOneWidget);
  });

  // Browser run of 2026-12-17: "1 Listings" and "1 Bookmarked items".
  testOnPhone('a count of one takes the word for one: "1 Listing", "1 Bookmarked item"', (WidgetTester tester) async {
    final StoredAccount sara = testAccount(username: 'sara_k');
    await openAccount(
      tester,
      sessionId: sara.account.id,
      stored: <String, Object>{
        ...storedAccounts(<StoredAccount>[sara]),
        savedListingIdsKeyFor(sara.account.id): <String>['t3'],
      },
    );
    final ProviderContainer c = containerOf(tester);
    final Listing any = c.read(allListingsProvider).first;
    c.read(postedListingsProvider.notifier).add(
          Listing(
            id: 'new-1',
            title: any.title,
            price: any.price,
            categorySlug: any.categorySlug,
            condition: any.condition,
            description: '',
            seller: c.read(currentStudentProvider),
            pickupSpot: any.pickupSpot,
            postedAt: any.postedAt,
            photoCount: 0,
          ),
        );
    await tester.pumpAndSettle();
    List<String> words(String key) {
      final Finder texts = find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text));
      return <String>[for (final Text t in tester.widgetList<Text>(texts)) t.data ?? ''];
    }

    expect(words('account-stat-listings'), <String>['1', 'Listing']);
    expect(words('account-stat-saved'), <String>['1', 'Bookmarked item']);
  });

  testOnPhone('the three numbers are counted from the data', (WidgetTester tester) async {
    await openAccount(tester, stored: <String, Object>{savedListingIdsKeyFor(demoStudentId): <String>['t3', 'e1']});
    final ProviderContainer c = containerOf(tester);
    final String me = c.read(currentStudentProvider).id;
    // The listings that are up: a taken-down one (the practice sale) is listed under them but not counted.
    final int mine = c.read(allListingsProvider).where((Listing l) => l.seller.id == me && l.isAvailable).length;
    expect(mine, greaterThan(0), reason: 'the demo student owns listings');
    expect(find.descendant(of: find.byKey(const Key('account-stat-listings')), matching: find.text('$mine')),
        findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('account-stat-saved')), matching: find.text('2')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('account-stat-viewed')), matching: find.text('0')), findsOneWidget);
  });

  testOnPhone('My listings shows each of the student\'s own listings with a status word, and opens its page', (
    WidgetTester tester,
  ) async {
    await openAccount(tester);
    final ProviderContainer c = containerOf(tester);
    final String me = c.read(currentStudentProvider).id;
    // The ones that are up (a taken-down one has its own row, with its sale: sale_ratings_test.dart).
    final List<Listing> mine =
        c.read(allListingsProvider).where((Listing l) => l.seller.id == me && l.isAvailable).toList();
    for (final Listing l in mine) {
      await scrollAccountTo(tester, find.byKey(Key('account-listing-${l.id}')));
      expect(find.byKey(Key('account-listing-${l.id}')), findsOneWidget);
      expect(find.byKey(Key('account-edit-${l.id}')), findsOneWidget);
    }
    expect(find.text('Active'), findsNWidgets(mine.length));
    // Nobody else's listing is here.
    expect(find.byKey(const Key('account-listing-e7')), findsNothing);

    // Bring the row to the middle of the screen (scrolling back up to it could leave it under the glass header).
    final Finder first = find.byKey(Key('account-listing-${mine.first.id}'));
    await Scrollable.ensureVisible(tester.element(first), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detail-title')), findsOneWidget);
  });

  testOnPhone('Edit opens the form filled in, and Save changes keeps the id and changes the title everywhere', (
    WidgetTester tester,
  ) async {
    await openAccount(tester);
    await scrollAccountTo(tester, find.byKey(const Key('account-edit-o8')));
    await tester.tap(find.byKey(const Key('account-edit-o8')));
    await tester.pumpAndSettle();
    expect(titlePill('Edit listing'), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);
    final Finder titleBox = find.descendant(of: find.byKey(const Key('post-title')), matching: find.byType(EditableText));
    expect(tester.widget<EditableText>(titleBox).controller.text, 'Bookshelf, 3-tier, white');

    await tester.enterText(titleBox, 'Bookshelf, 3-tier, white, sold as seen');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('post-submit')));
    await tester.pumpAndSettle();
    // The listing's page opens, under the same id, with the new title; the demo copy is gone.
    final ProviderContainer c = containerOf(tester);
    final List<Listing> all = c.read(allListingsProvider);
    expect(all.where((Listing l) => l.id == 'o8').length, 1);
    expect(c.read(listingByIdProvider('o8'))!.title, 'Bookshelf, 3-tier, white, sold as seen');
    expect(c.read(listingByIdProvider('o8'))!.price, 22);
    expect(find.textContaining('sold as seen'), findsWidgets);
  });

  testOnPhone('Post a listing opens the empty form at the usual pickup spot', (WidgetTester tester) async {
    await openAccount(tester, stored: <String, Object>{usualPickupSpotKey: 'Jewel Ave & 150th St'});
    await tester.tap(find.byKey(const Key('account-post')));
    await tester.pumpAndSettle();
    expect(titlePill('New listing'), findsOneWidget);
    // The chosen spot's chip is already on.
    final Finder chip = find.byKey(const Key('post-pickup-Jewel Ave & 150th St'));
    final Finder form = find.descendant(of: find.byType(PostListingScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(chip, 300, scrollable: form);
    expect(find.descendant(of: chip, matching: find.byIcon(AppIcons.tick)), findsOneWidget);
  });

  testOnPhone('Sign out asks first: staying keeps the session, confirming returns to the gate and forgets it', (
    WidgetTester tester,
  ) async {
    await openAccount(tester);
    await scrollAccountTo(tester, find.byKey(const Key('account-sign-out')));
    await tester.tap(find.byKey(const Key('account-sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('Sign out of LCM?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sign-out-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('Sign out of LCM?'), findsNothing);
    expect(titlePill('Account'), findsOneWidget);
    expect(containerOf(tester).read(sessionProvider), demoStudentId);

    await tester.tap(find.byKey(const Key('account-sign-out')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign-out-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign-in-title')), findsOneWidget);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(sessionKey), isNull);
  });

  testOnPhone('at 200 % text nothing overflows and every row still has its Edit', (WidgetTester tester) async {
    await openAccount(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Every one of the student's rows keeps a full-size Edit, under its words rather than beside them. Each row is
    // scrolled into view first: a finder only sees what is on the screen, and at 200 % the page is several
    // screens long.
    final List<Listing> mine = containerOf(tester).read(myListingsProvider);
    expect(mine, isNotEmpty);
    for (final Listing l in mine) {
      final Finder edit = find.byKey(Key('account-edit-${l.id}'));
      await scrollAccountTo(tester, edit);
      expect(tester.takeException(), isNull, reason: l.id);
      final Rect editBox = tester.getRect(edit);
      expect(editBox.height, greaterThanOrEqualTo(AppMetrics.minTapTarget), reason: l.id);
      expect(editBox.width, greaterThanOrEqualTo(AppMetrics.minTapTarget), reason: l.id);
      final Rect title = tester.getRect(
        find.descendant(of: find.byKey(Key('account-listing-${l.id}')), matching: find.byType(WholeWordText)),
      );
      expect(editBox.top, greaterThanOrEqualTo(title.bottom), reason: '${l.id}: Edit sits under the title');
    }
    // DETAILS: the value moves under its label, so the email has the row's whole width.
    await scrollAccountTo(tester, find.byKey(const Key('account-email')));
    final Rect label = tester.getRect(find.text('School email'));
    final Rect value = tester.getRect(_email(testEmail));
    expect(value.left, closeTo(label.left, 1));
    expect(value.top, greaterThanOrEqualTo(label.bottom));
    // And on down to the bottom of the page.
    await scrollAccountTo(tester, find.byKey(const Key('account-sign-out')));
    expect(tester.takeException(), isNull);
  });
}
