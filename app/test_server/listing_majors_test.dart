// "Useful for these majors" in the SERVER build (export F, spec 4.4), on the phone and in a laptop window: the listing
// form asks it from the list the sign-up asks from; the majors ticked are sent, come back on the edit form, and
// unticking them all sends an empty list, which clears them; Home's second row, the filter's chips and the listing's
// page then show them. Course and Pickup spot stay out. And the translation of the five conditions (spec 4.5).
// Run with the command in README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/inset_chip.dart';
import 'package:lcm/features/auth/data/majors.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/home_feed.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/data/serverpod_listings_api.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart' show testOnDesktop;
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import 'auction_sides.dart';
import 'fakes.dart';

/// A calculator, posted by student [sellerId], useful for [majors].
Listing _calculator({
  List<String> majors = const <String>[],
  String sellerId = '12',
  ListingCondition condition = ListingCondition.good,
}) =>
    Listing(
      id: '40',
      title: 'Graphing calculator',
      price: 45,
      categorySlug: 'other',
      condition: condition,
      description: 'Works.',
      seller: Seller(id: sellerId, name: sellerId == '12' ? 'sara_k' : 'covy', major: '', verified: true),
      pickupSpot: '',
      postedAt: noon,
      photoCount: 0,
      majors: majors,
      tenantId: collegeId,
    );

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Finder _box(String key) => find.descendant(
      of: _keyed(key),
      matching: find.byType(EditableText, skipOffstage: false),
      skipOffstage: false,
    );

Future<void> _show(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, String key) async {
  await _show(tester, key);
  await tester.tap(_keyed(key));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String key, String words) async {
  await _show(tester, key);
  await tester.enterText(_box(key), words);
  await tester.pumpAndSettle();
}

/// The majors the form offers, in order, and whether each is ticked.
Map<String, bool> _offered(WidgetTester tester) => <String, bool>{
      for (final InsetChip chip in tester.widgetList<InsetChip>(find.byType(InsetChip, skipOffstage: false)))
        if (chip.key case ValueKey<String>(:final String value) when value.startsWith('post-major-'))
          chip.label: chip.selected,
    };

