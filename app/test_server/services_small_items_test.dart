// The SERVER build's small behaviours on the services pages, on a phone and in a laptop's window, driven against
// stand-ins for the generated client's endpoints (as connected_pages_test.dart is):
//
//   - the edit form WAITS for its service: one of the student's own that is not on the hub (waiting for review) opens
//     with "Loading your service…" and then with its fields filled in, never as "This service was delisted"; a
//     service the server will not show says so only once the server has answered;
//   - a service's page opened before anything has arrived says "Loading this service…", not "This service is not on
//     LCM", until the college's services have answered for the first time;
//   - the Service Hub says so when its services did not load, with "Try again", which asks the server once more;
//   - a bookmark change the server refuses puts the mark back and says why in ONE toast, on a service's page and on
//     the Services tab of Bookmarks (where the "Removed from Bookmarks" toast gives way to it).
// Run with the command in README.md.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/toast.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/businesses/data/serverpod_my_business.dart';
import 'package:lcm/features/businesses/data/serverpod_services.dart';
import 'package:lcm/features/businesses/data/service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/businesses/presentation/service_form_screen.dart';
import 'package:lcm/features/businesses/presentation/services_screen.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart' show useWindow;
import '../test/support/pump_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// Stands where the network would be: the fake endpoints never reach it, and say so if they ever did.
class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

api.Outcome _ok() => api.Outcome(code: api.OutcomeCode.success);

api.Outcome _refused(String reason) => api.Outcome(code: api.OutcomeCode.forbidden, reason: reason);

/// The moment these tests run at. The app's wall clock is frozen here; the server's times are in UTC.
final DateTime _now = DateTime(2026, 12, 15, 12);
final DateTime _utc = DateTime.utc(2026, 12, 15, 12);

/// A laptop's browser window.
const Size _laptop = Size(1280, 800);

/// The student signed in is fakes.dart's (id 12). Service 9 is hers; the others belong to student 31.
api.ServiceCard _card(int id, String name, {int ownerId = 31}) => api.ServiceCard(
      id: id,
      name: name,
      categoryId: 20,
      description: 'What $name does.',
      priceNote: r'$10',
      hours: 'Evenings',
      area: 'Dorm lobby',
      ownerId: ownerId,
      ownerUsername: 'owner_$ownerId',
      ratingCount: 0,
      status: api.ServiceStatus.available,
      createdAt: _utc,
    );

api.ServiceDetail _detail(
  int id,
  String name, {
  int ownerId = 31,
  api.ServiceStatus status = api.ServiceStatus.available,
}) =>
    api.ServiceDetail(
      id: id,
      name: name,
      categoryId: 20,
      description: 'The whole description of $name.',
      priceNote: r'$12 a go',
      hours: 'Sun 2-6 pm',
      area: 'Library steps',
      ownerId: ownerId,
      ownerUsername: 'owner_$ownerId',
      ratingCount: 0,
      status: status,
      isMine: ownerId == 12,
      bookmarked: false,
      createdAt: _utc,
    );

/// Serverpod's Business endpoint: the hub and one service's page, each of which a test can hold back or fail.
class _Business extends api.EndpointBusiness {
  _Business() : super(_NoNetwork());

  List<api.ServiceCard> hub = <api.ServiceCard>[];
  Map<int, api.ServiceDetail> pages = <int, api.ServiceDetail>{};

  /// While set, the hub's answer (a service's page) waits for it.
  Completer<void>? holdHub;
  Completer<void>? holdPages;

  /// True refuses the hub's fetch.
  bool hubDown = false;
  int hubAsked = 0;
  final List<int> pagesAsked = <int>[];

  @override
  Future<api.ServiceSearchResult> searchServices({
    String? query,
    int? categoryId,
    String? cursor,
    required int pageSize,
  }) async {
    if (query == null) hubAsked += 1;
    await holdHub?.future;
    if (hubDown) return api.ServiceSearchResult(outcome: _refused('No.'), items: <api.ServiceCard>[]);
    return api.ServiceSearchResult(outcome: _ok(), items: query == null ? hub : <api.ServiceCard>[]);
  }

  @override
  Future<api.ServiceResult> getService(int serviceId) async {
    pagesAsked.add(serviceId);
    await holdPages?.future;
    final api.ServiceDetail? page = pages[serviceId];
    return page == null
        ? api.ServiceResult(outcome: _refused('No such service.'))
        : api.ServiceResult(outcome: _ok(), service: page);
  }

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
  Future<api.MyBusinessHistoryResult> getMyBusinessHistory({int? serviceId}) async =>
      api.MyBusinessHistoryResult(outcome: _ok());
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

/// Serverpod's Bookmarks endpoint: the ids, the bookmarked services, and every change, refused when a test says so.
class _Bookmarks extends api.EndpointBookmarks {
  _Bookmarks() : super(_NoNetwork());

