// Widget tests for the Account page: the profile, the counts, My listings with Edit, and Sign out that asks first.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/whole_word_text.dart';
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/post_listing_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/pump_app.dart';

Future<void> openAccount(WidgetTester tester, {Map<String, Object> stored = const <String, Object>{}}) async {
  await pumpApp(tester, savedEmail: testEmail, stored: stored);
  await tester.tap(find.byKey(const Key('shell-account')));
  await tester.pumpAndSettle();
}

Finder accountScroll() => find.descendant(of: find.byType(AccountScreen), matching: find.byType(Scrollable)).first;

Future<void> scrollAccountTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 300, scrollable: accountScroll());
  // The last step of scrollUntilVisible jumps the page without drawing a frame; draw it, so a tap that follows
  // lands where the widget now is.
  await tester.pumpAndSettle();
}

void main() {
  testOnPhone('the profile: initials disc, name, major and year, the verified chip with its words, the email', (
    WidgetTester tester,
  ) async {
    await openAccount(tester);
    final ProviderContainer c = containerOf(tester);
    final Seller me = c.read(currentStudentProvider);
    expect(find.text(me.name), findsOneWidget);
    expect(find.text('${me.major} · Class of ${me.classYear}'), findsOneWidget);
    expect(find.text('Verified Lander student'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('account-verified')), matching: find.byIcon(AppIcons.verified)),
        findsOneWidget);
    await scrollAccountTo(tester, find.byKey(const Key('account-email')));
    expect(find.text(testEmail), findsOneWidget);
    // The big disc is 96 across and centred.
    final Rect disc = tester.getRect(find.byKey(const Key('account-name')));
    expect(disc.center.dx, closeTo(phoneSize.width / 2, 1));
  });

  testOnPhone('the three numbers are counted from the data', (WidgetTester tester) async {
    await openAccount(tester, stored: <String, Object>{savedListingIdsKey: <String>['t3', 'e1']});
    final ProviderContainer c = containerOf(tester);
    final String me = c.read(currentStudentProvider).id;
    final int mine = c.read(allListingsProvider).where((Listing l) => l.seller.id == me).length;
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
    final List<Listing> mine = c.read(allListingsProvider).where((Listing l) => l.seller.id == me).toList();
    for (final Listing l in mine) {
      await scrollAccountTo(tester, find.byKey(Key('account-listing-${l.id}')));
      expect(find.byKey(Key('account-listing-${l.id}')), findsOneWidget);
      expect(find.byKey(Key('account-edit-${l.id}')), findsOneWidget);
    }
    expect(find.text('Active'), findsNWidgets(mine.length));
    // Nobody else's listing is here.
    expect(find.byKey(const Key('account-listing-e7')), findsNothing);

    await scrollAccountTo(tester, find.byKey(Key('account-listing-${mine.first.id}')));
    await tester.tap(find.byKey(Key('account-listing-${mine.first.id}')));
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
    expect(containerOf(tester).read(sessionProvider), testEmail);

    await tester.tap(find.byKey(const Key('account-sign-out')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign-out-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign-in-title')), findsOneWidget);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(sessionEmailKey), isNull);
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
    final Rect value = tester.getRect(find.text(testEmail));
    expect(value.left, closeTo(label.left, 1));
    expect(value.top, greaterThanOrEqualTo(label.bottom));
    // And on down to the bottom of the page.
    await scrollAccountTo(tester, find.byKey(const Key('account-sign-out')));
    expect(tester.takeException(), isNull);
  });
}
