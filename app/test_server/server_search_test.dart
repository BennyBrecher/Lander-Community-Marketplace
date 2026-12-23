// The SERVER build's search, on Home itself, against fakes (fakes.dart): what the page shows while the server is
// being asked, when it has answered, when it has not, "Show more", the filters sheet's button, and opening a result
// that is older than the listings Home holds. Run with the command in README.md. The rules behind all of this
// (which question is asked, the wait, late answers) are tested without a screen in
// ../test/features/listings/server_search_test.dart.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/widgets/empty_state.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/data/server_search.dart';
import 'package:lcm/features/listings/presentation/filters_sheet.dart';
import 'package:lcm/features/listings/presentation/search_results_parts.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';

import '../test/support/pump_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

List<Override> _fakes(FakeListings listings, [FakeChat? chat]) => <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(listings),
      chatApiProvider.overrideWithValue(chat ?? FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
    ];

/// A search row as Serverpod hands it out: short (no description, no seller name).
Listing _row(String id, String title, {ListingCondition condition = ListingCondition.good}) => Listing(
      id: id,
      title: title,
      price: 15,
      categorySlug: otherCategorySlug,
      condition: condition,
      description: '',
      seller: const Seller(id: '31', name: '', major: '', verified: true),
      pickupSpot: '',
      postedAt: noon,
      photoCount: 0,
      tenantId: collegeId,
    );

Finder _searchBox() =>
    find.descendant(of: find.byKey(const Key('home-search-field')), matching: find.byType(EditableText));

Finder _card(String id) => find.byKey(Key('card-results-$id'));

/// Types [text] in the search field and draws one frame: the page as it is BEFORE the server is asked.
Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(_searchBox(), text);
  await tester.pump();
}

/// Lets the wait after the last keystroke pass, and the server's answer arrive and be drawn.
Future<void> _answer(WidgetTester tester) async {
  await tester.pump(searchWait);
  await tester.pumpAndSettle();
}

