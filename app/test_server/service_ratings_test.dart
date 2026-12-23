// The SERVER build's ratings (rules approved 2026-12-14), against stand-ins for the generated client's Ratings
// endpoint: a service's ratings (features/businesses/data/serverpod_service_ratings.dart), the ratings about the
// signed-in student (features/auth/data/serverpod_ratings_about_me.dart), each answer's translation, the refusals in
// the app's plain words, and where a person's rating comes from on the screens (the number a server answer carries
// for them, and nothing where none does). The service calls are tested here without a screen; a service's page is
// opened in connected_pages_test.dart. Run with the command in README.md.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/rating_line.dart';
import 'package:lcm/features/account/presentation/ratings_about_me_screen.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/auth/data/ratings_about_me.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/auth/data/serverpod_ratings_about_me.dart';
import 'package:lcm/features/businesses/data/service_ratings.dart';
import 'package:lcm/features/businesses/data/serverpod_service_ratings.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/pump_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// Stands where the network would be: the fake endpoint never reaches it, and says so if it ever did.
class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('the fake Ratings endpoint tried to reach the network: ${invocation.memberName}');
}

api.Outcome _ok() => api.Outcome(code: api.OutcomeCode.success);

api.Outcome _no(api.OutcomeCode code, String reason, {String? field}) =>
    api.Outcome(code: code, reason: reason, field: field);

/// Serverpod's Ratings endpoint, answering what a test tells it to and noting what it was asked.
class _FakeRatings extends api.EndpointRatings {
  _FakeRatings() : super(_NoNetwork());

  FutureOr<api.ServiceRatingsResult> Function(int serviceId, String? cursor) onService =
      (int _, String? _) => api.ServiceRatingsResult(outcome: _ok());
  FutureOr<api.RateResult> Function(int serviceId, int stars, String? body) onRate =
      (int _, int _, String? _) => api.RateResult(outcome: _ok());
  FutureOr<api.RatingsAboutMeResult> Function(String? cursor) onAboutMe =
      (String? _) => api.RatingsAboutMeResult(outcome: _ok(), count: 0, items: <api.RatingAboutMe>[]);
  FutureOr<api.ActionResult> Function(int ratingId) onReport = (int _) => api.ActionResult(outcome: _ok());
  final List<String> asked = <String>[];

  @override
  Future<api.ServiceRatingsResult> getServiceRatings(int serviceId, {String? cursor, required int pageSize}) async {
    asked.add('service $serviceId ${cursor ?? '-'} $pageSize');
    return onService(serviceId, cursor);
  }

  @override
  Future<api.RateResult> rateService(int serviceId, int stars, {String? body}) async {
    asked.add('rate $serviceId $stars ${body ?? '-'}');
    return onRate(serviceId, stars, body);
  }

  @override
  Future<api.RatingsAboutMeResult> getRatingsAboutMe({String? cursor, required int pageSize}) async {
    asked.add('about me ${cursor ?? '-'} $pageSize');
    return onAboutMe(cursor);
  }

  @override
  Future<api.ActionResult> reportRating(int ratingId) async {
    asked.add('report $ratingId');
    return onReport(ratingId);
  }
}

final DateTime _utc = DateTime.utc(2026, 12, 10, 15);

api.RatingView _view(int id, int stars, {String? body, bool reported = false}) => api.RatingView(
      id: id,
      stars: stars,
      body: body,
      createdAt: _utc,
      updatedAt: _utc,
      reported: reported,
    );

