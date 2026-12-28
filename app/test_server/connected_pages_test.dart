// The SERVER build's pages for services and bookmarks, opened (2026-12-15), driven end to end against stand-ins for
// the generated client's Business, Listings and Bookmarks endpoints: the Service Hub drawn from the server, a pasted
// service address opening after sign-in, the service form and the business dashboard, the Bookmarks tab with a
// listing and a service (one no longer available), a listing's bookmark sent to the server and put back with a
// toast when refused, Home's search finding services, Account's My services; and the Bounty Board open (its own pages
// are tested in bounty_pages_test.dart).
// Run with the command in README.md.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/toast.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/bounties/presentation/post_bounty_screen.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/businesses/data/serverpod_my_business.dart';
import 'package:lcm/features/businesses/data/serverpod_services.dart';
import 'package:lcm/features/businesses/data/service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/businesses/presentation/business_dashboard_cards.dart' show BizSection;
import 'package:lcm/features/businesses/presentation/business_dashboard_screen.dart';
import 'package:lcm/features/businesses/presentation/service_form_screen.dart';
import 'package:lcm/features/businesses/presentation/services_screen.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/data/server_saved_listings.dart';
import 'package:lcm/features/listings/data/server_search.dart';
import 'package:lcm/features/listings/presentation/save_disc.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart'
    show goBiz, laptopWindow, openBizSection, testOnDesktop, useWindow;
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

/// When the server deletes a bookmarked thing that was taken down: inside its keep window, two weeks on.
final DateTime _deleteAfter = DateTime.utc(2026, 12, 29, 12);

/// The student signed in is fakes.dart's (id 12). Services of id 9 are hers; the others belong to student 31.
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

api.ServiceDetail _detail(int id, String name, {int ownerId = 31}) => api.ServiceDetail(
      id: id,
      name: name,
      categoryId: 20,
      description: 'The whole description of $name.',
      hours: 'Sun 2-6 pm',
      area: 'Library steps',
      ownerId: ownerId,
      ownerUsername: 'owner_$ownerId',
      ratingCount: 0,
      status: api.ServiceStatus.available,
      isMine: ownerId == 12,
      bookmarked: false,
      createdAt: _utc,
    );

api.MyServiceRow _row(int id, String name) => api.MyServiceRow(
      id: id,
      name: name,
      categoryId: 20,
      categoryName: 'Barber & grooming',
      status: api.ServiceStatus.available,
      createdAt: _utc,
      priceNote: r'$10',
      hours: 'Evenings',
      area: 'Dorm lobby',
      viewsTotal: 0,
      views14: 0,
      bookmarksTotal: 0,
      bookmarks14: 0,
      chatsTotal: 0,
      chats14: 0,
      awaitingReply: 0,
      days: <api.MyServiceDay>[],
    );

/// Serverpod's Business endpoint: the hub, search, one service's page, and the student's own business.
class _Business extends api.EndpointBusiness {
  _Business() : super(_NoNetwork());

  List<api.ServiceCard> hub = <api.ServiceCard>[];

  /// What a search with words finds, by the words as the server is asked them.
  Map<String, List<api.ServiceCard>> found = <String, List<api.ServiceCard>>{};
  Map<int, api.ServiceDetail> pages = <int, api.ServiceDetail>{};
  List<api.MyServiceRow> mine = <api.MyServiceRow>[];
  final List<String> asked = <String>[];

  @override
  Future<api.ServiceSearchResult> searchServices({
    String? query,
    int? categoryId,
    String? cursor,
    required int pageSize,
  }) async {
    asked.add('search ${query ?? '-'}');
    return api.ServiceSearchResult(
      outcome: _ok(),
      items: query == null ? hub : (found[query] ?? <api.ServiceCard>[]),
    );
  }

  @override
  Future<api.ServiceResult> getService(int serviceId) async {
    asked.add('get $serviceId');
    final api.ServiceDetail? page = pages[serviceId];
    return page == null
        ? api.ServiceResult(outcome: _refused('No such service.'))
        : api.ServiceResult(outcome: _ok(), service: page);
  }

