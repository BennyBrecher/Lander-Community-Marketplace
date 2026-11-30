// Bookmarks and the last search belong to the student signed in, not to the phone (SRS 3.3: a bookmark is kept "in
// the user's archive collection"; slice 5). Before slice 5 the phone kept one list for everyone, so a second student
// signing in on the same phone saw the first one's bookmarks, and Home kept the last search across a sign-out.
//
// These tests sign two students in and out on one pretend phone, and check that the lists an earlier build kept for
// the whole phone go to the student signed in when the new build first opens.
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/accounts.dart';
import '../../support/pump_app.dart';
import '../../support/test_container.dart';

/// A second student on the same phone.
final StoredAccount sara = testAccount();

void signInAs(ProviderContainer c, String accountId) {
  c.read(sessionProvider.notifier).signOut();
  expect(c.read(sessionProvider.notifier).signInAs(accountId), isTrue, reason: 'could not sign in as $accountId');
}

void main() {
  test('two students on one phone each keep their own bookmarks, recent searches and search box', () async {
    final ProviderContainer c =
        await makeContainer(signedIn: true, stored: storedAccounts(<StoredAccount>[sara]));
    // Yoni bookmarks an item and a service, and searches.
    c.read(savedListingIdsProvider.notifier).toggle('e1');
    c.read(bookmarkedBusinessIdsProvider.notifier).toggle('b01');
    c.read(recentSearchesProvider.notifier).record('desk lamp');
    c.read(listingSearchQueryProvider.notifier).set('desk lamp');
    c.read(viewingHistoryProvider.notifier).record('e1');

    // Sara signs in on the same phone: none of it is hers.
    signInAs(c, sara.account.id);
    expect(c.read(savedListingIdsProvider), isEmpty);
    expect(c.read(bookmarkedBusinessIdsProvider), isEmpty);
    expect(c.read(recentSearchesProvider), isEmpty);
    expect(c.read(listingSearchQueryProvider), '');
    expect(c.read(viewingHistoryProvider), isEmpty);
    c.read(savedListingIdsProvider.notifier).toggle('t3');

    // Yoni again: his own lists are back, and Sara's bookmark is not in them.
    signInAs(c, demoStudentId);
    expect(c.read(savedListingIdsProvider), <String>{'e1'});
    expect(c.read(bookmarkedBusinessIdsProvider), <String>{'b01'});
    expect(c.read(recentSearchesProvider), <String>['desk lamp']);
    // The search box starts empty for whoever signs in (the last search is not left on Home).
    expect(c.read(listingSearchQueryProvider), '');

    // On the phone: one list per student, nothing phone-wide.
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(savedListingIdsKeyFor(demoStudentId)), <String>['e1']);
    expect(prefs.getStringList(savedListingIdsKeyFor(sara.account.id)), <String>['t3']);
    expect(prefs.getStringList(bookmarkedBusinessIdsKeyFor(demoStudentId)), <String>['b01']);
    expect(prefs.containsKey(perPhoneSavedListingIdsKey), isFalse);
    expect(prefs.containsKey(perPhoneBookmarkedBusinessIdsKey), isFalse);
  });

  test('the lists an earlier build kept for the whole phone go to the student signed in when the app opens', () async {
    final ProviderContainer c = await makeContainer(signedIn: true, stored: <String, Object>{
      ...storedAccounts(<StoredAccount>[sara]),
      perPhoneSavedListingIdsKey: <String>['e1', 't3'],
      perPhoneBookmarkedBusinessIdsKey: <String>['b02'],
      retiredPinnedBusinessIdsKey: <String>['b17'],
      perPhoneRecentSearchesKey: <String>['lamp'],
    });
    expect(c.read(savedListingIdsProvider), <String>{'e1', 't3'});
    expect(c.read(bookmarkedBusinessIdsProvider), <String>{'b17', 'b02'});
    expect(c.read(recentSearchesProvider), <String>['lamp']);
    await Future<void>.delayed(Duration.zero);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    for (final String key in <String>[
      perPhoneSavedListingIdsKey,
      perPhoneBookmarkedBusinessIdsKey,
      retiredPinnedBusinessIdsKey,
      perPhoneRecentSearchesKey,
    ]) {
      expect(prefs.containsKey(key), isFalse, reason: '$key should be gone from the phone');
    }
    expect(prefs.getStringList(savedListingIdsKeyFor(demoStudentId)), <String>['e1', 't3']);

    // The next student on the phone gets none of it.
    signInAs(c, sara.account.id);
    expect(c.read(savedListingIdsProvider), isEmpty);
    expect(c.read(bookmarkedBusinessIdsProvider), isEmpty);
    expect(c.read(recentSearchesProvider), isEmpty);
  });

  test('with nobody signed in when the app opens, the first student to sign in gets the phone-wide lists', () async {
    final ProviderContainer c = await makeContainer(stored: <String, Object>{
      ...storedAccounts(<StoredAccount>[sara]),
      perPhoneSavedListingIdsKey: <String>['e1'],
    });
    expect(c.read(savedListingIdsProvider), isEmpty);
    // Nothing can be bookmarked while nobody is signed in.
    c.read(savedListingIdsProvider.notifier).toggle('t3');
    expect(c.read(savedListingIdsProvider), isEmpty);
    expect(c.read(sessionProvider.notifier).signInAs(sara.account.id), isTrue);
    expect(c.read(savedListingIdsProvider), <String>{'e1'});
    signInAs(c, demoStudentId);
    expect(c.read(savedListingIdsProvider), isEmpty);
  });

  test('an admin signing in takes no bookmarks: the phone-wide list waits for a student', () async {
    final ProviderContainer c = await makeContainer(stored: <String, Object>{
      sessionKey: demoStaffId,
      perPhoneSavedListingIdsKey: <String>['e1'],
    });
    expect(c.read(savedListingIdsProvider), isEmpty);
    signInAs(c, demoStudentId);
    expect(c.read(savedListingIdsProvider), <String>{'e1'});
  });

  testOnPhone('through the app: a second student on the phone sees their own (empty) Bookmarks and an empty search',
      (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, stored: <String, Object>{
      ...storedAccounts(<StoredAccount>[sara]),
      // Yoni's phone from an earlier build: one item bookmarked for the whole phone.
      perPhoneSavedListingIdsKey: <String>['e1'],
    });
    // Yoni searches on Home.
    await tester.tap(find.byKey(const Key('home-search-field')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('home-search-field')), 'monitor');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('results-count')), findsOneWidget);
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved-summary')), findsOneWidget);
    expect(find.byKey(const Key('saved-empty')), findsNothing);

    // Yoni signs out; Sara signs in on the same phone.
    final ProviderContainer c = containerOf(tester);
    c.read(sessionProvider.notifier).signOut();
    await tester.pumpAndSettle();
    expect(c.read(sessionProvider.notifier).signInAs(sara.account.id), isTrue);
    await tester.pumpAndSettle();
    // Signing out emptied the list on show, but nothing was removed: no "Removed from Bookmarks" with an Undo that
    // would hand Yoni's bookmark to Sara (seen on the simulator, srs-s5 walk).
    expect(find.text('Removed from Bookmarks'), findsNothing);
    // Home: the rows, not Yoni's results, and an empty box.
    expect(find.byKey(const Key('results-count')), findsNothing);
    expect(find.byKey(const Key('home-row-history')), findsOneWidget);
    final CupertinoTextField field = tester.widget<CupertinoTextField>(
      find.descendant(of: find.byKey(const Key('home-search-field')), matching: find.byType(CupertinoTextField)),
    );
    expect(field.controller?.text ?? '', isEmpty);
    // Bookmarks: hers, which is nothing yet.
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved-empty')), findsOneWidget);

    // Back to Yoni: his bookmark is still his.
    c.read(sessionProvider.notifier).signOut();
    await tester.pumpAndSettle();
    expect(c.read(sessionProvider.notifier).signInAs(demoStudentId), isTrue);
    await tester.pumpAndSettle();
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved-summary')), findsOneWidget);
  });
}