void main() {
  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue);
  });

  group("a service's ratings", () {
    test('a page: the average and count, newest-first ratings with no names, mine, and why the student may not',
        () async {
      final _FakeRatings endpoint = _FakeRatings()
        ..onService = (int id, String? cursor) => api.ServiceRatingsResult(
              outcome: _ok(),
              ratings: api.ServiceRatings(
                serviceId: id,
                average: 4.6,
                count: 5,
                ratings: <api.RatingView>[_view(9, 5, body: 'Clean fade.'), _view(7, 4, reported: true)],
                nextCursor: 'c7',
                mine: _view(9, 5, body: 'Clean fade.'),
                mayRate: false,
                refusal: api.RatingRefusal.chat_first,
                mayReport: false,
              ),
            );
      final ServiceRatingsAnswer answer = await ServerpodServiceRatingsApi(endpoint).load('42');
      final ServiceRatingsPage page = (answer as ServiceRatingsLoaded).page;
      expect(endpoint.asked, <String>['service 42 - $serviceRatingsPageSize']);
      expect(page.serviceId, '42');
      expect(page.summary!.words, '4.6 from 5 students');
      expect(page.ratings.map((ServiceRating r) => r.id), <String>['9', '7']);
      expect(page.ratings.first.body, 'Clean fade.');
      expect(page.ratings.first.createdAt, _utc.toLocal());
      expect(page.ratings.last.reported, isTrue);
      expect(page.nextCursor, 'c7');
      expect(page.mine!.stars, 5);
      expect(page.mayRate, isFalse);
      expect(page.refusal, RateRefusal.chatFirst);
      expect(page.removedReason, isNull);

      // The next page is asked for with the cursor.
      await ServerpodServiceRatingsApi(endpoint).load('42', cursor: 'c7');
      expect(endpoint.asked.last, 'service 42 c7 $serviceRatingsPageSize');
    });

    test('a rating staff removed: the reason the server sends is said with the refusal', () async {
      final _FakeRatings endpoint = _FakeRatings()
        ..onService = (int id, String? cursor) => api.ServiceRatingsResult(
              outcome: _ok(),
              ratings: api.ServiceRatings(
                serviceId: id,
                count: 0,
                ratings: const <api.RatingView>[],
                mayRate: false,
                refusal: api.RatingRefusal.removed,
                mineRemovedReason: 'Rude words',
                mayReport: false,
              ),
            );
      final ServiceRatingsPage page =
          ((await ServerpodServiceRatingsApi(endpoint).load('42')) as ServiceRatingsLoaded).page;
      expect(page.refusal, RateRefusal.removed);
      expect(page.removedReason, 'Rude words');
      expect(removedRatingWords(page.removedReason),
          'Staff removed your rating of this service: Rude words. You cannot rate it again.');
    });

    test('every refusal the server names becomes the app\'s own words for it', () {
      expect(refusalFromApi(api.RatingRefusal.not_onboarded), RateRefusal.notOnboarded);
      expect(refusalFromApi(api.RatingRefusal.not_found), RateRefusal.notFound);
      expect(refusalFromApi(api.RatingRefusal.own_service), RateRefusal.ownService);
      expect(refusalFromApi(api.RatingRefusal.removed), RateRefusal.removed);
      expect(refusalFromApi(api.RatingRefusal.chat_first), RateRefusal.chatFirst);
      expect(refusalFromApi(api.RatingRefusal.not_closed), isNull, reason: "an auction's rule, never a service's");
      expect(refusalFromApi(null), isNull);
      expect(serviceRatingsFromApi(
        api.ServiceRatings(serviceId: 1, count: 0, ratings: <api.RatingView>[], mayRate: true, mayReport: true),
      ).summary, isNull, reason: 'no ratings, no average');
    });

    test('rating: success, a refusal in plain words, an entry refused under its own box, a request that threw',
        () async {
      final _FakeRatings endpoint = _FakeRatings();
      final ServerpodServiceRatingsApi ratings = ServerpodServiceRatingsApi(endpoint);
      expect(await ratings.rate('42', stars: 4, body: '  Good cut.  '), isA<Succeeded>());
      expect(endpoint.asked.last, 'rate 42 4 Good cut.', reason: 'the text is sent tidied, and none when empty');
      await ratings.rate('42', stars: 4, body: '   ');
      expect(endpoint.asked.last, 'rate 42 4 -');

      endpoint.onRate = (int _, int _, String? _) => api.RateResult(
            outcome: _no(api.OutcomeCode.forbidden, 'You can rate a service once you and its owner have both written.'),
            refusal: api.RatingRefusal.removed,
          );
      expect((await ratings.rate('42', stars: 4) as NotAllowed).reason, rateRefusalWords(RateRefusal.removed));

      endpoint.onRate = (int _, int _, String? _) => api.RateResult(
            outcome: _no(api.OutcomeCode.invalid_input, 'Keep the text to 300 characters.', field: 'body'),
          );
      expect((await ratings.rate('42', stars: 4) as Invalid).problems, <String, String>{
        ratingBodyField: 'Keep the text to 300 characters.',
      });

      endpoint.onRate = (int _, int _, String? _) => throw TimeoutException('slow');
      expect(await ratings.rate('42', stars: 4), isA<Failed>());
      endpoint.onRate = (int _, int _, String? _) => throw api.ServerpodClientUnauthorized();
      expect((await ratings.rate('42', stars: 4) as NotAllowed).reason, ratingsServerSignedOut.sentence);
      // An id that is not one of Serverpod's numbers cannot be a real service: nothing is asked.
      final int before = endpoint.asked.length;
      expect(await ratings.rate('b01', stars: 4), isA<NotAllowed>());
      expect(endpoint.asked, hasLength(before));
    });

    test('reading: a refusal is the server\'s sentence; a failure may be tried again; nothing in it is a failure too',
        () async {
      final _FakeRatings endpoint = _FakeRatings()
        ..onService = (int _, String? _) =>
            api.ServiceRatingsResult(outcome: _no(api.OutcomeCode.forbidden, 'No such service.'));
      final ServerpodServiceRatingsApi ratings = ServerpodServiceRatingsApi(endpoint);
      RatingsProblem problem = ((await ratings.load('42')) as ServiceRatingsNotLoaded).problem;
      expect(problem, const RatingsProblem('No such service.'));
      endpoint.onService = (int _, String? _) => throw TimeoutException('slow');
      problem = ((await ratings.load('42')) as ServiceRatingsNotLoaded).problem;
      expect(problem.canRetry, isTrue);
      endpoint.onService = (int _, String? _) => api.ServiceRatingsResult(outcome: _ok());
      expect(((await ratings.load('42')) as ServiceRatingsNotLoaded).problem, ratingsEmptyAnswer);
    });

    test('reporting: the rating\'s number is sent, and a refusal is the server\'s own sentence', () async {
      final _FakeRatings endpoint = _FakeRatings();
      final ServerpodServiceRatingsApi ratings = ServerpodServiceRatingsApi(endpoint);
      expect(await ratings.report('9'), isA<Succeeded>());
      expect(endpoint.asked.last, 'report 9');
      endpoint.onReport =
          (int _) => api.ActionResult(outcome: _no(api.OutcomeCode.forbidden, 'No such rating about you.'));
      expect((await ratings.report('9') as NotAllowed).reason, 'No such rating about you.');
    });
  });

  group('the ratings about the signed-in student', () {
    test('a page: the rating in all, each rating with what it was for, newest first, and Report', () async {
      final _FakeRatings endpoint = _FakeRatings()
        ..onAboutMe = (String? _) => api.RatingsAboutMeResult(
              outcome: _ok(),
              average: 4.5,
              count: 2,
              items: <api.RatingAboutMe>[
                api.RatingAboutMe(
                  id: 12,
                  stars: 5,
                  body: 'Brought it the same day.',
                  createdAt: _utc,
                  updatedAt: _utc,
                  basedOnKind: api.RatingBasisKind.looking_for,
                  basedOnId: 3,
                  basedOnTitle: 'Mini fridge',
                  reported: false,
                ),
                api.RatingAboutMe(
                  id: 11,
                  stars: 4,
                  createdAt: _utc,
                  updatedAt: _utc,
                  basedOnKind: api.RatingBasisKind.auction,
                  basedOnId: 8,
                  reported: true,
                ),
              ],
            );
      final ServerpodRatingsAboutMeApi aboutMe = ServerpodRatingsAboutMeApi(endpoint);
      final RatingsAboutMePage page = ((await aboutMe.load()) as RatingsAboutMeLoaded).page;
      expect(page.summary!.words, '4.5 from 2 students');
      expect(page.items.map((RatingAboutMe r) => r.id), <String>['12', '11']);
      expect(basisWords(page.items.first.basis, page.items.first.basisTitle), 'For the Looking For post “Mini fridge”');
      expect(basisWords(page.items.last.basis, page.items.last.basisTitle), 'For an auction');
      expect(page.items.last.reported, isTrue);
      expect(await aboutMe.report('12'), isA<Succeeded>());
      expect(endpoint.asked.last, 'report 12');
    });
  });

  group("where a person's rating comes from on the screens", () {
    List<Override> fakes({required FakeProfiles profiles, FakeListings? listings, _FakeRatings? ratings}) =>
        <Override>[
          signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
          profileServiceProvider.overrideWithValue(profiles),
          listingsApiProvider.overrideWithValue(listings ?? FakeListings()),
          chatApiProvider.overrideWithValue(FakeChat()),
          mealsApiProvider.overrideWithValue(NoMeals()),
          notificationsApiProvider.overrideWithValue(NoNotifications()),
          ratingsAboutMeApiProvider.overrideWithValue(ServerpodRatingsAboutMeApi(ratings ?? _FakeRatings())),
          // Account asks what the student may open (the dashboards' row): a plain student, who may open none.
          adminApiProvider.overrideWithValue(
            DemoAdminApi.as(
              const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'),
              clock: () => DateTime(2026, 12, 14, 12),
            ),
          ),
        ];

    Future<void> open(WidgetTester tester, String address) async {
      unawaited(containerOf(tester).read(appRouterProvider).push(address));
      await tester.pumpAndSettle();
    }

    testOnPhone('Account shows the number the profile carries, and opens the ratings about the student', (
      WidgetTester tester,
    ) async {
      final _FakeRatings ratings = _FakeRatings()
        ..onAboutMe = (String? _) =>
            api.RatingsAboutMeResult(outcome: _ok(), average: 4.0, count: 1, items: <api.RatingAboutMe>[]);
      await pumpApp(
        tester,
        overrides: fakes(profiles: FakeProfiles(rating: RatingSummary.fromTotals(23, 5)), ratings: ratings),
      );
      await tester.tap(find.byKey(const Key('shell-account')));
      await tester.pumpAndSettle();
      final Finder own =
          find.descendant(of: find.byKey(const Key('account-rating')), matching: find.byType(RatingLine));
      expect(tester.widget<RatingLine>(own).words, '4.6 from 5 students');
      await tester.tap(find.byKey(const Key('account-rating-open')));
      await tester.pumpAndSettle();
      expect(find.byType(RatingsAboutMeScreen), findsOneWidget);
      expect(ratings.asked, <String>['about me - $ratingsPageSize']);
      // The list's answer carries the newest number, and every place that shows the student follows it.
      expect(containerOf(tester).read(ratingSummaryProvider('12'))!.words, '4.0 from 1 student');
    });

    testOnPhone("a listing's seller: the number the listing's answer carries; another student: none", (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        overrides: fakes(
          profiles: FakeProfiles(),
          listings: FakeListings(<Listing>[lamp(sellerRating: RatingSummary.fromTotals(9, 2))]),
        ),
      );
      await open(tester, RoutePaths.listing('40'));
      expect(
        tester.widget<RatingLine>(find.byKey(const Key('detail-seller-rating'))).words,
        '4.5 from 2 students',
      );
      // A chat's answer carries no rating, so a person met only there shows none.
      expect(containerOf(tester).read(ratingSummaryProvider('31')), isNull);
    });
  });
}
