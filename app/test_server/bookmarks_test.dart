// The SERVER build's bookmarks, against a stand-in for the generated client's Bookmarks endpoint: the listings' ids
// (SavedListingIds) and the Items tab (savedListingsProvider), the services' ids (BookmarkedBusinessIds), the Services
// tab (bookmarkedBusinessesProvider) and the hub's Bookmarked filter. A tap shows at once and goes back with a message
// when the server refuses it or cannot be reached; a taken-down bookmark inside its keep window shows as no longer
// available; no made-up "someone bookmarked your post" notice is raised (the server raises its own).
// Run with the command in README.md.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override, ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_service_bookmarks.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/businesses/data/serverpod_my_business.dart';
import 'package:lcm/features/businesses/data/serverpod_services.dart';
import 'package:lcm/features/listings/data/bookmarked_listings.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/data/server_saved_listings.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/test_prefs.dart';
import 'fakes.dart';

/// Stands where the network would be: the fake endpoints never reach it, and say so if they ever did.
class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

api.Outcome _ok() => api.Outcome(code: api.OutcomeCode.success);

/// Serverpod's Bookmarks endpoint, answering what a test tells it to and noting what it was asked.
class _FakeBookmarks extends api.EndpointBookmarks {
  _FakeBookmarks() : super(_NoNetwork());

  List<int> listingIds = <int>[];
  List<int> serviceIds = <int>[];
  final List<String> asked = <String>[];

  /// What setBookmark answers. Left alone, every change goes through.
  FutureOr<api.ActionResult> Function(api.BookmarkTargetKind kind, int id, bool on) onSet =
      (api.BookmarkTargetKind _, int _, bool _) => api.ActionResult(outcome: _ok());

  /// The pages of listMyBookmarks, by kind: page n answers with pages[n] and points at page n + 1 if there is one.
  Map<api.BookmarkTargetKind, List<List<api.BookmarkEntry>>> pages =
      <api.BookmarkTargetKind, List<List<api.BookmarkEntry>>>{};

  @override
  Future<api.BookmarkIdsResult> getMyBookmarkIds() async {
    asked.add('ids');
    return api.BookmarkIdsResult(outcome: _ok(), listingIds: listingIds, serviceIds: serviceIds);
  }

  @override
  Future<api.ActionResult> setBookmark(api.BookmarkTargetKind kind, int targetId, bool on) async {
    asked.add('set ${kind.name} $targetId $on');
    return onSet(kind, targetId, on);
  }

  @override
  Future<api.MyBookmarksResult> listMyBookmarks(
    api.BookmarkTargetKind kind, {
    String? cursor,
    required int pageSize,
  }) async {
    asked.add('list ${kind.name} ${cursor ?? '-'} $pageSize');
    final List<List<api.BookmarkEntry>> all = pages[kind] ?? <List<api.BookmarkEntry>>[];
    final int at = cursor == null ? 0 : int.parse(cursor);
    return api.MyBookmarksResult(
      outcome: _ok(),
      items: at < all.length ? all[at] : <api.BookmarkEntry>[],
      nextCursor: at + 1 < all.length ? '${at + 1}' : null,
    );
  }
}

/// The Business endpoint, for the hub's browse (empty) and the dashboard (no services).
class _QuietBusiness extends api.EndpointBusiness {
  _QuietBusiness(this.hub) : super(_NoNetwork());

  /// The hub's services.
  final List<api.ServiceCard> hub;

  @override
  Future<api.ServiceSearchResult> searchServices({
    String? query,
    int? categoryId,
    String? cursor,
    required int pageSize,
  }) async =>
      api.ServiceSearchResult(outcome: _ok(), items: hub);

  @override
  Future<api.MyBusinessResult> getMyBusiness() async => api.MyBusinessResult(
        outcome: _ok(),
        business: api.MyBusiness(
          services: <api.MyServiceRow>[],
          inbox: <api.MyServiceChat>[],
          events: <api.MyServiceEvent>[],
          ratingCount: 0,
          unlistedDays: 30,
        ),
      );

  @override
  Future<api.ServiceResult> getService(int serviceId) async =>
      api.ServiceResult(outcome: api.Outcome(code: api.OutcomeCode.forbidden, reason: 'No such service.'));
}

class _QuietCategories extends api.EndpointListings {
  _QuietCategories() : super(_NoNetwork());

  @override
  Future<api.CategoriesResult> listCategories() async => api.CategoriesResult(
        outcome: _ok(),
        categories: <api.CategoryView>[
          api.CategoryView(id: 20, kind: api.CategoryKind.service, slug: 'barber-grooming', name: 'Barber & grooming',
              sortOrder: 1208, freeOnly: false),
        ],
      );
}