  @override
  Future<api.MyBusinessResult> getMyBusiness() async {
    asked.add('mine');
    return api.MyBusinessResult(
      outcome: _ok(),
      business: api.MyBusiness(
        services: mine,
        inbox: <api.MyServiceChat>[],
        events: <api.MyServiceEvent>[],
        ratingCount: 0,
        unlistedDays: 30,
      ),
    );
  }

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
          api.CategoryView(id: 20, kind: api.CategoryKind.service, slug: 'barber-grooming', name: 'Barber & grooming',
              sortOrder: 1208, freeOnly: false),
        ],
      );
}

/// Serverpod's Bookmarks endpoint: the ids, one page of each kind, and every change, refused when a test says so.
class _Bookmarks extends api.EndpointBookmarks {
  _Bookmarks() : super(_NoNetwork());

  List<int> listingIds = <int>[];
  List<int> serviceIds = <int>[];
  List<api.BookmarkEntry> listings = <api.BookmarkEntry>[];
  List<api.BookmarkEntry> services = <api.BookmarkEntry>[];
  final List<String> asked = <String>[];

  /// Set to refuse every change with this sentence.
  String? refusal;

  @override
  Future<api.BookmarkIdsResult> getMyBookmarkIds() async =>
      api.BookmarkIdsResult(outcome: _ok(), listingIds: listingIds, serviceIds: serviceIds);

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
        items: kind == api.BookmarkTargetKind.listing ? listings : services,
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

List<Override> _fakes({
  required _Business business,
  required _Bookmarks bookmarks,
  FakeListings? listings,
}) =>
    <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(listings ?? FakeListings()),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
      servicesApiProvider.overrideWithValue(ServerpodServicesApi(business, _Categories())),
      myBusinessApiProvider.overrideWithValue(ServerpodMyBusinessApi(business)),
      bookmarksApiProvider.overrideWithValue(ServerpodBookmarksApi(bookmarks)),
      serviceRatingsApiProvider.overrideWithValue(_NoRatings()),
      lookingForApiProvider.overrideWithValue(NoLookingFor()),
      // Account asks what dashboards this person may open: a plain student, so none.
      adminApiProvider.overrideWithValue(
        DemoAdminApi.as(const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'), clock: () => _now),
      ),
    ];

/// The address the app is on.
String _at(WidgetTester tester) =>
    containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.toString();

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

/// A listing's bookmark disc, wherever it is drawn.
Finder _disc(String listingId) =>
    find.byWidgetPredicate((Widget w) => w is SaveDisc && w.listingId == listingId);

/// One bookmark the server lists.
api.BookmarkEntry _entry({api.ListingCard? listing, api.ServiceCard? service, bool available = true}) =>
    api.BookmarkEntry(
      kind: listing != null ? api.BookmarkTargetKind.listing : api.BookmarkTargetKind.service,
      targetId: listing?.id ?? service!.id,
      bookmarkedAt: _utc,
      available: available,
      deleteAfter: available ? null : _deleteAfter,
      listing: listing,
      service: service,
    );

api.ListingCard _listingCard(int id, String title) => api.ListingCard(
      id: id,
      title: title,
      categorySlug: 'other',
      condition: api.ListingCondition.good,
      saleFormat: api.SaleFormat.fixed,
      status: api.ListingStatus.available,
      priceCents: 1500,
      sellerId: 31,
      createdAt: _utc,
    );

void main() {
  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  testOnPhone('the Services tab is the Service Hub, drawn from the server; the practice services are never read',
      (WidgetTester tester) async {
    final _Business business = _Business()..hub = <api.ServiceCard>[_card(5, 'Fade Street'), _card(6, 'Calc Help')];
    await pumpApp(tester, now: _now, overrides: _fakes(business: business, bookmarks: _Bookmarks()));
    await tester.tap(tab('Services'));
    await tester.pumpAndSettle();

    expect(find.byType(ServicesScreen), findsOneWidget);
    expect(find.byKey(const Key('services-not-connected')), findsNothing);
    expect(find.byKey(const Key('business-5')), findsOneWidget);
    expect(find.byKey(const Key('business-6')), findsOneWidget);
    expect(find.text('Fade Street'), findsWidgets);
    expect(business.asked, contains('search -'), reason: 'the hub is the server\'s browse');
    final ProviderContainer c = containerOf(tester);
    expect(c.exists(serviceStoreProvider), isFalse, reason: 'the practice services were read');
  });

  testOnPhone('a pasted service address opens that service\'s page once the student is signed in',
      (WidgetTester tester) async {
    tester.platformDispatcher.defaultRouteNameTestValue = RoutePaths.service('7');
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final _Business business = _Business()..pages = <int, api.ServiceDetail>{7: _detail(7, 'Calc Help')};
    await pumpApp(tester, now: _now, overrides: _fakes(business: business, bookmarks: _Bookmarks()));
    await tester.pumpAndSettle();

    expect(containerOf(tester).read(serverSessionProvider).step, SignInStep.ready);
    expect(_at(tester), RoutePaths.service('7'));
    expect(find.byKey(const Key('flyer-name')), findsOneWidget);
    expect(find.text('Calc Help'), findsWidgets);
    expect(find.text('The whole description of Calc Help.'), findsOneWidget);
    expect(business.asked, contains('get 7'), reason: 'opening the page asks the server for it');
  });

  testOnPhone('the service form opens empty at /service/new and filled in at /service/<id>/edit',
      (WidgetTester tester) async {
    // Her service is Available, so the hub lists it too, as the server's does: that is how the app holds it when the
    // form opens. (One of hers NOT on the hub, waiting for review say, is not held when Account lists it, and its form
    // says it was delisted: ServerServices hears the dashboard's answer only when it changes. Reported 2026-12-15.)
    final _Business business = _Business()
      ..hub = <api.ServiceCard>[_card(9, 'Quick Trim', ownerId: 12)]
      ..mine = <api.MyServiceRow>[_row(9, 'Quick Trim')]
      ..pages = <int, api.ServiceDetail>{9: _detail(9, 'Quick Trim', ownerId: 12)};
    await pumpApp(tester, now: _now, overrides: _fakes(business: business, bookmarks: _Bookmarks()));

    await _open(tester, RoutePaths.newService);
    expect(find.byType(ServiceFormScreen), findsOneWidget);
    expect(find.text('New service'), findsWidgets);
    await tester.tap(find.byKey(const Key('service-cancel')));
    await tester.pumpAndSettle();

    // Account lists her own service (the dashboard's answer, then its whole page); its edit opens the form filled in.
    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    // The practice build's switch between the two demo students is not here (features/account, demo_person_switch.dart).
    expect(find.byKey(const Key('account-demo-switch'), skipOffstage: false), findsNothing);
    expect(find.textContaining('Demo', skipOffstage: false), findsNothing);
    expect(find.byKey(const Key('account-service-9'), skipOffstage: false), findsOneWidget);
    await _open(tester, RoutePaths.editService('9'));
    expect(find.byType(ServiceFormScreen), findsOneWidget);
    expect(find.byKey(const Key('service-not-yours')), findsNothing);
    expect(find.text('Edit service'), findsWidgets);
    expect(
      find.descendant(of: find.byKey(const Key('service-name')), matching: find.text('Quick Trim')),
      findsOneWidget,
    );
  });

  testOnPhone('an owner\'s /business opens the business dashboard, and Account shows My services with the way in',
      (WidgetTester tester) async {
    final _Business business = _Business()
      ..mine = <api.MyServiceRow>[_row(9, 'Quick Trim')]
      ..pages = <int, api.ServiceDetail>{9: _detail(9, 'Quick Trim', ownerId: 12)};
    await pumpApp(tester, now: _now, overrides: _fakes(business: business, bookmarks: _Bookmarks()));

    await tester.tap(find.byKey(const Key('shell-account')));
    await tester.pumpAndSettle();
    expect(titlePill('Account'), findsOneWidget);
    expect(find.byKey(const Key('account-services'), skipOffstage: false), findsOneWidget);
    expect(find.byKey(const Key('account-service-9'), skipOffstage: false), findsOneWidget);
    expect(find.byKey(const Key('account-business-dashboard'), skipOffstage: false), findsOneWidget);
    expect(find.byKey(const Key('account-business-owner'), skipOffstage: false), findsOneWidget);

    containerOf(tester).read(appRouterProvider).go(RoutePaths.business);
    await tester.pumpAndSettle();
    expect(_at(tester), RoutePaths.business);
    expect(find.byType(BusinessDashboardScreen), findsOneWidget);
    expect(business.asked, contains('mine'));
  });

  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
        'M5: the business dashboard says LCM staff took a service down; one she unlisted reads as before, '
        '${laptop ? 'in a laptop window' : 'on the phone'}', (WidgetTester tester) async {
      api.MyServiceRow off(int id, String name, {bool? byStaff}) => _row(id, name).copyWith(
            status: api.ServiceStatus.unlisted,
            unlistedAt: _utc.subtract(const Duration(days: 2)),
            deleteAfter: _deleteAfter,
            takenDownByStaff: byStaff,
          );
      final _Business business = _Business()
        ..mine = <api.MyServiceRow>[off(9, 'Quick Trim', byStaff: true), off(10, 'Tie Knots')];
      await pumpApp(tester, now: _now, overrides: _fakes(business: business, bookmarks: _Bookmarks()));
      if (laptop) await useWindow(tester, laptopWindow);
      await _open(tester, RoutePaths.business);
      laptop ? await goBiz(tester, BizSection.services) : await openBizSection(tester, BizSection.services);
      String words(int id) =>
          tester.widget<Text>(find.byKey(Key('biz-service-means-$id'), skipOffstage: false)).data!;
      expect(words(9), startsWith('LCM staff took this service down. Students who bookmarked it can open it for '));
      expect(words(10), startsWith('Unlisted since 13 Dec 2026. Students who bookmarked it can open it for '));
      expect(tester.takeException(), isNull);
    });
  }

  testOnPhone('the Bookmarks tab lists a bookmarked listing and a bookmarked service, the gone ones marked so',
      (WidgetTester tester) async {
    final _Bookmarks bookmarks = _Bookmarks()
      ..listingIds = <int>[40, 41]
      ..serviceIds = <int>[5, 8]
      ..listings = <api.BookmarkEntry>[
        _entry(listing: _listingCard(40, 'Desk lamp')),
        _entry(listing: _listingCard(41, 'Old kettle'), available: false),
      ]
      ..services = <api.BookmarkEntry>[
        _entry(service: _card(5, 'Fade Street')),
        _entry(service: _card(8, 'Gone Tutoring'), available: false),
      ];
    await pumpApp(tester, now: _now, overrides: _fakes(business: _Business(), bookmarks: bookmarks));
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('bookmarks-not-connected')), findsNothing);
    expect(find.byKey(const Key('saved-summary')), findsOneWidget);
    expect(find.text('Desk lamp'), findsWidgets);
    expect(find.text('Old kettle'), findsWidgets);
    expect(
      find.descendant(
        of: find.byWidgetPredicate((Widget w) => w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('card-') &&
            (w.key! as ValueKey<String>).value.endsWith('-41')),
        matching: find.byKey(const Key('unavailable-veil')),
      ),
      findsOneWidget,
      reason: 'the taken-down listing shows as no longer available',
    );

    await tester.tap(find.byKey(const Key('bookmarks-tab-services')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bookmarked-service-5')), findsOneWidget);
    expect(find.byKey(const Key('bookmarked-service-8')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('bookmarked-service-8')),
        matching: find.byKey(const Key('service-unavailable-veil')),
      ),
      findsOneWidget,
      reason: 'the taken-down service shows as no longer available',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('bookmarked-service-5')),
        matching: find.byKey(const Key('service-unavailable-veil')),
      ),
      findsNothing,
    );
    // The server build never builds the practice copy's write store (the services' clock watches it in the practice
    // copy only): the services come from the server's repository.
    final ProviderContainer c = containerOf(tester);
    expect(c.exists(serviceStoreProvider), isFalse, reason: 'the practice services were read');
    expect(c.read(businessesRepositoryProvider), isA<FetchedBusinessesRepository>());
  });

  testOnPhone('a listing\'s bookmark goes to the server; refused, the mark goes back and the sentence shows once',
      (WidgetTester tester) async {
    final _Bookmarks bookmarks = _Bookmarks();
    await pumpApp(
      tester,
      now: _now,
      overrides: _fakes(business: _Business(), bookmarks: bookmarks, listings: FakeListings(<Listing>[lamp()])),
    );
    final ProviderContainer c = containerOf(tester);

    // On Home: the card's disc is there in this build, and a tap is sent.
    expect(_disc('40'), findsWidgets);
    await tester.tap(_disc('40').first);
    await tester.pumpAndSettle();
    expect(bookmarks.asked, <String>['set listing 40 true']);
    expect(c.read(savedListingIdsProvider), contains('40'));

    // Refused: the mark goes back, and the sentence is said in one toast, not one per card.
    bookmarks.refusal = 'This listing is no longer up.';
    await tester.tap(_disc('40').first);
    await tester.pumpAndSettle();
    expect(bookmarks.asked.last, 'set listing 40 false');
    expect(c.read(savedListingIdsProvider), contains('40'), reason: 'the removal was refused, so it is back');
    expect(find.text('This listing is no longer up.'), findsOneWidget);
    await _toastGone(tester);
    expect(find.text('This listing is no longer up.'), findsNothing);

    // On the listing's own page: its bookmark button, the same way.
    await _open(tester, RoutePaths.listing('40'));
    expect(find.byKey(const Key('detail-save')), findsOneWidget);
    bookmarks.refusal = 'Finish signing up first.';
    await tester.tap(find.byKey(const Key('detail-save')));
    await tester.pumpAndSettle();
    expect(bookmarks.asked.last, 'set listing 40 false');
    expect(c.read(savedListingIdsProvider), contains('40'));
    expect(find.text('Finish signing up first.'), findsOneWidget);
    await _toastGone(tester);

    bookmarks.refusal = null;
    await tester.tap(find.byKey(const Key('detail-save')));
    await tester.pumpAndSettle();
    expect(bookmarks.asked.last, 'set listing 40 false');
    expect(c.read(savedListingIdsProvider), isNot(contains('40')));
    expect(c.read(savedListingTroubleProvider)!.count, 2, reason: 'two refusals, and nothing since');
  });

  testOnPhone('on the Items tab, a refused removal brings the card back and its Undo toast gives way to the sentence',
      (WidgetTester tester) async {
    final _Bookmarks bookmarks = _Bookmarks()
      ..listingIds = <int>[40]
      ..listings = <api.BookmarkEntry>[_entry(listing: _listingCard(40, 'Desk lamp'))];
    await pumpApp(tester, now: _now, overrides: _fakes(business: _Business(), bookmarks: bookmarks));
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    expect(_disc('40'), findsOneWidget);

    bookmarks.refusal = 'Bookmarks are paused for a moment.';
    await tester.tap(_disc('40'));
    await tester.pumpAndSettle();
    expect(bookmarks.asked, <String>['set listing 40 false']);
    expect(containerOf(tester).read(savedListingIdsProvider), contains('40'));
    expect(_disc('40'), findsOneWidget, reason: 'the card is back');
    expect(find.text('Bookmarks are paused for a moment.'), findsOneWidget);
    expect(find.text('Removed from Bookmarks'), findsNothing, reason: 'its Undo would no longer be true');
    await _toastGone(tester);
  });

  testOnPhone('Home\'s search shows the services the server finds', (WidgetTester tester) async {
    final _Business business = _Business()
      ..found = <String, List<api.ServiceCard>>{
        'trim': <api.ServiceCard>[_card(6, 'Quick Trim')],
      };
    await pumpApp(tester, now: _now, overrides: _fakes(business: business, bookmarks: _Bookmarks()));
    await tester.enterText(
      find.descendant(of: find.byKey(const Key('home-search-field')), matching: find.byType(EditableText)),
      'Trim',
    );
    await tester.pump();
    await tester.pump(searchWait > serviceSearchWait ? searchWait : serviceSearchWait);
    await tester.pumpAndSettle();

    expect(business.asked, contains('search trim'));
    expect(find.byKey(const Key('results-services')), findsOneWidget);
    expect(find.byKey(const Key('result-service-6')), findsOneWidget);
    expect(containerOf(tester).exists(serviceStoreProvider), isFalse, reason: 'the practice services were read');
  });

  testOnPhone('the Bounty Board is open: its tab is the board, and /bounty/new opens the form', (WidgetTester tester) async {
    await pumpApp(tester, now: _now, overrides: _fakes(business: _Business(), bookmarks: _Bookmarks()));
    await tester.tap(tab('Looking For'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bounties-not-connected')), findsNothing);
    expect(find.byKey(const Key('bounty-board')), findsOneWidget);

    containerOf(tester).read(appRouterProvider).go(RoutePaths.newBounty);
    await tester.pumpAndSettle();
    expect(_at(tester), RoutePaths.newBounty);
    expect(find.byType(PostBountyScreen), findsOneWidget);
    expect(containerOf(tester).exists(bountyStoreProvider), isFalse, reason: 'the practice requests were read');
  });
}