  List<int> serviceIds = <int>[];
  List<api.BookmarkEntry> services = <api.BookmarkEntry>[];
  final List<String> asked = <String>[];

  /// Set to refuse every change with this sentence.
  String? refusal;

  @override
  Future<api.BookmarkIdsResult> getMyBookmarkIds() async =>
      api.BookmarkIdsResult(outcome: _ok(), listingIds: <int>[], serviceIds: serviceIds);

  @override
  Future<api.ActionResult> setBookmark(api.BookmarkTargetKind kind, int targetId, bool on) async {
    asked.add('set ${kind.name} $targetId $on');
    final String? no = refusal;
    return api.ActionResult(outcome: no == null ? _ok() : _refused(no));
  }

  @override
  Future<api.MyBookmarksResult> listMyBookmarks(
    api.BookmarkTargetKind kind, {
    String? cursor,
    required int pageSize,
  }) async =>
      api.MyBookmarksResult(
        outcome: _ok(),
        items: kind == api.BookmarkTargetKind.service ? services : <api.BookmarkEntry>[],
      );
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

List<Override> _fakes({required _Business business, _Bookmarks? bookmarks}) => <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(FakeListings()),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
      servicesApiProvider.overrideWithValue(ServerpodServicesApi(business, _Categories())),
      myBusinessApiProvider.overrideWithValue(ServerpodMyBusinessApi(business)),
      bookmarksApiProvider.overrideWithValue(ServerpodBookmarksApi(bookmarks ?? _Bookmarks())),
      serviceRatingsApiProvider.overrideWithValue(_NoRatings()),
      lookingForApiProvider.overrideWithValue(NoLookingFor()),
      // Account asks what dashboards this person may open: a plain student, so none.
      adminApiProvider.overrideWithValue(
        DemoAdminApi.as(const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'), clock: () => _now),
      ),
    ];

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Opens the page at [address] over the app, the way a tap would.
Future<void> _open(WidgetTester tester, String address) async {
  unawaited(containerOf(tester).read(appRouterProvider).push(address));
  await tester.pumpAndSettle();
}

/// Lets a toast's time run out, so no timer is left when the test ends.
Future<void> _toastGone(WidgetTester tester) async {
  await tester.pump(toastMinimum);
  await tester.pumpAndSettle();
}

/// Starts the app signed in, on a phone or (with [laptop]) in a laptop's window.
Future<void> _start(
  WidgetTester tester, {
  required bool laptop,
  required _Business business,
  _Bookmarks? bookmarks,
}) async {
  await pumpApp(tester, now: _now, overrides: _fakes(business: business, bookmarks: bookmarks));
  if (laptop) await useWindow(tester, _laptop);
}

/// Runs [body] as a phone test and as a laptop-window test.
void _onBoth(String description, Future<void> Function(WidgetTester tester, bool laptop) body) {
  for (final bool laptop in <bool>[false, true]) {
    testWidgets(
      '${laptop ? 'laptop' : 'phone'}: $description',
      (WidgetTester tester) => body(tester, laptop),
      variant: TargetPlatformVariant.only(laptop ? TargetPlatform.macOS : TargetPlatform.iOS),
    );
  }
}

void main() {
  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  group('the edit form waits for its service', () {
    _onBoth('her own service that is waiting for review opens with "Loading" and then with its fields filled in',
        (WidgetTester tester, bool laptop) async {
      // Waiting for review: it is not on the hub, so the app does not hold it until its own page is fetched.
      final _Business business = _Business()
        ..pages = <int, api.ServiceDetail>{
          9: _detail(9, 'Quick Trim', ownerId: 12, status: api.ServiceStatus.pending_review),
        }
        ..holdPages = Completer<void>();
      await _start(tester, laptop: laptop, business: business);
      await _open(tester, RoutePaths.editService('9'));
      // Asked for, and not here yet: the page says it is loading. It does not say the service was delisted.
      expect(business.pagesAsked, contains(9));
      expect(find.byType(ServiceFormScreen), findsOneWidget);
      expect(_keyed('service-loading'), findsOneWidget);
      expect(find.text('Loading your service…'), findsOneWidget);
      expect(_keyed('service-not-yours'), findsNothing);
      expect(_keyed('service-name'), findsNothing);
      expect(titlePill('Edit service'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // It arrives: the form, filled in with the service's own words.
      business.holdPages!.complete();
      await tester.pumpAndSettle();
      expect(_keyed('service-loading'), findsNothing);
      expect(_keyed('service-not-yours'), findsNothing);
      expect(titlePill('Edit service'), findsOneWidget);
      for (final (String key, String words) in <(String, String)>[
        ('service-name', 'Quick Trim'),
        ('service-description', 'The whole description of Quick Trim.'),
        ('service-price', r'$12 a go'),
        ('service-hours', 'Sun 2-6 pm'),
        ('service-area', 'Library steps'),
      ]) {
        expect(find.descendant(of: _keyed(key), matching: find.text(words)), findsOneWidget, reason: key);
      }
      // A service waiting for review is saved, not sent again.
      expect(find.text('Save changes'), findsOneWidget);
      if (laptop) {
        // The laptop's form: the preview beside the fields shows the same service.
        expect(find.descendant(of: _keyed('service-preview'), matching: find.text('Quick Trim')), findsOneWidget);
        expect(tester.widget(_keyed('service-submit')), isA<DeskButton>());
      }
      expect(tester.takeException(), isNull);
    });

    _onBoth('a service the server will not show her says so, once the server has answered',
        (WidgetTester tester, bool laptop) async {
      final _Business business = _Business()..holdPages = Completer<void>();
      await _start(tester, laptop: laptop, business: business);
      await _open(tester, RoutePaths.editService('77'));
      expect(_keyed('service-loading'), findsOneWidget);
      expect(_keyed('service-not-yours'), findsNothing);
      business.holdPages!.complete();
      await tester.pumpAndSettle();
      expect(_keyed('service-loading'), findsNothing);
      expect(_keyed('service-not-yours'), findsOneWidget);
      expect(find.text('This service was unlisted'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    _onBoth('another student\'s service says it is not hers to edit', (WidgetTester tester, bool laptop) async {
      final _Business business = _Business()..pages = <int, api.ServiceDetail>{5: _detail(5, 'Fade Street')};
      await _start(tester, laptop: laptop, business: business);
      await _open(tester, RoutePaths.editService('5'));
      expect(_keyed('service-loading'), findsNothing);
      expect(find.text('Not your service'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('a service\'s page opened before anything has arrived', () {
    _onBoth('says it is loading, then shows the service', (WidgetTester tester, bool laptop) async {
      tester.platformDispatcher.defaultRouteNameTestValue = RoutePaths.service('7');
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      final _Business business = _Business()
        ..pages = <int, api.ServiceDetail>{7: _detail(7, 'Calc Help')}
        ..holdHub = Completer<void>()
        ..holdPages = Completer<void>();
      await _start(tester, laptop: laptop, business: business);
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(serverSessionProvider).step, SignInStep.ready);
      // Neither the college's services nor this one's page has answered: "loading", not "not on LCM".
      expect(_keyed('flyer-loading'), findsOneWidget);
      expect(find.text('Loading this service…'), findsOneWidget);
      expect(_keyed('flyer-gone'), findsNothing);
      expect(tester.takeException(), isNull);
      // Its page arrives.
      business.holdPages!.complete();
      await tester.pumpAndSettle();
      expect(_keyed('flyer-loading'), findsNothing);
      expect(_keyed('flyer-gone'), findsNothing);
      expect(find.text('Calc Help'), findsWidgets);
      // The flyer is placed afresh, in the middle of its room: it does not hang from where the small paper's top was.
      final double windowHeight = tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(tester.getRect(_keyed('flyer-paper')).top, lessThan(windowHeight * 0.4));
      // In a laptop's window it is the two pieces of paper; on a phone the one.
      expect(_keyed('flyer-side'), laptop ? findsOneWidget : findsNothing);
      business.holdHub!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    _onBoth('says a service is not on LCM only once the college\'s services have answered',
        (WidgetTester tester, bool laptop) async {
      tester.platformDispatcher.defaultRouteNameTestValue = RoutePaths.service('404');
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      final _Business business = _Business()..holdHub = Completer<void>();
      await _start(tester, laptop: laptop, business: business);
      await tester.pumpAndSettle();
      expect(_keyed('flyer-loading'), findsOneWidget);
      expect(_keyed('flyer-gone'), findsNothing);
      business.holdHub!.complete();
      await tester.pumpAndSettle();
      expect(_keyed('flyer-loading'), findsNothing);
      expect(_keyed('flyer-gone'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the Service Hub when its services did not load', () {
    _onBoth('says so, and Try again asks the server once more', (WidgetTester tester, bool laptop) async {
      final _Business business = _Business()..hubDown = true;
      await _start(tester, laptop: laptop, business: business);
      await tester.tap(tab('Services'));
      await tester.pumpAndSettle();
      expect(find.byType(ServicesScreen), findsOneWidget);
      expect(_keyed('services-not-loaded'), findsOneWidget);
      expect(find.text(ServicesNotLoadedNote.title), findsOneWidget);
      expect(find.text('LCM did not answer. Try again in a moment.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // The server is back: Try again fetches the hub, the note goes and the services are pinned up.
      business
        ..hubDown = false
        ..hub = <api.ServiceCard>[_card(5, 'Fade Street')];
      final int asked = business.hubAsked;
      await tester.tap(_keyed('services-retry'));
      await tester.pumpAndSettle();
      expect(business.hubAsked, asked + 1);
      expect(_keyed('services-not-loaded'), findsNothing);
      expect(_keyed('business-5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    _onBoth('keeps what it already holds pinned up under the note', (WidgetTester tester, bool laptop) async {
      final _Business business = _Business()..hub = <api.ServiceCard>[_card(5, 'Fade Street')];
      await _start(tester, laptop: laptop, business: business);
      await tester.tap(tab('Services'));
      await tester.pumpAndSettle();
      expect(_keyed('services-not-loaded'), findsNothing);
      expect(_keyed('business-5'), findsOneWidget);
      // The next fetch does not get through.
      business.hubDown = true;
      await containerOf(tester).read(serverServicesProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(_keyed('services-not-loaded'), findsOneWidget);
      expect(_keyed('business-5'), findsOneWidget);
      expect(
        tester.getRect(_keyed('services-not-loaded')).bottom,
        lessThanOrEqualTo(tester.getRect(_keyed('corkboard')).top),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('a bookmark change the server refuses', () {
    const String no = 'Bookmarks are closed for now.';

    _onBoth('on a service\'s page: the mark goes back and one toast says why', (
      WidgetTester tester,
      bool laptop,
    ) async {
      final _Business business = _Business()
        ..hub = <api.ServiceCard>[_card(5, 'Fade Street')]
        ..pages = <int, api.ServiceDetail>{5: _detail(5, 'Fade Street')};
      final _Bookmarks bookmarks = _Bookmarks()..refusal = no;
      await _start(tester, laptop: laptop, business: business, bookmarks: bookmarks);
      // Over the hub, which listens for the same refusal: still one toast, the page in front's.
      await tester.tap(tab('Services'));
      await tester.pumpAndSettle();
      await _open(tester, RoutePaths.service('5'));
      await tester.tap(_keyed('flyer-bookmark'));
      await tester.pumpAndSettle();
      expect(bookmarks.asked, <String>['set service 5 true']);
      expect(containerOf(tester).read(bookmarkedBusinessIdsProvider), isNot(contains('5')));
      expect(find.text(no), findsOneWidget);
      expect(_keyed('toast'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _toastGone(tester);
    });

    _onBoth('on the Services tab of Bookmarks: the poster comes back, and the one toast is the refusal', (
      WidgetTester tester,
      bool laptop,
    ) async {
      final _Bookmarks bookmarks = _Bookmarks()
        ..serviceIds = <int>[5]
        ..services = <api.BookmarkEntry>[
          api.BookmarkEntry(
            kind: api.BookmarkTargetKind.service,
            targetId: 5,
            bookmarkedAt: _utc,
            available: true,
            service: _card(5, 'Fade Street'),
          ),
        ]
        ..refusal = no;
      await _start(tester, laptop: laptop, business: _Business(), bookmarks: bookmarks);
      await tester.tap(tab('Bookmarks'));
      await tester.pumpAndSettle();
      await tester.tap(_keyed('bookmarks-tab-services'));
      await tester.pumpAndSettle();
      expect(_keyed('bookmarked-service-5'), findsOneWidget);
      await tester.tap(_keyed('bookmarked-service-disc-5'));
      await tester.pumpAndSettle();
      expect(bookmarks.asked, <String>['set service 5 false']);
      // Back on the page; "Removed from Bookmarks" (with its Undo) has given way to the sentence that says why.
      expect(_keyed('bookmarked-service-5'), findsOneWidget);
      expect(find.text(no), findsOneWidget);
      expect(find.text('Removed from Bookmarks'), findsNothing);
      expect(_keyed('toast'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _toastGone(tester);
    });

    test('the sentence a refusal is said with is the server\'s own reason', () {
      expect(bookmarkTroubleWords(const NotAllowed(no), on: true), no);
    });
  });
}
