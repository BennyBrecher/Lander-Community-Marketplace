// The SERVER build's half of "a service's average stays hidden until its third rating" (Benny, 2026-12-16; the
// practice build's half, with the reasons, is test/features/businesses/service_average_rule_test.dart). The numbers
// come from the server here: a hub card's average and count, a service page's ratings. At 0, 1, 2 and 3 ratings, on a
// 390-wide phone and in a 1280-wide window, in Roboto: the Service Hub's card and the folded Ratings row say how many
// below the rule and the average from it; the rule set to another number moves the line, and so does the rule's value
// the server's answers carry (the hub's and a service's page's; left out, the app keeps its own); Home's service
// results show no average; the owner's business dashboard and My services keep the true average at any count.
// Run with the command in README.md.
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/rating_line.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/businesses/data/serverpod_my_business.dart';
import 'package:lcm/features/businesses/data/serverpod_services.dart';
import 'package:lcm/features/businesses/data/service_ratings.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/businesses/presentation/service_ratings_section.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart' show rowIds, testOnDesktop, typeIn, useWindow;
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// Stands where the network would be: the fake endpoints never reach it, and say so if they ever did.
class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

api.Outcome _ok() => api.Outcome(code: api.OutcomeCode.success);

final DateTime _now = DateTime(2026, 12, 15, 12);
final DateTime _utc = DateTime.utc(2026, 12, 15, 12);

const Size _phone = Size(390, 844);
const Size _laptop = Size(1280, 800);

/// The stars of the service's ratings, oldest first: 5, 5, then 4, so three make (5 + 5 + 4) / 3 = 4.7.
const List<int> _stars = <int>[5, 5, 4];

/// What students see at each count, with the rule at its default of 3.
const Map<int, String> _shownAt = <int, String>{1: '1 rating', 2: '2 ratings', 3: '4.7 from 3 students'};

/// The same on a Service Hub card on a phone, where the average is written short (2026-12-16: the sentence ended in
/// "…" on a card on every iPhone narrower than 430).
const Map<int, String> _shownOnPhoneCard = <int, String>{1: '1 rating', 2: '2 ratings', 3: '4.7 · 3 ratings'};

RatingSummary? _summary(int count) => RatingSummary.of(_stars.take(count).toList());

/// Service 5, of student 31, with [count] ratings.
api.ServiceCard _card(int count) => api.ServiceCard(
      id: 5,
      name: 'Fade Street',
      categoryId: 20,
      description: 'What Fade Street does.',
      priceNote: r'$10',
      hours: 'Evenings',
      area: 'Dorm lobby',
      ownerId: 31,
      ownerUsername: 'owner_31',
      ratingAverage: _summary(count)?.average,
      ratingCount: count,
      status: api.ServiceStatus.available,
      createdAt: _utc,
    );

api.ServiceDetail _detail(int count) => api.ServiceDetail(
      id: 5,
      name: 'Fade Street',
      categoryId: 20,
      description: 'The whole description of Fade Street.',
      hours: 'Sun 2-6 pm',
      area: 'Library steps',
      ownerId: 31,
      ownerUsername: 'owner_31',
      ratingAverage: _summary(count)?.average,
      ratingCount: count,
      status: api.ServiceStatus.available,
      isMine: false,
      bookmarked: false,
      createdAt: _utc,
    );

/// The signed-in student's own service 9, with [count] ratings.
api.MyServiceRow _mine(int count) => api.MyServiceRow(
      id: 9,
      name: 'Quick Trim',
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
      ratingAverage: _summary(count)?.average,
      ratingCount: count,
      ratings14: count,
    );

/// Serverpod's Business endpoint: the hub (and a search with words), service 5's page, and the student's own.
class _Business extends api.EndpointBusiness {
  _Business(this.count, {this.own = false, this.hubRule, this.pageRule}) : super(_NoNetwork());

  final int count;
  final bool own;

  /// The rule ratings.spotlight_min_ratings as the hub's answers (and a search's) say it, and as service 5's page says
  /// it; null leaves it out, as a server from before 2026-12-17 does. A test changes them to change the server's rule.
  int? hubRule;
  int? pageRule;

  @override
  Future<api.ServiceSearchResult> searchServices({
    String? query,
    int? categoryId,
    String? cursor,
    required int pageSize,
  }) async =>
      api.ServiceSearchResult(outcome: _ok(), items: <api.ServiceCard>[_card(count)], spotlightMinRatings: hubRule);

  @override
  Future<api.ServiceResult> getService(int serviceId) async =>
      api.ServiceResult(outcome: _ok(), service: _detail(count), spotlightMinRatings: pageRule);

  @override
  Future<api.MyBusinessResult> getMyBusiness() async => api.MyBusinessResult(
        outcome: _ok(),
        business: api.MyBusiness(
          services: own ? <api.MyServiceRow>[_mine(count)] : <api.MyServiceRow>[],
          inbox: <api.MyServiceChat>[],
          events: <api.MyServiceEvent>[],
          ratingCount: own ? count : 0,
          ratingAverage: own ? _summary(count)?.average : null,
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
          api.CategoryView(id: 20, kind: api.CategoryKind.service, slug: 'barber-grooming', name: 'Barber & grooming',
              sortOrder: 1208, freeOnly: false),
        ],
      );
}