void main() {
  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  testOnPhone('plain Home asks no search; typed words show in-app matches first, then the server\'s ranked rows', (
    WidgetTester tester,
  ) async {
    // Home holds two listings. The server's search also knows an older lamp that Home was never given.
    final FakeListings listings = FakeListings(<Listing>[lamp(), lamp(id: '41', title: 'Standing desk')])
      ..older.add(lamp(id: '7', title: 'Banker lamp'))
      ..onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('7', 'Banker lamp'), _row('40', 'Desk lamp')]);
    await pumpApp(tester, overrides: _fakes(listings));
    expect(find.text('Desk lamp'), findsWidgets);
    expect(listings.searches, isEmpty, reason: 'no words, no filters: Home is the listings already fetched');

    await _type(tester, 'lamp');
    expect(listings.searches, isEmpty, reason: 'the app waits for the student to stop typing');
    expect(find.text('Searching for “lamp”…'), findsOneWidget);
    expect(_card('40'), findsOneWidget, reason: 'the match among the listings held shows at once');
    expect(_card('41'), findsNothing);
    expect(_card('7'), findsNothing);

    await _answer(tester);
    expect(listings.searches.single, (request: const ListingSearchRequest(words: 'lamp'), cursor: null));
    expect(find.text('2 listings match “lamp”'), findsOneWidget);
    // The server's order: the older lamp first, then the one Home holds.
    expect(tester.getRect(_card('7')).left, lessThan(tester.getRect(_card('40')).left));
    expect(find.byKey(const Key('search-unanswered')), findsNothing);
    expect(find.byKey(const Key('search-more')), findsNothing);
  });

  testOnPhone('a search that does not answer keeps the in-app matches under one quiet line, with Try again', (
    WidgetTester tester,
  ) async {
    final FakeListings listings = FakeListings(<Listing>[lamp()])
      ..onSearch = (_, _) => const ListingSearchAnswer.failed(Failed(FailureReason.noConnection));
    await pumpApp(tester, overrides: _fakes(listings));

    await _type(tester, 'lamp');
    await _answer(tester);
    expect(find.byKey(const Key('search-unanswered')), findsOneWidget);
    expect(find.text(searchUnansweredWords), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(_card('40'), findsOneWidget, reason: 'the match among the listings held stays');
    expect(find.text('1 listing matches “lamp”'), findsOneWidget);
    expect(find.byType(EmptyState), findsNothing, reason: 'never an error page for a search');

    // Nothing held matches either: still the one line, and no "Nothing matches" (the app does not know that).
    await _type(tester, 'zzzz');
    await _answer(tester);
    expect(find.byKey(const Key('search-unanswered')), findsOneWidget);
    expect(find.byType(EmptyState), findsNothing);
    expect(find.text('Nothing matches'), findsNothing);

    // Try again asks at once, and the server's rows replace the line.
    listings.onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('7', 'Zzzz pillow')]);
    final int before = listings.searches.length;
    await tester.tap(find.byKey(const Key('search-retry')));
    await tester.pumpAndSettle();
    expect(listings.searches, hasLength(before + 1));
    expect(find.byKey(const Key('search-unanswered')), findsNothing);
    expect(_card('7'), findsOneWidget);
    expect(find.text('1 listing matches “zzzz”'), findsOneWidget);
  });

  testOnPhone('when the server answers with nothing, Home says Nothing matches', (WidgetTester tester) async {
    final FakeListings listings = FakeListings(<Listing>[lamp()]);
    await pumpApp(tester, overrides: _fakes(listings));
    await _type(tester, 'zzzz');
    expect(find.text('Nothing matches'), findsNothing, reason: 'not before the server has said so');
    expect(find.text('Searching for “zzzz”…'), findsOneWidget);
    await _answer(tester);
    expect(find.text('Nothing matches'), findsOneWidget);
    expect(find.text('0 listings match “zzzz”'), findsOneWidget);
  });

  testOnPhone('"Show more" fetches the next page and adds it; the count is a floor until the last page', (
    WidgetTester tester,
  ) async {
    final FakeListings listings = FakeListings(<Listing>[lamp()])
      ..onSearch = (_, String? cursor) => cursor == null
          ? ListingSearchAnswer.page(<Listing>[_row('40', 'Desk lamp'), _row('7', 'Banker lamp')], nextCursor: 'page-2')
          : ListingSearchAnswer.page(<Listing>[_row('8', 'Lava lamp')]);
    await pumpApp(tester, overrides: _fakes(listings));

    await _type(tester, 'lamp');
    await _answer(tester);
    expect(find.text('2+ listings match “lamp”'), findsOneWidget);
    expect(_card('8'), findsNothing);

    await tester.tap(find.byKey(const Key('search-more')));
    await tester.pumpAndSettle();
    expect(listings.searches.last, (request: const ListingSearchRequest(words: 'lamp'), cursor: 'page-2'));
    expect(_card('40'), findsOneWidget);
    expect(_card('8'), findsOneWidget);
    expect(find.text('3 listings match “lamp”'), findsOneWidget);
    expect(find.byKey(const Key('search-more')), findsNothing, reason: 'that was the last page');
  });

  testOnPhone('a further page that does not load says so under the rows, and Try again fetches it', (
    WidgetTester tester,
  ) async {
    final FakeListings listings = FakeListings(<Listing>[lamp()])
      ..onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('40', 'Desk lamp')], nextCursor: 'page-2');
    await pumpApp(tester, overrides: _fakes(listings));
    await _type(tester, 'lamp');
    await _answer(tester);

    listings.onSearch = (_, _) => const ListingSearchAnswer.failed(Failed(FailureReason.serviceDown));
    await tester.tap(find.byKey(const Key('search-more')));
    await tester.pumpAndSettle();
    expect(find.text('More listings did not load.'), findsOneWidget);
    expect(_card('40'), findsOneWidget);
    expect(find.byKey(const Key('search-unanswered')), findsNothing, reason: 'the search itself did answer');

    listings.onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('8', 'Lava lamp')]);
    await tester.tap(find.byKey(const Key('search-more-retry')));
    await tester.pumpAndSettle();
    expect(_card('8'), findsOneWidget);
    expect(find.text('More listings did not load.'), findsNothing);
  });

  testOnPhone('a filter the server does not know is applied to its rows by the app, and asks nothing new', (
    WidgetTester tester,
  ) async {
    final FakeListings listings = FakeListings(<Listing>[lamp()])
      ..onSearch = (_, _) => ListingSearchAnswer.page(
            <Listing>[_row('40', 'Desk lamp'), _row('7', 'Banker lamp', condition: ListingCondition.fair)],
          );
    await pumpApp(tester, overrides: _fakes(listings));
    await _type(tester, 'lamp');
    await _answer(tester);
    expect(_card('7'), findsOneWidget);

    containerOf(tester).read(listingFiltersProvider.notifier).toggleCondition(ListingCondition.good);
    await _answer(tester);
    expect(_card('40'), findsOneWidget);
    expect(_card('7'), findsNothing);
    expect(find.text('1 listing matches “lamp”'), findsOneWidget);
    expect(listings.searches, hasLength(1));
  });

  testOnPhone('the filters sheet asks the server, and its button states a number only when it has one', (
    WidgetTester tester,
  ) async {
    final FakeListings listings = FakeListings(<Listing>[lamp()])
      ..onSearch = (_, _) => ListingSearchAnswer.page(
            <Listing>[
              for (int i = 100; i < 100 + searchPageSize; i++) _row('$i', 'Thing $i'),
            ],
            nextCursor: 'page-2',
          );
    await pumpApp(tester, overrides: _fakes(listings));
    await tester.tap(find.byKey(const Key('home-filters')));
    await tester.pumpAndSettle();
    expect(find.text('Show 1 listing'), findsOneWidget, reason: 'no filter yet: the one listing Home holds');

    // Other is the last of the eleven category chips: scrolling on to the price chips under them brings it clear of
    // the button.
    await tester.scrollUntilVisible(
      find.byKey(const Key('filter-price-any')),
      150,
      scrollable: find.descendant(of: find.byType(FiltersSheet), matching: find.byType(Scrollable)).first,
    );
    await tester.tap(find.byKey(const Key('filter-category-other')));
    await tester.pump();
    expect(find.text('Show listings'), findsOneWidget, reason: 'the server has not answered yet');

    await _answer(tester);
    final ListingSearchRequest asked = listings.searches.single.request;
    expect(asked.words, isEmpty);
    expect(asked.categorySlugs, CategoryCatalog.builtIn.slugsShownUnder(otherCategorySlug));
    expect(find.text('Show 50+ listings'), findsOneWidget, reason: 'a page of 50 and another to come');

    await tester.tap(find.byKey(const Key('filters-show')));
    await tester.pumpAndSettle();
    expect(find.text('50+ listings match'), findsOneWidget);
    expect(_card('100'), findsOneWidget);
  });

  testOnPhone('a result older than the listings Home holds opens, takes a message, and is there on the way back', (
    WidgetTester tester,
  ) async {
    final FakeChat chat = FakeChat();
    final FakeListings listings = FakeListings(<Listing>[lamp()])
      ..older.add(lamp(id: '7', title: 'Banker lamp'))
      ..onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('7', 'Banker lamp'), _row('40', 'Desk lamp')]);
    await pumpApp(tester, overrides: _fakes(listings, chat));
    await _type(tester, 'lamp');
    await _answer(tester);
    expect(containerOf(tester).read(serverListingsProvider).listings.map((Listing l) => l.id), <String>['40']);

    await tester.tap(_card('7'));
    await tester.pumpAndSettle();
    expect(find.text('This listing is gone'), findsNothing);
    expect(tester.widget<Text>(find.byKey(const Key('detail-title'))).data, 'Banker lamp');
    expect(find.text('Works well.'), findsOneWidget, reason: 'the page fetched the listing in full');
    expect(find.byKey(const Key('detail-save')), findsOneWidget, reason: 'the bookmark button, as on any listing');

    await tester.tap(find.byKey(const Key('detail-message')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('message-box')), 'Is it still there?');
    await tester.pump();
    await tester.tap(find.byKey(const Key('message-send')));
    await tester.pumpAndSettle();
    expect(chat.started.single.id, '7');
    expect(chat.started.single.kind, ChatSubjectKind.item);
    await tester.tap(find.byKey(const Key('sheet-done')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();
    expect(find.text('2 listings match “lamp”'), findsOneWidget);
    expect(_card('7'), findsOneWidget);
    expect(_card('40'), findsOneWidget);
    expect(listings.searches, hasLength(1), reason: 'coming back asked nothing again');
  });

  testOnPhone('a search typed after a listing\'s page was opened and closed is asked like any other', (
    WidgetTester tester,
  ) async {
    // Opening a page reads the search's state (a result may be opened from its row), and closing it leaves that
    // state with nobody watching. The next search must still be noticed.
    final FakeListings listings = FakeListings(<Listing>[lamp()])
      ..onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('40', 'Desk lamp')]);
    await pumpApp(tester, overrides: _fakes(listings));
    await tester.tap(find.byKey(const Key('card-history-40')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detail-title')), findsOneWidget);
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();

    await _type(tester, 'lamp');
    await _answer(tester);
    expect(listings.searches.single.request, const ListingSearchRequest(words: 'lamp'));
    expect(find.text('1 listing matches “lamp”'), findsOneWidget);
  });

  testOnPhone('a college with more up than Home holds: a filter only the app knows says its count is a floor', (
    WidgetTester tester,
  ) async {
    // Home is given its limit of 200, so there may be older listings the app never saw. Condition is a filter the
    // server does not have, so the app filters the 200 it holds, and says that is what it did.
    final FakeListings listings = FakeListings(<Listing>[
      for (int i = 0; i < homeListingsLimit - 2; i++) _row('$i', 'Thing $i'),
      _row('500', 'Worn desk', condition: ListingCondition.fair),
      _row('501', 'Worn chair', condition: ListingCondition.fair),
    ]);
    await pumpApp(tester, overrides: _fakes(listings));
    expect(containerOf(tester).read(serverListingsProvider).reachedLimit, isTrue);

    containerOf(tester).read(listingFiltersProvider.notifier).toggleCondition(ListingCondition.fair);
    await _answer(tester);
    expect(listings.searches, isEmpty);
    expect(find.text('2+ listings match'), findsOneWidget);
    expect(_card('500'), findsOneWidget);
    expect(find.byKey(const Key('search-held-only')), findsOneWidget);
    expect(find.text(searchHeldOnlyWords), findsOneWidget);

    await tester.tap(find.byKey(const Key('home-filters')));
    await tester.pumpAndSettle();
    expect(find.text('Show 2+ listings'), findsOneWidget);
  });

  testOnPhone('a result that is gone by the time it is opened says so, and leaves the results', (
    WidgetTester tester,
  ) async {
    // The server's search still lists 99, but the listing itself is no longer there.
    final FakeListings listings = FakeListings(<Listing>[lamp()])
      ..onSearch = (_, _) => ListingSearchAnswer.page(<Listing>[_row('99', 'Sold lamp'), _row('40', 'Desk lamp')]);
    await pumpApp(tester, overrides: _fakes(listings));
    await _type(tester, 'lamp');
    await _answer(tester);

    await tester.tap(_card('99'));
    await tester.pumpAndSettle();
    expect(find.text('This listing is gone'), findsOneWidget);
    await tester.tap(find.byKey(const Key('page-back')));
    await tester.pumpAndSettle();
    expect(_card('99'), findsNothing);
    expect(_card('40'), findsOneWidget);
    expect(find.text('1 listing matches “lamp”'), findsOneWidget);
  });
}