/// A messages store that starts empty and never asks the server.
class _NoChats extends MessagesStore {
  @override
  List<Conversation> build() => const <Conversation>[];
}

final DateTime _utc = DateTime.utc(2026, 12, 15, 12);

/// The student signed in: id 12, of [collegeId]. A made-up name.
const Account _me = Account(
  id: '12',
  username: 'student_a',
  tenantId: collegeId,
  email: 'student.a@example.test',
  major: '',
);

api.ListingCard _listingCard(int id, String title, {api.ListingStatus status = api.ListingStatus.available}) =>
    api.ListingCard(
      id: id,
      title: title,
      categorySlug: 'other',
      condition: api.ListingCondition.good,
      saleFormat: api.SaleFormat.fixed,
      status: status,
      priceCents: 1500,
      sellerId: 31,
      createdAt: _utc,
    );

api.ServiceCard _serviceCard(int id, String name, {api.ServiceStatus status = api.ServiceStatus.available}) =>
    api.ServiceCard(
      id: id,
      name: name,
      categoryId: 20,
      description: 'What $name does.',
      ownerId: 31,
      ownerUsername: 'owner_31',
      ratingCount: 0,
      status: status,
      createdAt: _utc,
    );

api.BookmarkEntry _entry(
  api.BookmarkTargetKind kind,
  int id, {
  api.ListingCard? listing,
  api.ServiceCard? service,
  bool available = true,
  DateTime? deleteAfter,
}) =>
    api.BookmarkEntry(
      kind: kind,
      targetId: id,
      bookmarkedAt: _utc,
      available: available,
      deleteAfter: deleteAfter,
      listing: listing,
      service: service,
    );