/// A service's ratings page as the server would answer it: [count] ratings and their summary.
class _Ratings implements ServiceRatingsApi {
  _Ratings(this.count);

  final int count;

  @override
  Future<ServiceRatingsAnswer> load(String serviceId, {String? cursor}) async => ServiceRatingsLoaded(
        ServiceRatingsPage(
          serviceId: serviceId,
          summary: _summary(count),
          ratings: <ServiceRating>[
            for (int i = count - 1; i >= 0; i--)
              ServiceRating(
                id: 'rating-$i',
                stars: _stars[i],
                createdAt: _utc.subtract(Duration(days: 10 - i)),
                updatedAt: _utc.subtract(Duration(days: 10 - i)),
                reported: false,
              ),
          ],
          mayRate: false,
          mayReport: false,
        ),
      );

  @override
  Future<Outcome> rate(String serviceId, {required int stars, String? body}) async => const NotAllowed('No.');

  @override
  Future<Outcome> report(String ratingId) async => const NotAllowed('No.');
}

List<Override> _fakes(int count, {bool own = false, _Business? server}) {
  final _Business business = server ?? _Business(count, own: own);
  return <Override>[
    signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
    profileServiceProvider.overrideWithValue(FakeProfiles()),
    listingsApiProvider.overrideWithValue(FakeListings()),
    chatApiProvider.overrideWithValue(FakeChat()),
    mealsApiProvider.overrideWithValue(NoMeals()),
    notificationsApiProvider.overrideWithValue(NoNotifications()),
    servicesApiProvider.overrideWithValue(ServerpodServicesApi(business, _Categories())),
    myBusinessApiProvider.overrideWithValue(ServerpodMyBusinessApi(business)),
    bookmarksApiProvider.overrideWithValue(NoBookmarks()),
    serviceRatingsApiProvider.overrideWithValue(_Ratings(count)),
    lookingForApiProvider.overrideWithValue(NoLookingFor()),
    adminApiProvider.overrideWithValue(
      DemoAdminApi.as(const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'), clock: () => _now),
    ),
  ];
}

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Opens the app signed in, at [size]: a phone of that size, or a laptop's window.
Future<void> _openAt(WidgetTester tester, Size size, int count, {bool own = false, _Business? server}) async {
  await pumpApp(tester, now: _now, overrides: _fakes(count, own: own, server: server));
  if (size.width < 700) {
    tester.view.physicalSize = size * phonePixelRatio;
    await tester.pumpAndSettle();
  } else {
    await useWindow(tester, size);
  }
}

Future<void> _go(WidgetTester tester, String address) async {
  containerOf(tester).read(appRouterProvider).go(address);
  await tester.pumpAndSettle();
}

Future<void> _push(WidgetTester tester, String address) async {
  unawaited(containerOf(tester).read(appRouterProvider).push(address));
  await tester.pumpAndSettle();
}

String _ratingIn(WidgetTester tester, String key) =>
    tester.widget<RatingLine>(find.descendant(of: _keyed(key), matching: find.byType(RatingLine))).words;

List<String> _cutIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines) (e.widget as RichText).text.toPlainText(),
    ];