void _onBoth(String description, Future<void> Function(WidgetTester tester, bool laptop) body) {
  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
      '$description, ${laptop ? 'in a laptop window' : 'on the phone'}',
      (WidgetTester tester) async {
        await body(tester, laptop);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

// ─── The real calls, with a client that keeps what it was sent ────────────────

class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

class _Listings extends api.EndpointListings {
  _Listings() : super(_NoNetwork());

  final List<api.ListingDraft> sent = <api.ListingDraft>[];

  @override
  Future<api.CreateListingResult> createListing(api.ListingDraft draft, String requestId) async {
    sent.add(draft);
    return api.CreateListingResult(outcome: api.Outcome(code: api.OutcomeCode.success), listingId: 40);
  }

  @override
  Future<api.ListingResult> updateMyListing(int listingId, api.ListingDraft draft) async {
    sent.add(draft);
    return api.ListingResult(
      outcome: api.Outcome(code: api.OutcomeCode.success),
      unavailable: false,
    );
  }
}

class _Client extends api.Client {
  _Client(this._fake) : super('http://api.test/');

  final _Listings _fake;

  @override
  api.EndpointListings get listings => _fake;
}

api.ListingCard _card({List<String>? majors, api.ListingCondition condition = api.ListingCondition.good}) =>
    api.ListingCard(
      id: 40,
      title: 'Graphing calculator',
      categorySlug: 'other',
      condition: condition,
      saleFormat: api.SaleFormat.fixed,
      status: api.ListingStatus.available,
      priceCents: 4500,
      sellerId: 31,
      createdAt: noon.toUtc(),
      majors: majors,
    );

api.ListingDetail _detail({List<String>? majors, api.ListingCondition condition = api.ListingCondition.good}) =>
    api.ListingDetail(
      id: 40,
      title: 'Graphing calculator',
      description: 'Works.',
      categorySlug: 'other',
      condition: condition,
      saleFormat: api.SaleFormat.fixed,
      status: api.ListingStatus.available,
      priceCents: 4500,
      photoUrls: const <String>[],
      sellerId: 31,
      sellerUsername: 'covy',
      sellerRatingSum: 0,
      sellerRatingCount: 0,
      isMine: false,
      createdAt: noon.toUtc(),
      updatedAt: noon.toUtc(),
      majors: majors,
    );

void main() {
  setUpAll(loadRealFontOnPhone);

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  group('FA 4.4: the translation', () {
    test('a form always sends its whole list of majors, an empty one when none is ticked', () async {
      final _Listings server = _Listings();
      final ServerpodListingsApi real =
          ServerpodListingsApi(_Client(server), (DateTime? _, {required Duration took}) {});
      const ListingDraft draft = ListingDraft(title: 'Lamp', categorySlug: 'other', priceText: '5');
      await real.create(draft.copyWith(majors: <String>{'Finance', 'Accounting'}), requestId: 'r1');
      await real.create(draft, requestId: 'r2');
      await real.update('40', draft.copyWith(majors: <String>{'Biology'}));
      await real.update('40', draft);
      expect(<List<String>?>[for (final api.ListingDraft d in server.sent) d.majors], <List<String>?>[
        <String>['Accounting', 'Finance'],
        const <String>[],
        <String>['Biology'],
        const <String>[],
      ]);
    });

    test('a card and a listing in full carry their majors; an older server\'s carry none', () {
      expect(listingFromCard(_card(majors: <String>['Biology']), collegeId).majors, <String>['Biology']);
      expect(listingFromDetail(_detail(majors: <String>['Biology']), collegeId).majors, <String>['Biology']);
      expect(listingFromCard(_card(), collegeId).majors, isEmpty);
      expect(listingFromDetail(_detail(), collegeId).majors, isEmpty);
    });
  });

  test('FA 4.5: each of the five conditions goes out and comes back as itself, Worn among them', () async {
    const Map<ListingCondition, api.ListingCondition> words = <ListingCondition, api.ListingCondition>{
      ListingCondition.newItem: api.ListingCondition.brand_new,
      ListingCondition.likeNew: api.ListingCondition.like_new,
      ListingCondition.good: api.ListingCondition.good,
      ListingCondition.fair: api.ListingCondition.fair,
      ListingCondition.worn: api.ListingCondition.worn,
    };
    expect(words.keys, ListingCondition.values);
    final _Listings server = _Listings();
    final ServerpodListingsApi real = ServerpodListingsApi(_Client(server), (DateTime? _, {required Duration took}) {});
    for (final MapEntry<ListingCondition, api.ListingCondition> word in words.entries) {
      await real.create(
        ListingDraft(title: 'Lamp', categorySlug: 'other', priceText: '5', condition: word.key),
        requestId: word.key.name,
      );
      expect(server.sent.last.condition, word.value);
      expect(listingFromCard(_card(condition: word.value), collegeId).condition, word.key);
      expect(listingFromDetail(_detail(condition: word.value), collegeId).condition, word.key);
    }
  });

  _onBoth('FA 4.4: the form offers the sign-up list, and sends the majors ticked; no course and no pickup spot', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final SellerListings listings = SellerListings();
    await startSidesApp(tester, listings: listings, laptop: laptop);
    await openPage(tester, RoutePaths.postListing);
    await _type(tester, 'post-title', 'Calculus textbook');
    await _press(tester, 'post-category-$textbooksCategorySlug');
    expect(find.text('Useful for these majors', skipOffstage: false), findsOneWidget);
    expect(_offered(tester), <String, bool>{for (final String m in MajorCatalog.builtIn.open) m: false},
        reason: 'the whole list, though no listing carries a major yet');
    expect(_keyed('post-course'), findsNothing);
    expect(find.text('Pickup spot', skipOffstage: false), findsNothing);
    await _type(tester, 'post-price', '5');
    await _press(tester, 'post-major-Mathematics');
    await _press(tester, 'post-major-Finance');
    await tester.tap(_keyed('post-submit'));
    await tester.pumpAndSettle();
    expect(listings.sentDrafts.single.majors, <String>{'Mathematics', 'Finance'});
  });

  _onBoth('FA 4.4: the edit form shows the majors saved, one no longer on the list too, and can clear them', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final Listing mine = _calculator(majors: const <String>['Biology', 'Nursing']);
    final SellerListings listings = SellerListings(<Listing>[mine]);
    listings.onDetail = (String _) => ListingAnswer.found(mine);
    await startSidesApp(tester, listings: listings, laptop: laptop);
    await openPage(tester, RoutePaths.editListing('40'));
    expect(_offered(tester), <String, bool>{
      for (final String m in MajorCatalog.builtIn.open) m: m == 'Biology',
      'Nursing': true,
    });
    await _press(tester, 'post-major-Biology');
    await _press(tester, 'post-major-Nursing');
    expect(_offered(tester).values, everyElement(isFalse));
    expect(_keyed('post-major-Nursing'), findsOneWidget, reason: 'it can be ticked again until the form is saved');
    await tester.tap(_keyed('post-submit'));
    await tester.pumpAndSettle();
    expect(listings.sentDrafts.single.majors, isEmpty);
  });

  _onBoth('FA 4.4: once a listing carries majors, Home\'s second row, the filter and the page show them', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final Listing theirs = _calculator(majors: const <String>['Biology', 'Finance'], sellerId: '31');
    final SellerListings listings = SellerListings(<Listing>[theirs, lamp(id: '41')])
      // Row 1 shows the lamp alone, so the calculator is left for row 2.
      ..onRecommended = (int _) => RecommendedRow(listings: <Listing>[lamp(id: '41')], personal: false);
    final app = await startSidesApp(
      tester,
      listings: listings,
      profiles: FakeProfiles()..major = 'Biology',
      laptop: laptop,
    );
    final HomeRow second = app.c.read(homeRowsProvider)[1];
    expect((second.title, second.kickerWords), ('Recommended based on major', 'Biology'));
    expect(second.listings.single.id, '40');
    expect(app.c.read(listingMajorsProvider), <String>['Biology', 'Finance']);
    await openPage(tester, RoutePaths.listing('40'));
    expect(find.text('Useful for', skipOffstage: false), findsOneWidget);
    expect(find.text('Biology, Finance', skipOffstage: false), findsOneWidget);
  });
}