Future<ProviderContainer> _container(
  _FakeBookmarks bookmarks, {
  FakeListings? listings,
  List<api.ServiceCard> hub = const <api.ServiceCard>[],
}) async {
  final _QuietBusiness business = _QuietBusiness(hub);
  final ProviderContainer c = ProviderContainer(
    overrides: <Override>[
      wallClockProvider.overrideWithValue(() => _utc.toLocal()),
      demoClockProvider.overrideWithValue(() => _utc.toLocal()),
      currentAccountProvider.overrideWithValue(_me),
      browsingCollegeNameProvider.overrideWithValue(null),
      // The listings read the list of majors, which goes by who is signed in: here nobody has said.
      signInGatewayProvider.overrideWithValue(FakeGateway()),
      sharedPreferencesProvider.overrideWithValue(await emptyTestPrefs()),
      bookmarksApiProvider.overrideWithValue(ServerpodBookmarksApi(bookmarks)),
      listingsApiProvider.overrideWithValue(listings ?? FakeListings()),
      servicesApiProvider.overrideWithValue(ServerpodServicesApi(business, _QuietCategories())),
      myBusinessApiProvider.overrideWithValue(ServerpodMyBusinessApi(business)),
      messagesStoreProvider.overrideWith(_NoChats.new),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<void> _settle() async {
  for (int i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<ProviderSubscription<T>> _watch<T>(ProviderContainer c, ProviderListenable<T> provider) async {
  final ProviderSubscription<T> sub = c.listen<T>(provider, (_, _) {});
  await _settle();
  return sub;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue);
  });

  group('listings', () {
    test('the ids come from the server, oldest bookmark first; a tap shows at once and is sent', () async {
      final _FakeBookmarks bookmarks = _FakeBookmarks()
        ..listingIds = <int>[41, 40]
        ..serviceIds = <int>[7];
      final ProviderContainer c = await _container(bookmarks);
      await _watch(c, savedListingIdsProvider);
      expect(c.read(savedListingIdsProvider).toList(), <String>['40', '41']);
      c.read(savedListingIdsProvider.notifier).toggle('42');
      expect(c.read(savedListingIdsProvider), contains('42'), reason: 'at once, before the server answers');
      c.read(savedListingIdsProvider.notifier).toggle('40');
      expect(c.read(savedListingIdsProvider), isNot(contains('40')));
      await _settle();
      expect(bookmarks.asked, containsAll(<String>['set listing 42 true', 'set listing 40 false']));
      expect(c.read(savedListingIdsProvider).toList(), <String>['41', '42']);
      expect(c.read(savedListingTroubleProvider), isNull);
      // The server tells the seller; the practice copy's made-up notice is not raised.
      expect(c.read(notificationsStoreProvider), isEmpty);
    });

    test('refused: the mark goes back, with the server\'s sentence; unreachable: back too, with the plain one',
        () async {
      final _FakeBookmarks bookmarks = _FakeBookmarks()..listingIds = <int>[40];
      final ProviderContainer c = await _container(bookmarks);
      await _watch(c, savedListingIdsProvider);
      bookmarks.onSet = (api.BookmarkTargetKind _, int _, bool _) => api.ActionResult(
            outcome: api.Outcome(code: api.OutcomeCode.forbidden, reason: 'This listing is no longer up.'),
          );
      c.read(savedListingIdsProvider.notifier).toggle('43');
      expect(c.read(savedListingIdsProvider), contains('43'));
      await _settle();
      expect(c.read(savedListingIdsProvider), isNot(contains('43')));
      expect(c.read(savedListingTroubleProvider)!.sentence, 'This listing is no longer up.');

      bookmarks.onSet = (api.BookmarkTargetKind _, int _, bool _) =>
          throw const api.ServerpodClientNetworkException('offline');
      c.read(savedListingIdsProvider.notifier).toggle('40');
      expect(c.read(savedListingIdsProvider), isNot(contains('40')));
      await _settle();
      expect(c.read(savedListingIdsProvider), contains('40'), reason: 'a removal that did not get through is undone');
      final BookmarkTrouble trouble = c.read(savedListingTroubleProvider)!;
      expect(trouble.sentence, startsWith('Bookmark not removed'));
      expect(trouble.count, 2);
    });

    test('only the answer to the newest tap can put a mark back', () async {
      final _FakeBookmarks bookmarks = _FakeBookmarks();
      final Completer<api.ActionResult> slow = Completer<api.ActionResult>();
      final ProviderContainer c = await _container(bookmarks);
      await _watch(c, savedListingIdsProvider);
      bookmarks.onSet =
          (api.BookmarkTargetKind _, int _, bool on) => on ? slow.future : api.ActionResult(outcome: _ok());
      c.read(savedListingIdsProvider.notifier).toggle('44'); // on: slow, and it will fail
      c.read(savedListingIdsProvider.notifier).toggle('44'); // off: goes through
      await _settle();
      slow.complete(api.ActionResult(outcome: api.Outcome(code: api.OutcomeCode.forbidden, reason: 'No.')));
      await _settle();
      expect(c.read(savedListingIdsProvider), isNot(contains('44')));
      expect(c.read(savedListingTroubleProvider), isNull);
    });

    test('a tap before the ids arrive is kept on top of them', () async {
      final _FakeBookmarks bookmarks = _FakeBookmarks()..listingIds = <int>[40];
      final ProviderContainer c = await _container(bookmarks);
      c.listen<Set<String>>(savedListingIdsProvider, (_, _) {});
      c.read(savedListingIdsProvider.notifier).toggle('45');
      await _settle();
      expect(c.read(savedListingIdsProvider).toList(), <String>['40', '45']);
    });

    test('the Items tab: every page of listMyBookmarks; a taken-down one stays, no longer available, with its days',
        () async {
      final DateTime deleteAfter = _utc.add(const Duration(days: 9));
      final _FakeBookmarks bookmarks = _FakeBookmarks()
        ..listingIds = <int>[41, 40]
        ..pages = <api.BookmarkTargetKind, List<List<api.BookmarkEntry>>>{
          api.BookmarkTargetKind.listing: <List<api.BookmarkEntry>>[
            <api.BookmarkEntry>[
              _entry(api.BookmarkTargetKind.listing, 41,
                  listing: _listingCard(41, 'Old chair', status: api.ListingStatus.unbrowsable),
                  available: false, deleteAfter: deleteAfter),
            ],
            <api.BookmarkEntry>[
              _entry(api.BookmarkTargetKind.listing, 40, listing: _listingCard(40, 'Desk lamp')),
            ],
          ],
        };
      final ProviderContainer c = await _container(bookmarks);
      await _watch(c, savedListingsProvider);
      await _settle();
      expect(bookmarks.asked.where((String a) => a.startsWith('list')), <String>[
        'list listing - $bookmarksPageSize',
        'list listing 1 $bookmarksPageSize',
      ]);
      final List<Listing> saved = c.read(savedListingsProvider);
      expect(<String>[for (final Listing l in saved) l.title], <String>['Desk lamp', 'Old chair']);
      final Listing gone = saved.last;
      expect(gone.isAvailable, isFalse);
      expect(gone.daysLeftInBookmarks(_utc.toLocal()), 9);
      // It is held with the listings, so its page opens at once (Home's newest did not have it).
      expect(c.read(listingByIdProvider('41'))?.title, 'Old chair');
      expect(
        <String>[for (final Listing l in c.read(browsableListingsProvider)) l.id],
        isNot(contains('41')),
        reason: 'a taken-down one is never on Home',
      );
      // A removal shows at once.
      c.read(savedListingIdsProvider.notifier).toggle('40');
      expect(<String>[for (final Listing l in c.read(savedListingsProvider)) l.title], <String>['Old chair']);
    });
  });

  group('services', () {
    test('the ids, a tap at once, a refusal put back with a message; no made-up notice', () async {
      final _FakeBookmarks bookmarks = _FakeBookmarks()..serviceIds = <int>[8, 7];
      final ProviderContainer c = await _container(bookmarks);
      await _watch(c, bookmarkedBusinessIdsProvider);
      expect(c.read(bookmarkedBusinessIdsProvider).toList(), <String>['7', '8']);
      c.read(bookmarkedBusinessIdsProvider.notifier).toggle('9');
      expect(c.read(bookmarkedBusinessIdsProvider), contains('9'));
      await _settle();
      expect(bookmarks.asked, contains('set service 9 true'));
      expect(c.read(notificationsStoreProvider), isEmpty);

      bookmarks.onSet = (api.BookmarkTargetKind _, int _, bool _) => api.ActionResult(
            outcome: api.Outcome(code: api.OutcomeCode.forbidden, reason: 'Finish signing up first.'),
          );
      c.read(bookmarkedBusinessIdsProvider.notifier).toggle('7');
      expect(c.read(bookmarkedBusinessIdsProvider), isNot(contains('7')));
      await _settle();
      expect(c.read(bookmarkedBusinessIdsProvider), contains('7'));
      expect(c.read(serviceBookmarkTroubleProvider)!.sentence, 'Finish signing up first.');
    });

    test('the Services tab and the hub\'s Bookmarked filter: an unlisted one stays, covered, for its days', () async {
      final DateTime deleteAfter = _utc.add(const Duration(days: 5));
      final _FakeBookmarks bookmarks = _FakeBookmarks()
        ..serviceIds = <int>[8, 7]
        ..pages = <api.BookmarkTargetKind, List<List<api.BookmarkEntry>>>{
          api.BookmarkTargetKind.service: <List<api.BookmarkEntry>>[
            <api.BookmarkEntry>[
              _entry(api.BookmarkTargetKind.service, 8,
                  service: _serviceCard(8, 'Gone Soon', status: api.ServiceStatus.unlisted),
                  available: false, deleteAfter: deleteAfter),
              _entry(api.BookmarkTargetKind.service, 7, service: _serviceCard(7, 'Fade Street')),
            ],
          ],
        };
      final ProviderContainer c = await _container(bookmarks);
      await _watch(c, bookmarkedBusinessesProvider);
      await _settle();
      final List<Business> tab = c.read(bookmarkedBusinessesProvider);
      expect(<String>[for (final Business b in tab) b.name], <String>['Fade Street', 'Gone Soon']);
      expect(tab.last.status, BusinessStatus.unlisted);
      expect(tab.last.daysLeftInBookmarks(_utc.toLocal()), 5);
      expect(tab.first.category.label, 'Barber & grooming');
      // Held with the other services, so a bookmark's page opens at once; never on the hub.
      expect(c.read(serverServicesProvider).records.keys, containsAll(<String>['7', '8']));
      expect(c.read(browsableBusinessesProvider), isEmpty);
      // A removal shows at once.
      c.read(bookmarkedBusinessIdsProvider.notifier).toggle('8');
      expect(<String>[for (final Business b in c.read(bookmarkedBusinessesProvider)) b.name], <String>['Fade Street']);
      expect(c.exists(serviceStoreProvider), isFalse, reason: 'the practice copy\'s store is never built');
    });

    test('the hub\'s Bookmarked chip shows the hub\'s services the student bookmarked', () async {
      final _FakeBookmarks bookmarks = _FakeBookmarks()..serviceIds = <int>[7];
      final ProviderContainer c = await _container(
        bookmarks,
        hub: <api.ServiceCard>[_serviceCard(6, 'Quick Trim'), _serviceCard(7, 'Fade Street')],
      );
      await _watch(c, boardBusinessesProvider);
      expect(<String>[for (final Business b in c.read(boardBusinessesProvider)) b.id], <String>['6', '7']);
      c.read(bookmarkedOnlyProvider.notifier).set(bookmarkedOnly: true);
      await _settle();
      expect(<String>[for (final Business b in c.read(boardBusinessesProvider)) b.id], <String>['7']);
    });
  });
}