void main() {
  setUpAll(loadRealFontOnPhone);

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  for (final Size size in <Size>[_phone, _laptop]) {
    final bool desk = size == _laptop;
    final void Function(String, Future<void> Function(WidgetTester)) testAt = desk ? testOnDesktop : testOnPhone;
    final String where = desk ? 'in a 1280-wide window' : 'on a 390-wide phone';

    group(where, () {
      for (final int count in <int>[0, 1, 2, 3]) {
        testAt('at $count ratings the service\'s page says "${_shownAt[count] ?? noRatingsYetWords}" and the hub card '
            '${count == 0 ? 'has no rating line' : '"${(desk ? _shownAt : _shownOnPhoneCard)[count]}"'}',
            (WidgetTester tester) async {
          await _openAt(tester, size, count);
          await _go(tester, RoutePaths.services);
          expect(_keyed('business-5'), findsOneWidget);
          if (count == 0) {
            expect(_keyed('business-rating-5'), findsNothing);
          } else {
            expect(tester.widget<RatingLine>(_keyed('business-rating-5')).words,
                desk ? _shownAt[count] : _shownOnPhoneCard[count]);
          }
          // Nothing on the card is cut, the average's own words included (a phone's card writes them short).
          expect(_cutIn(_keyed('business-5')), isEmpty);
          if (count < 3) expect(find.textContaining('from $count student', skipOffstage: false), findsNothing);

          await _push(tester, RoutePaths.service('5'));
          if (count == 0) {
            expect(find.descendant(of: _keyed('flyer-rating'), matching: find.text(noRatingsYetWords)), findsOneWidget);
          } else {
            expect(_ratingIn(tester, 'flyer-rating'), _shownAt[count]);
            expect(_cutIn(_keyed('flyer-ratings-row')), isEmpty);
            // Each rating can still be read.
            await tester.ensureVisible(_keyed('flyer-ratings-fold'));
            await tester.pumpAndSettle();
            await tester.tap(_keyed('flyer-ratings-fold'));
            await tester.pumpAndSettle();
            expect(<String>[for (final String id in rowIds(tester, 'flyer-rating-')) if (id.startsWith('rating-')) id],
                hasLength(count));
            // Below the rule, one quiet line says why there is no average; from it, nothing.
            final Finder why = _keyed('flyer-ratings-why-no-average');
            if (count < 3) {
              expect(tester.widget<Text>(why).data, 'An average shows once a service has 3 ratings.');
            } else {
              expect(why, findsNothing);
            }
            expect(_cutIn(_keyed('flyer-ratings')), isEmpty);
          }
          expect(tester.takeException(), isNull);
        });
      }

      testAt('the rule set to 2: two ratings show the average', (WidgetTester tester) async {
        await _openAt(tester, size, 2);
        containerOf(tester).read(spotlightMinRatingsProvider.notifier).set(2);
        await _go(tester, RoutePaths.services);
        expect(tester.widget<RatingLine>(_keyed('business-rating-5')).words,
            desk ? '5.0 from 2 students' : '5.0 · 2 ratings');
        await _push(tester, RoutePaths.service('5'));
        expect(_ratingIn(tester, 'flyer-rating'), '5.0 from 2 students');
        expect(tester.takeException(), isNull);
      });

      testAt('the server says the rule is 2: two ratings show the average on the card and the page, and when it '
          'says 3 again the average hides', (WidgetTester tester) async {
        final _Business server = _Business(2, hubRule: 2, pageRule: 2);
        await _openAt(tester, size, 2, server: server);
        await _go(tester, RoutePaths.services);
        expect(containerOf(tester).read(spotlightMinRatingsProvider), 2);
        expect(tester.widget<RatingLine>(_keyed('business-rating-5')).words,
            desk ? '5.0 from 2 students' : '5.0 · 2 ratings');
        await _push(tester, RoutePaths.service('5'));
        expect(_ratingIn(tester, 'flyer-rating'), '5.0 from 2 students');

        // A developer sets the rule back to 3: the next answer about the service says so.
        server
          ..hubRule = 3
          ..pageRule = 3;
        await containerOf(tester).read(serverServicesProvider.notifier).refresh();
        await tester.pumpAndSettle();
        expect(containerOf(tester).read(spotlightMinRatingsProvider), 3);
        expect(_ratingIn(tester, 'flyer-rating'), '2 ratings');
        expect(find.textContaining('from 2 students', skipOffstage: false), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testAt('a service\'s page opened by its address alone takes the rule from its own answer',
          (WidgetTester tester) async {
        // The hub's answer leaves the rule out; only getService says it.
        final _Business server = _Business(2, pageRule: 2);
        await _openAt(tester, size, 2, server: server);
        await _push(tester, RoutePaths.service('5'));
        expect(containerOf(tester).read(spotlightMinRatingsProvider), 2);
        expect(_ratingIn(tester, 'flyer-rating'), '5.0 from 2 students');
        expect(tester.takeException(), isNull);
      });

      testAt('answers that leave the rule out keep 3', (WidgetTester tester) async {
        await _openAt(tester, size, 2);
        await _go(tester, RoutePaths.services);
        await _push(tester, RoutePaths.service('5'));
        expect(containerOf(tester).read(spotlightMinRatingsProvider), spotlightMinRatingsDefault);
        expect(_ratingIn(tester, 'flyer-rating'), '2 ratings');
        expect(tester.takeException(), isNull);
      });

      testAt('Home\'s service results show no average', (WidgetTester tester) async {
        await _openAt(tester, size, 2);
        await _go(tester, RoutePaths.home);
        await typeIn(tester, 'home-search-field', 'Fade');
        expect(_keyed('result-service-5'), findsOneWidget);
        expect(find.descendant(of: _keyed('result-service-5'), matching: find.byType(RatingLine)), findsNothing);
        expect(find.textContaining('from 2 students', skipOffstage: false), findsNothing);
        expect(tester.takeException(), isNull);
      });
    });
  }

  for (final int count in <int>[1, 2]) {
    testOnDesktop('the owner at $count ratings: the business dashboard keeps the true average', (
      WidgetTester tester,
    ) async {
      await _openAt(tester, _laptop, count, own: true);
      await _go(tester, RoutePaths.business);
      final List<String?> cell = <String?>[
        for (final Element e
            in find.descendant(of: _keyed('biz-services-list-rating-9'), matching: find.byType(Text)).evaluate())
          (e.widget as Text).data,
      ];
      expect(cell.first, _summary(count)!.words);
      expect(tester.takeException(), isNull);
    });
  }
}
