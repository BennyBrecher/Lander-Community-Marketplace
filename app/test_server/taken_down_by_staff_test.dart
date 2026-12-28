// Pages that say who took a post down, and the seller's count of days, in the SERVER build (export F, spec 5.3 and
// 5.5):
//   - a listing LCM staff took down tells its seller "LCM staff took this listing down", never "You deleted this
//     listing", not even while only a card's short row of it is held; nobody else is told;
//   - a service LCM staff unlisted tells its owner so, on a phone and in a laptop's window, each with its own
//     days-left line; an owner who unlisted it themselves, and every other student, read what they read before;
//   - the days a taken-down listing has left are counted from the day the SERVER says it deletes it (deleteAfter),
//     on its page and in the seller's taken-down rows; from the take-down, 30 days, when the server did not say.
// Run with the command in README.md.
import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/seller_ratings.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/businesses/data/business.dart' show BusinessStatus;
import 'package:lcm/features/businesses/data/my_business.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/businesses/data/serverpod_services.dart';
import 'package:lcm/features/businesses/data/service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_sales.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/data/serverpod_listings_api.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/presentation/listing_detail_screen.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart' show useWindow;
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import 'auction_app.dart' show NoSellerRatings;
import 'auction_fakes.dart' show VeiledListings;
import 'connected_fakes.dart';
import 'fakes.dart';

/// Stands where the network would be: the fake endpoints never reach it, and say so if they ever did.
class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

api.Outcome _ok() => api.Outcome(code: api.OutcomeCode.success);

/// The moment these tests run at. The app's wall clock is frozen here; the server's times are in UTC.
final DateTime _now = DateTime(2026, 12, 15, 12);
final DateTime _utc = DateTime.utc(2026, 12, 15, 12);

/// Taken down two days ago; the server deletes it ten days from now (its rule is not 30 days).
final DateTime _takenDown = _utc.subtract(const Duration(days: 2));
final DateTime _deleteAfter = _utc.add(const Duration(days: 10));

/// The whole days from the tests' now to [end], a part day counting as one: what the pages should say.
int _daysTo(DateTime end) => (end.toLocal().difference(_now).inMinutes / Duration.minutesPerDay).ceil();

// ─── A service ────────────────────────────────────────────────────────────────

/// Service 9, unlisted. [ownerId] 12 is sara, the student signed in. [byStaff] is what the server sends about who
/// unlisted it (it sends it to the owner alone).
api.ServiceDetail _service({int ownerId = 12, bool? byStaff}) => api.ServiceDetail(
      id: 9,
      name: 'Fade Street',
      categoryId: 20,
      description: 'Haircuts in the dorm lobby.',
      hours: 'Sun 2-6 pm',
      area: 'Dorm lobby',
      ownerId: ownerId,
      ownerUsername: ownerId == 12 ? 'sara_k' : 'owner_$ownerId',
      ratingCount: 0,
      status: api.ServiceStatus.unlisted,
      isMine: ownerId == 12,
      bookmarked: ownerId != 12,
      unlistedAt: _takenDown,
      deleteAfter: _deleteAfter,
      takenDownByStaff: byStaff,
      createdAt: _utc.subtract(const Duration(days: 40)),
    );

/// Serverpod's Business endpoint, for one service's page.
class _Business extends api.EndpointBusiness {
  _Business(this.page) : super(_NoNetwork());

  final api.ServiceDetail page;

  @override
  Future<api.ServiceSearchResult> searchServices({
    String? query,
    int? categoryId,
    String? cursor,
    required int pageSize,
  }) async =>
      api.ServiceSearchResult(outcome: _ok(), items: <api.ServiceCard>[]);

  @override
  Future<api.ServiceResult> getService(int serviceId) async => api.ServiceResult(outcome: _ok(), service: page);
}

/// Serverpod's Listings endpoint, for its one shared call: the category list (one service category).
class _Categories extends api.EndpointListings {
  _Categories() : super(_NoNetwork());

  @override
  Future<api.CategoriesResult> listCategories() async => api.CategoriesResult(
        outcome: _ok(),
        categories: <api.CategoryView>[
          api.CategoryView(
            id: 20,
            kind: api.CategoryKind.service,
            slug: 'barber-grooming',
            name: 'Barber & grooming',
            sortOrder: 1208,
            freeOnly: false,
          ),
        ],
      );
}

