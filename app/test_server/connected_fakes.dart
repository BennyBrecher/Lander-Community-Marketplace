// Stand-ins for the server's services, business dashboard, bookmarks, Looking For requests, notifications and meals,
// for the tests of the SERVER build whose pages reach them without being about them (README.md in this folder):
// Services, Bookmarks, the Bounty Board, Account's My services and My Looking For posts, the bell and Home's "Meals
// today" row are connected, so a test that opens the app must not let them reach the network. Each answers with
// nothing.
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty_category.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_suggestions.dart';
import 'package:lcm/features/bounties/data/request_matches.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/businesses/data/my_business.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/businesses/data/serverpod_my_business.dart';
import 'package:lcm/features/businesses/data/service_draft.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meals_api.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

/// The server's services, for a test that does not look at them: none on the hub, none found.
class NoServices implements ServicesApi {
  @override
  Future<List<ServiceCategoryRow>?> categories() async => const <ServiceCategoryRow>[];

  @override
  Future<ServicesPage> browse({String? cursor}) async => const ServicesPage.page(<ServiceRecord>[]);

  @override
  Future<ServicesPage> search(String words, {String? cursor}) async => const ServicesPage.page(<ServiceRecord>[]);

  @override
  Future<ServiceAnswer> detail(String id) async => const ServiceAnswer.gone();

  @override
  Future<Outcome> submit(ServiceDraft draft, {required String requestId}) async => const NotAllowed('No.');

  @override
  Future<ServiceWriteAnswer> update(String id, ServiceDraft draft) async =>
      const ServiceWriteAnswer(NotAllowed('No.'));

  @override
  Future<Outcome> delist(String id) async => const NotAllowed('No.');
}

/// Her business dashboard, for a test that does not look at it: no services of her own.
class NoBusiness implements MyBusinessApi {
  @override
  Future<MyBusinessAnswer> load() async => const MyBusinessLoaded(
        MyBusiness(
          services: <MyService>[],
          inbox: <MyServiceChat>[],
          events: <MyServiceEvent>[],
          rating: null,
          unlistedDays: 30,
        ),
      );

  @override
  Future<MyBusinessHistoryAnswer> history({String? serviceId}) async =>
      const MyBusinessHistoryNotLoaded(serverEmptyAnswer);

  @override
  Future<MyBusinessProblem?> delist(String serviceId) async => null;
}

/// The server's bookmarks, for a test that does not look at them: none, and every change goes through.
class NoBookmarks implements BookmarksApi {
  @override
  Future<BookmarkIds?> ids() async => const BookmarkIds(listingIds: <String>[], serviceIds: <String>[]);

  @override
  Future<Outcome> set(BookmarkKind kind, String id, {required bool on}) async => const Succeeded();

  @override
  Future<BookmarkPage> page(BookmarkKind kind, {String? cursor}) async =>
      const BookmarkPage.page(<api.BookmarkEntry>[]);
}

/// The server's Looking For requests, for a test that does not look at them: an empty board, none of her own, and
/// every write refused.
class NoLookingFor implements LookingForApi {
  @override
  Future<List<BountyCategory>?> categories() async => const <BountyCategory>[];

  @override
  Future<BountiesPage> board(BountyFilter filter, {String? cursor}) async => const BountiesPage.page(<Bounty>[]);

  @override
  Future<BountiesPage> mine() async => const BountiesPage.page(<Bounty>[]);

  @override
  Future<BountyAnswer> detail(String id) async => const BountyAnswer.gone();

  @override
  Future<AnswersCheck> findAnswers({
    required String title,
    required String details,
    required BountyBoard? wants,
    required String? categoryId,
    required List<BountyCategory> categories,
  }) async =>
      const AnswersCheck(<KindedSuggestion>[]);

  @override
  Future<List<RequestMatch>?> requestsFor(AnswerableThing thing) async => const <RequestMatch>[];

  @override
  Future<Outcome> recordChoice(String checkId, SuggestionAction action, {KindedSuggestion? row}) async =>
      const Succeeded();

  @override
  Future<Outcome> create(BountyDraft draft, {required String requestId, String? answerCheckId}) async =>
      const NotAllowed('No.');

  @override
  Future<BountyWriteAnswer> update(String id, BountyDraft draft) async => const BountyWriteAnswer(NotAllowed('No.'));

  @override
  Future<Outcome> claim(String id, String text, {required String requestId}) async => const NotAllowed('No.');

  @override
  Future<SettleAnswer> settle(String id, {required String claimantId, required int? stars, String? body}) async =>
      const SettleAnswer(NotAllowed('No.'));

  @override
  Future<BountyWriteAnswer> close(String id) async => const BountyWriteAnswer(NotAllowed('No.'));

  @override
  Future<BountyWriteAnswer> renew(String id) async => const BountyWriteAnswer(NotAllowed('No.'));
}

/// The server's notifications, for a test that does not look at them: none, and every change goes through.
class NoNotifications implements NotificationsApi {
  @override
  Future<NotificationsPage> page({String? cursor}) async => const NotificationsPage.page(<api.NotificationView>[]);

  @override
  Future<Outcome> markRead(int id) async => const Succeeded();

  @override
  Future<Outcome> markAllRead() async => const Succeeded();

  @override
  Future<List<api.NotificationKind>?> kindsOff() async => const <api.NotificationKind>[];

  @override
  Future<Outcome> setSwitch(api.NotificationKind kind, {required bool on}) async => const Succeeded();
}

/// The server's meals, for a test that does not look at them: a day with no meals (as on a Saturday), so Home has no
/// "Meals today" row, and every request refused.
class NoMeals implements MealsApi {
  static const NotAllowed _no = NotAllowed('No.');

  @override
  Future<MealsAnswer<MealsToday>> today() async {
    final DateTime now = DateTime.utc(2026, 12, 19, 17);
    return MealsAnswer<MealsToday>.of(
      MealsToday(
        now: now,
        day: MealDay.at(now),
        periods: const <MealPeriod>[],
        offers: const <MealOffer>[],
        myOffers: const <MealOffer>[],
        myClaims: const <MealOffer>[],
      ),
    );
  }

  @override
  Future<Outcome> offer(MealType type, {String? dishId}) async => _no;

  @override
  Future<Outcome> ask(MealType type, {String? dishId, String? note}) async => _no;

  @override
  Future<Outcome> deleteAsk(String askId) async => _no;

  @override
  Future<Outcome> giveToAsk(String askId, {String? dishId}) async => _no;

  @override
  Future<Outcome> postTrade(
    MealType type, {
    required String haveDishId,
    String? wantDishId,
    bool fallback = false,
  }) async =>
      _no;

  @override
  Future<Outcome> deleteTrade(String tradeId) async => _no;

  @override
  Future<Outcome> takeTrade(String tradeId, {String? haveDishId}) async => _no;

  @override
  Future<Outcome> cancelTrade(String offerId) async => _no;

  @override
  Future<Outcome> withdraw(String offerId) async => _no;

  @override
  Future<Outcome> claim(String offerId) async => _no;

  @override
  Future<Outcome> release(String offerId) async => _no;

  @override
  Future<MealsAnswer<MealPass>> pass(String offerId) async => const MealsAnswer<MealPass>.refused(_no);
}