/// Her business dashboard with one service on it, which LCM staff took down.
class _OneTakenDown implements MyBusinessApi {
  @override
  Future<MyBusinessAnswer> load() async => MyBusinessLoaded(
        MyBusiness(
          services: <MyService>[
            MyService(
              id: '9',
              name: 'Fade Street',
              categoryName: 'Barber & grooming',
              status: BusinessStatus.unlisted,
              viewsTotal: 0,
              views14: 0,
              bookmarksTotal: 0,
              bookmarks14: 0,
              chatsTotal: 0,
              chats14: 0,
              awaitingReply: 0,
              days: const <MyServiceDay>[],
              unlistedAt: _takenDown.toLocal(),
              deleteAfter: _deleteAfter.toLocal(),
              takenDownByStaff: true,
            ),
          ],
          inbox: const <MyServiceChat>[],
          events: const <MyServiceEvent>[],
          rating: null,
          unlistedDays: 12,
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

/// A service's ratings: none, and nothing the student may do. The ratings have tests of their own.
class _NoRatings implements ServiceRatingsApi {
  @override
  Future<ServiceRatingsAnswer> load(String serviceId, {String? cursor}) async => ServiceRatingsLoaded(
        ServiceRatingsPage(
          serviceId: serviceId,
          summary: null,
          ratings: const <ServiceRating>[],
          mayRate: false,
          mayReport: false,
        ),
      );

  @override
  Future<Outcome> rate(String serviceId, {required int stars, String? body}) async => const NotAllowed('No.');

  @override
  Future<Outcome> report(String ratingId) async => const NotAllowed('No.');
}

// ─── A listing ────────────────────────────────────────────────────────────────

/// Listing 40, taken down, as the app holds it once the server's page of it was translated. [sellerId] 12 is sara.
/// [short]: as a card's short row has it instead (her taken-down rows on Account): no description, no seller name,
/// and no word on who took it down.
Listing _lamp({String sellerId = '12', bool byStaff = false, DateTime? removedAt, bool short = false}) => Listing(
      id: '40',
      title: 'Desk lamp',
      price: 15,
      categorySlug: otherCategorySlug,
      condition: ListingCondition.good,
      description: short ? '' : 'Works well.',
      seller: Seller(
        id: sellerId,
        name: short ? '' : (sellerId == '12' ? 'sara_k' : 'covy'),
        major: '',
        verified: true,
      ),
      pickupSpot: '',
      postedAt: _now.subtract(const Duration(days: 20)),
      photoCount: 0,
      tenantId: collegeId,
      status: ListingStatus.unbrowsable,
      removedAt: removedAt ?? _now.subtract(const Duration(days: 18)),
      takenDownByStaff: byStaff,
    );

/// The server's own page of listing 40, taken down.
api.ListingDetail _lampPage({DateTime? deleteAfter, bool? byStaff, bool down = true}) => api.ListingDetail(
      id: 40,
      title: 'Desk lamp',
      description: 'Works well.',
      categorySlug: 'other',
      condition: api.ListingCondition.good,
      saleFormat: api.SaleFormat.fixed,
      status: down ? api.ListingStatus.unbrowsable : api.ListingStatus.available,
      priceCents: 1500,
      photoUrls: <String>[],
      sellerId: 12,
      sellerUsername: 'sara_k',
      sellerRatingSum: 0,
      sellerRatingCount: 0,
      isMine: true,
      unlistedAt: down ? _takenDown : null,
      createdAt: _utc.subtract(const Duration(days: 20)),
      updatedAt: _takenDown,
      deleteAfter: deleteAfter,
      takenDownByStaff: byStaff,
    );

// ─── The app ──────────────────────────────────────────────────────────────────

List<Override> _fakes({FakeListings? listings, api.ServiceDetail? service, MyBusinessApi? business}) => <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(listings ?? FakeListings()),
      sellerRatingsApiProvider.overrideWithValue(NoSellerRatings()),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
      servicesApiProvider.overrideWithValue(
        service == null ? NoServices() : ServerpodServicesApi(_Business(service), _Categories()),
      ),
      myBusinessApiProvider.overrideWithValue(business ?? NoBusiness()),
      bookmarksApiProvider.overrideWithValue(NoBookmarks()),
      serviceRatingsApiProvider.overrideWithValue(_NoRatings()),
      lookingForApiProvider.overrideWithValue(NoLookingFor()),
      adminApiProvider.overrideWithValue(
        DemoAdminApi.as(const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'), clock: () => _now),
      ),
    ];

/// The app signed in as sara on a 390-wide phone, or in a 1280-wide laptop window, with [address] open.
Future<void> _open(WidgetTester tester, String address, {required bool laptop, required List<Override> fakes}) async {
  await pumpApp(tester, now: _now, overrides: fakes);
  if (laptop) {
    await useWindow(tester, const Size(1280, 800));
  } else {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
    tester.view.viewPadding = tester.view.padding;
    await tester.pumpAndSettle();
  }
  unawaited(containerOf(tester).read(appRouterProvider).push(address));
  await tester.pumpAndSettle();
}

/// Runs [body] on the phone and in the laptop window.
void _onBoth(String description, Future<void> Function(WidgetTester tester, bool laptop) body) {
  for (final bool laptop in <bool>[false, true]) {
    testWidgets(
      '${laptop ? 'laptop' : 'phone'}: $description',
      (WidgetTester tester) => body(tester, laptop),
      variant: TargetPlatformVariant.only(laptop ? TargetPlatform.macOS : TargetPlatform.iOS),
    );
  }
}

/// Every line of words inside the thing with [key], with an unbreakable space read as a plain one.
List<String> _wordsIn(WidgetTester tester, String key) => <String>[
      for (final Text t in tester.widgetList<Text>(
        find.descendant(
          of: find.byKey(Key(key), skipOffstage: false),
          matching: find.byType(Text, skipOffstage: false),
        ),
      ))
        if (t.data != null) t.data!.replaceAll('\u00A0', ' '),
    ];

String _banner(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('detail-unavailable-words'), skipOffstage: false)).data!;

void main() {
  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  group('FA 5.3, a listing', () {
    setUpAll(loadRealFontOnPhone);

    _onBoth('LCM staff took it down: its seller is told so, and how long it stays', (
      WidgetTester tester,
      bool laptop,
    ) async {
      final FakeListings listings = FakeListings()..older.add(_lamp(byStaff: true));
      await _open(tester, RoutePaths.listing('40'), laptop: laptop, fakes: _fakes(listings: listings));
      expect(find.text('Item No Longer Available'), findsOneWidget);
      expect(_banner(tester), 'LCM staff took this listing down. It is gone for good in 12 days.');
      expect(find.textContaining('You deleted this listing'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    _onBoth('she took it down herself: "You deleted this listing", as before', (
      WidgetTester tester,
      bool laptop,
    ) async {
      final FakeListings listings = FakeListings()..older.add(_lamp());
      await _open(tester, RoutePaths.listing('40'), laptop: laptop, fakes: _fakes(listings: listings));
      expect(_banner(tester), 'You deleted this listing. It is gone for good in 12 days.');
      expect(find.textContaining('LCM staff'), findsNothing);
    });

    // The seller's taken-down rows are cards: they do not say who took the listing down. Only the listing's own read
    // does, so until it answers the page must not say "You deleted this listing" about one staff took down.
    _onBoth('opened from her taken-down rows: only how long it stays, until the listing\'s own read says who', (
      WidgetTester tester,
      bool laptop,
    ) async {
      final Completer<ListingAnswer> read = Completer<ListingAnswer>();
      final VeiledListings listings = VeiledListings()
        ..takenDown.add(
          TakenDownListing(listing: _lamp(short: true), sale: const ListingSale(listingId: '40', locked: false)),
        )
        ..onDetail = (String _) => read.future;
      await _open(tester, RoutePaths.home, laptop: laptop, fakes: _fakes(listings: listings));
      await containerOf(tester).read(serverListingsProvider.notifier).refreshTakenDown();
      unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.listing('40')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(_banner(tester), 'It is gone for good in 12 days.');
      expect(find.textContaining('You deleted this listing'), findsNothing);

      read.complete(ListingAnswer.found(_lamp(byStaff: true)));
      await tester.pumpAndSettle();
      expect(_banner(tester), 'LCM staff took this listing down. It is gone for good in 12 days.');
    });

    _onBoth('and when that read does not get through, it still says nothing about who', (
      WidgetTester tester,
      bool laptop,
    ) async {
      final VeiledListings listings = VeiledListings()
        ..takenDown.add(
          TakenDownListing(listing: _lamp(short: true), sale: const ListingSale(listingId: '40', locked: false)),
        )
        ..onDetail = (String _) => const ListingAnswer.failed(Failed(FailureReason.serviceDown));
      await _open(tester, RoutePaths.home, laptop: laptop, fakes: _fakes(listings: listings));
      await containerOf(tester).read(serverListingsProvider.notifier).refreshTakenDown();
      unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.listing('40')));
      await tester.pumpAndSettle();
      expect(listings.details, contains('40'), reason: 'the page did ask');
      expect(_banner(tester), 'It is gone for good in 12 days.');
      expect(find.textContaining('You deleted this listing'), findsNothing);
    });

    test('the sentences: one day, many days, and nobody but the seller is ever told it was staff', () {
      expect(
        unavailableWords(UnavailableViewer.seller, 1, byStaff: true),
        'LCM staff took this listing down. It is gone for good in 1 day.',
      );
      expect(
        unavailableWords(UnavailableViewer.seller, 30, byStaff: true),
        'LCM staff took this listing down. It is gone for good in 30 days.',
      );
      // A short row does not say who: the seller reads the days alone, staff or not.
      expect(unavailableWords(UnavailableViewer.seller, 12, whoKnown: false), 'It is gone for good in 12 days.');
      expect(
        unavailableWords(UnavailableViewer.seller, 12, byStaff: true, whoKnown: false),
        'It is gone for good in 12 days.',
      );
      for (final UnavailableViewer viewer in UnavailableViewer.values) {
        if (viewer == UnavailableViewer.seller) continue;
        expect(unavailableWords(viewer, 12, byStaff: true), unavailableWords(viewer, 12), reason: viewer.name);
        expect(unavailableWords(viewer, 12, byStaff: true), isNot(contains('LCM staff')), reason: viewer.name);
        expect(unavailableWords(viewer, 12, whoKnown: false), unavailableWords(viewer, 12), reason: viewer.name);
      }
    });

    test('what the server sends: true for the seller of a listing that is down, and nothing else', () {
      expect(listingFromDetail(_lampPage(byStaff: true), collegeId).takenDownByStaff, isTrue);
      expect(listingFromDetail(_lampPage(byStaff: false), collegeId).takenDownByStaff, isFalse);
      expect(listingFromDetail(_lampPage(), collegeId).takenDownByStaff, isFalse, reason: 'an older server is silent');
      expect(listingFromDetail(_lampPage(byStaff: true, down: false), collegeId).takenDownByStaff, isFalse,
          reason: 'a listing that is up was not taken down');
    });
  });

  group('FA 5.5, the seller\'s count of days', () {
    test('a listing\'s own page: counted to the day the server deletes it; 30 days from the take-down without one',
        () {
      final Listing ruled = listingFromDetail(_lampPage(deleteAfter: _deleteAfter), collegeId);
      expect(ruled.daysLeftInBookmarks(_now), _daysTo(_deleteAfter));
      expect(ruled.daysLeftInBookmarks(_now), inInclusiveRange(10, 11), reason: 'the server\'s ten days, not 28');
      expect(ruled.isPurgedAt(_deleteAfter.toLocal()), isTrue);
      expect(ruled.isPurgedAt(_deleteAfter.toLocal().subtract(const Duration(minutes: 1))), isFalse);

      final Listing unruled = listingFromDetail(_lampPage(), collegeId);
      expect(unruled.removedAt, _takenDown.toLocal());
      expect(unruled.daysLeftInBookmarks(_now), _daysTo(_takenDown.add(bookmarkWindow)));
      expect(unruled.daysLeftInBookmarks(_now), inInclusiveRange(28, 29));

      expect(listingFromDetail(_lampPage(deleteAfter: _deleteAfter, down: false), collegeId).removedAt, isNull,
          reason: 'a listing that is up has no days to count');
    });

    test('her taken-down rows: the same, from the row\'s deleteAfter', () {
      api.MyTakenDownListing row({DateTime? deleteAfter, bool? byStaff}) => api.MyTakenDownListing(
            listing: api.ListingCard(
              id: 40,
              title: 'Desk lamp',
              categorySlug: 'other',
              condition: api.ListingCondition.good,
              saleFormat: api.SaleFormat.fixed,
              status: api.ListingStatus.unbrowsable,
              priceCents: 1500,
              sellerId: 12,
              createdAt: _utc.subtract(const Duration(days: 20)),
            ),
            takenDownAt: _takenDown,
            sale: api.ListingSale(listingId: 40, locked: false),
            deleteAfter: deleteAfter,
            takenDownByStaff: byStaff,
          );
      // A5.6: and who took it down, when the server says.
      expect(listingFromTakenDown(row(byStaff: true), collegeId).takenDownByStaff, isTrue);
      expect(listingFromTakenDown(row(byStaff: false), collegeId).takenDownByStaff, isFalse);
      expect(listingFromTakenDown(row(), collegeId).takenDownByStaff, isFalse, reason: 'an older server is silent');
      final Listing ruled = listingFromTakenDown(row(deleteAfter: _deleteAfter), collegeId);
      expect(ruled.status, ListingStatus.unbrowsable);
      expect(ruled.daysLeftInBookmarks(_now), _daysTo(_deleteAfter));
      final Listing unruled = listingFromTakenDown(row(), collegeId);
      expect(unruled.removedAt, _takenDown.toLocal());
      expect(unruled.daysLeftInBookmarks(_now), _daysTo(_takenDown.add(bookmarkWindow)));
    });

    _onBoth('the page says the server\'s days', (WidgetTester tester, bool laptop) async {
      final Listing lamp = _lamp(
        byStaff: true,
        removedAt: listingFromDetail(_lampPage(deleteAfter: _deleteAfter), collegeId).removedAt,
      );
      final FakeListings listings = FakeListings()..older.add(lamp);
      await _open(tester, RoutePaths.listing('40'), laptop: laptop, fakes: _fakes(listings: listings));
      final int days = _daysTo(_deleteAfter);
      expect(_banner(tester), 'LCM staff took this listing down. It is gone for good in $days days.');
    });
  });

  group('A5.6, her row on Account', () {
    setUpAll(loadRealFontOnPhone);

    FakeListings rows() => FakeListings()
      ..takenDown.addAll(<TakenDownListing>[
        for (final (String id, bool byStaff) in <(String, bool)>[('40', true), ('41', false)])
          TakenDownListing(
            listing: listingFromTakenDown(
              api.MyTakenDownListing(
                listing: api.ListingCard(
                  id: int.parse(id),
                  title: byStaff ? 'Desk lamp with a USB port and a spare bulb' : 'Old bike',
                  categorySlug: 'other',
                  condition: api.ListingCondition.good,
                  saleFormat: api.SaleFormat.fixed,
                  status: api.ListingStatus.unbrowsable,
                  priceCents: 1500,
                  sellerId: 12,
                  createdAt: _utc.subtract(const Duration(days: 20)),
                ),
                takenDownAt: _takenDown,
                sale: api.ListingSale(listingId: int.parse(id), locked: false),
                // The other row says nothing about who, as an older server's does.
                takenDownByStaff: byStaff ? true : null,
              ),
              collegeId,
            ),
            sale: ListingSale(listingId: id, locked: false),
          ),
      ]);

    _onBoth('one LCM staff took down says so and asks nothing; one she deleted reads as before', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await _open(tester, RoutePaths.account, laptop: laptop, fakes: _fakes(listings: rows()));
      for (final Size window in laptop ? const <Size>[Size(1280, 800), Size(1024, 768), Size(1920, 1000)] : <Size>[]) {
        await useWindow(tester, window);
        expect(_wordsIn(tester, 'account-down-state-40'), <String>['Taken down by LCM staff']);
        final RenderParagraph drawn = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byKey(const Key('account-down-state-40'), skipOffstage: false),
            matching: find.byType(RichText, skipOffstage: false),
          ),
        );
        expect(drawn.didExceedMaxLines, isFalse, reason: 'whole at $window');
        expect(tester.takeException(), isNull);
      }
      expect(_wordsIn(tester, 'account-down-state-40'), <String>['Taken down by LCM staff']);
      expect(find.byKey(const Key('account-sale-ask-40'), skipOffstage: false), findsNothing);
      expect(_wordsIn(tester, 'account-down-state-41'), <String>['Deleted']);
      expect(find.byKey(const Key('account-sale-ask-41'), skipOffstage: false), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Desk lamp with a USB port and a spare bulb, taken down by LCM staff. Opens it.'),
            skipOffstage: false),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('FA 5.3, a service', () {
    setUpAll(loadRealFontOnPhone);

    final int days = _daysTo(_deleteAfter);

    _onBoth('LCM staff unlisted it: its owner is told so, with the days-left line', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await _open(tester, RoutePaths.service('9'), laptop: laptop, fakes: _fakes(service: _service(byStaff: true)));
      final List<String> said = _wordsIn(tester, 'flyer-status');
      if (laptop) {
        expect(said, <String>[
          'LCM staff took this service down',
          'It is off the Service Hub and out of search. Students who bookmarked it can still open it for $days more '
              'days, then it is deleted for good.',
        ]);
      } else {
        expect(said, <String>[
          'Service No Longer Available',
          'LCM staff took this service down. It stays in bookmarks for $days more days, then it is gone for good.',
        ]);
      }
      expect(find.textContaining('You unlisted', skipOffstage: false), findsNothing);
      expect(find.textContaining('Its owner unlisted it', skipOffstage: false), findsNothing);
      expect(tester.takeException(), isNull);
    });

    /// The words of the quiet row under My services, once Account is scrolled down to it.
    Future<String> quiet(WidgetTester tester) async {
      final Finder row = find.byKey(const Key('account-no-services'));
      await tester.scrollUntilVisible(row, 240,
          scrollable: find.descendant(of: find.byType(AccountScreen), matching: find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      final RichText words = tester.widget(find.descendant(of: row, matching: find.byType(RichText)));
      return words.text.toPlainText().replaceAll('\u00A0', ' ');
    }

    // Export F's look, V2 and V12: her only service, taken down.
    _onBoth('it is her only one: Account says none is listed now, and the dashboard says who took it down', (
      WidgetTester tester,
      bool laptop,
    ) async {
      await _open(tester, RoutePaths.account, laptop: laptop, fakes: _fakes(business: _OneTakenDown()));
      expect(await quiet(tester), 'No listed services right now. The Business dashboard shows what is unlisted.');
      expect(find.textContaining('1 unlisted.'), findsOneWidget);
      unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.business));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('LCM staff took Fade Street down: 10 days left, then it is deleted for',
            skipOffstage: false),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    _onBoth('with no service at all Account says what it said', (WidgetTester tester, bool laptop) async {
      await _open(tester, RoutePaths.account, laptop: laptop, fakes: _fakes());
      expect(await quiet(tester), 'No services yet. Yours will show here.');
    });

    _onBoth('she unlisted it herself: what she read before', (WidgetTester tester, bool laptop) async {
      await _open(tester, RoutePaths.service('9'), laptop: laptop, fakes: _fakes(service: _service()));
      final List<String> said = _wordsIn(tester, 'flyer-status');
      expect(said.first, laptop ? 'You unlisted this service' : 'Service No Longer Available');
      if (!laptop) expect(said.last, startsWith('Its owner unlisted it, so it cannot be contacted.'));
      expect(find.textContaining('LCM staff', skipOffstage: false), findsNothing);
    });

    _onBoth('another student\'s service: never told it was staff, whatever arrives', (
      WidgetTester tester,
      bool laptop,
    ) async {
      final api.ServiceDetail theirs = _service(ownerId: 31, byStaff: true);
      await _open(tester, RoutePaths.service('9'), laptop: laptop, fakes: _fakes(service: theirs));
      final List<String> said = _wordsIn(tester, 'flyer-status');
      expect(said.first, 'Service No Longer Available');
      expect(said.last, startsWith('Its owner unlisted it, so it cannot be contacted.'));
      expect(find.textContaining('LCM staff', skipOffstage: false), findsNothing);
    });

    test('what the server sends: true for the owner of a service that is unlisted, and nothing else', () {
      expect(serviceFromDetail(_service(byStaff: true)).takenDownByStaff, isTrue);
      expect(serviceFromDetail(_service(byStaff: false)).takenDownByStaff, isFalse);
      expect(serviceFromDetail(_service()).takenDownByStaff, isFalse, reason: 'an older server says nothing');
      final api.ServiceDetail up = _service(byStaff: true).copyWith(status: api.ServiceStatus.available);
      expect(serviceFromDetail(up).takenDownByStaff, isFalse, reason: 'a service that is up was not taken down');
    });
  });
}
