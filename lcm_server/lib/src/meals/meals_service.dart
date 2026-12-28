// Hefker meals: a student on the cafeteria meal plan who will not eat a meal gives it away ("hefker" means
// ownerless), the first student to claim it gets it, and shows the meal pass at the counter. This file holds the
// rules of "today", giving, taking back, claiming and the pass. It owns the meal_offer table.
//
// THE PIECES, each in its own file:
//   college_time.dart     New York's clock: what day it is at the college, and when "4:30 PM" happens
//   meal_table.dart       which meal is served on which weekday, and its release time (three rules)
//   meal_words.dart       every sentence
//   meal_contexts.dart    what the Chats list needs to know about a meal
//   meal_alerts.dart      telling the students who asked for a meal that one was just given
//   rule_one_claim.dart   RULE: one claimed lunch and one claimed dinner at a time (a developer can switch it off)
//   meal_release.dart     the student who claimed a meal gives it back
//   meal_menu_service.dart  the cafeteria's dishes per meal and weekday; the developer dashboard's Meal menu
//   meal_asks.dart        asking for a meal, and giving a meal straight to an ask
//   meal_trades.dart      trade posts, pairing, "Trade", and cancelling a pair
//
// DISHES, ASKS AND TRADES ride on the same rows: a meal given to an ask, and each side of a trade pair, is an
// ordinary meal_offer row created already claimed (the dish's name stored on it), so the pass, the chat line,
// the release time and the one-claim rule hold for them unchanged. The two meals of a pair name each other
// (paired_offer_id) and stand or fall together: neither can be released, only the trade cancelled.
//
// LOCKS, always taken in this order so no two writes wait for each other: the meal-time lock of one college,
// day and meal (trades and asks only, [lockMealTime]), then all the students' locks a write needs, taken together
// in ascending id and never one more afterwards ([lockStudents]),
// then rows (FOR UPDATE). A claim takes its student's lock, then the offer's row; it never waits for a meal-time
// lock.
//
// HOW A MEAL ENDS BY ITSELF, with no background worker: every offer keeps its release time, and every read and
// every rule here works its state out from the clock ([mealStateAt]), so an offer past its release time is over
// from that moment. Reading "today" also marks such rows with one statement ([MealsService.sweepOver]), only so
// the table says the same. Thirty days after its release time the hourly clean-up deletes the row for good
// ([MealsService.sweepOld]); until then the pass still answers.
//
// FIRST CLAIM WINS: a claim locks the offer's row (SELECT ... FOR UPDATE) for its transaction. Two claims at the
// same moment are two transactions; the second waits at the lock, then reads the row the first one committed,
// finds it claimed and is told "Someone claimed it a moment before you." The same transaction writes LCM's status
// line into the two students' chat and the giver's notification, so a claim and its line exist together or not
// at all.
//
// A meal is NOT a listing: it earns no interest points, is never searched, bookmarked, rated or matched, and never
// asks "Did it sell?". Nothing here calls the modules that do those things.
//
// The sentences and the order of the checks are the practice copy's (app/lib/features/listings/meals/data/
// practice_meals.dart), so both builds answer the same.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../admin/purge.dart';
import '../generated/protocol.dart';
import '../messaging/messaging_service.dart';
import '../notifications/notifications_service.dart';
import '../requests/requests_service.dart';
import '../shared/housekeeping.dart';
import '../shared/rule_failure.dart';
import 'college_time.dart';
import 'meal_alerts.dart';
import 'meal_asks.dart';
import 'meal_menu_service.dart';
import 'meal_table.dart';
import 'meal_trades.dart';
import 'meal_words.dart';
import 'rule_one_claim.dart'; // RULE: one claim

/// Where [offer] stands at [now]: taken back; else over once its release time has come; else claimed or open.
/// The row's own status is not asked about "over": the clock decides, so no worker has to mark it in time.
MealOfferState mealStateAt(MealOffer offer, DateTime now) {
  if (offer.status == MealOfferState.withdrawn) return MealOfferState.withdrawn;
  if (!now.isBefore(offer.releaseAt)) return MealOfferState.over;
  return offer.claimerId == null ? MealOfferState.open : MealOfferState.claimed;
}

class MealsService {
  const MealsService();

  static const _accounts = AccountsService();
  static const _requests = RequestsService();
  static const _messaging = MessagingService();
  static const _notifications = NotificationsService();
  static const _table = MealTable();
  static const _alerts = MealAlerts();
  static const _oneClaim = OneClaimRule(); // RULE: one claim
  static const _menu = MealMenuService();
  static const _asks = MealAsks();
  static const _trades = MealTrades();
  static const _purge = Purge();
  static const _offerOperation = 'offerMeal';

  /// How long after its release time a meal's rows are kept (SDD T-retention, the meal row). Until then the pass
  /// still answers and the bell's meal notices still open it.
  static const keptAfterRelease = Duration(days: 30);

  /// The clock every meal rule goes by; a test replaces it.
  static DateTime Function() clock = DateTime.now;

  /// The moment it is now, in UTC.
  static DateTime now() => clock().toUtc();

  // ---------------------------------------------------------------------------------------------------------
  // Today
  // ---------------------------------------------------------------------------------------------------------

  /// The college's day and its meals, the meals other students of [caller]'s college are giving that can be
  /// claimed now, and [caller]'s own: what they gave and what they hold today, in any state. The app's Home row
  /// reads it. For students only.
  Future<MealsTodayResult> today(Session session, Student caller) async {
    studentsOnly(caller);
    final at = now();
    await sweepOver(session, at);
    final wall = collegeWall(at);
    final periods = await _table.periodsOn(session, wall);
    final menu = await _menu.todayMenu(session, caller.collegeId, wall);
    final next = await _table.nextAfter(session, at);
    final asks = await _asks.viewsOfDay(
      session,
      collegeId: caller.collegeId,
      day: wall.dayText,
      viewerId: caller.id!,
      now: at,
    );
    final trades = await _trades.viewsOfDay(
      session,
      collegeId: caller.collegeId,
      day: wall.dayText,
      viewerId: caller.id!,
      now: at,
    );
    final rows = await MealOffer.db.find(
      session,
      where: (t) =>
          t.collegeId.equals(caller.collegeId) & t.day.equals(wall.dayText),
      orderByList: (t) => [t.createdAt.asc(), t.id.asc()],
    );
    final views = await viewsOf(session, rows, viewerId: caller.id!, now: at);
    return MealsTodayResult(
      outcome: successOutcome(),
      now: at,
      day: wall.dayText,
      periods: [
        for (final period in periods)
          MealPeriodView(
            type: period.type,
            releaseAt: period.releaseAt,
            open: at.isBefore(period.releaseAt),
          ),
      ],
      offers: [
        for (final view in views)
          if (view.giverId != caller.id && view.state == MealOfferState.open)
            view,
      ],
      myOffers: [
        for (final view in views)
          if (view.giverId == caller.id) view,
      ],
      myClaims: [
        for (final view in views)
          if (view.claimerId == caller.id) view,
      ],
      menu: [for (final dish in menu) MealMenuService.view(dish)],
      nextMealType: next?.type,
      nextMealDay: next?.day,
      asks: [
        for (final ask in asks)
          if (ask.askerId != caller.id && ask.state == MealAskState.open) ask,
      ],
      trades: [
        for (final trade in trades)
          if (trade.ownerId != caller.id && trade.state == MealTradeState.open)
            trade,
      ],
      myAsks: [
        for (final ask in asks)
          if (ask.askerId == caller.id) ask,
      ],
      myTrades: [
        for (final trade in trades)
          if (trade.ownerId == caller.id) trade,
      ],
    );
  }

  /// Marks every open or claimed offer whose release time has passed as over. One statement on the
  /// (status, release_at) index; a row already over or taken back is never touched. No rule depends on it having
  /// run. Returns how many rows it marked.
  Future<int> sweepOver(Session session, DateTime at) async {
    final parameters = QueryParameters.named({'now': sqlTime(at)});
    final meals = await session.db.unsafeExecute(
      "UPDATE meal_offer SET status = 'over' "
      "WHERE status IN ('open', 'claimed') AND release_at <= @now::timestamp",
      parameters: parameters,
    );
    // Asks and unpaired trade posts end at the same moment; a paired post stays paired, as the record of the pair.
    await session.db.unsafeExecute(
      "UPDATE meal_ask SET status = 'over' "
      "WHERE status = 'open' AND release_at <= @now::timestamp",
      parameters: parameters,
    );
    await session.db.unsafeExecute(
      "UPDATE meal_trade SET status = 'over' "
      "WHERE status = 'open' AND release_at <= @now::timestamp",
      parameters: parameters,
    );
    return meals;
  }

  /// The hourly clean-up's step for meals (shared/housekeeper.dart): deletes every meal, ask and trade post whose
  /// release time is more than [keptAfterRelease] past, whatever its status, with the notices about those meals,
  /// and returns how many rows of the three meal tables went. The status is not asked: a row is marked over only
  /// when somebody reads "today" ([sweepOver]), so the clock decides here too. The chats LCM opened for these
  /// meals stay; their title then reads as no longer available. The menu is never touched.
  ///
  /// One transaction and one moment for all three tables (admin/purge.dart, oldMeals), so the two meals of a
  /// trade go together. With [countOnly] the deletes happen and are rolled back: nothing changes, and the answer
  /// is how many rows would go.
  Future<int> sweepOld(Session session, {bool countOnly = false}) async {
    final before = now().subtract(keptAfterRelease);
    return Housekeeping.inTransaction(
      session,
      countOnly: countOnly,
      work: (tx) async {
        final counts = await _purge.oldMeals(session, tx, before: before);
        return counts
            .where((c) => Purge.mealRowKinds.contains(c.what))
            .fold<int>(0, (sum, c) => sum + c.rows);
      },
    );
  }

  // ---------------------------------------------------------------------------------------------------------
  // Giving a meal, and taking it back
  // ---------------------------------------------------------------------------------------------------------

  /// [giver] gives their [type] meal of today: it is up for a claim until that meal's release time, and ends by
  /// itself then. Refused, in plain words, when that meal is not served today, when its release time has passed,
  /// and when they already gave that meal today (one they took back does not count, so it can be given again).
  /// The students waiting for a meal are told in the same transaction (meal_alerts.dart). A retry with the same
  /// request ID returns the first answer and saves nothing twice.
  Future<MealOfferResult> offer(
    Session session,
    Student giver,
    MealType type,
    String requestId, {
    int? dishId,
  }) async {
    _requests.checkRequestId(requestId);
    studentsOnly(giver);

    final ({MealOfferResult result, List<Notification> notices}) saved;
    try {
      saved = await session.db.transaction((tx) async {
        // One giver's offers take turns, so two taps cannot both pass "did I already give it?".
        await lockStudent(session, tx, giver.id!);
        final stored = await _requests.find(
          session,
          tx,
          studentId: giver.id!,
          operation: _offerOperation,
          requestId: requestId,
        );
        if (stored != null) {
          return (
            result: MealOfferResult.fromJson(stored),
            notices: const <Notification>[],
          );
        }

        final at = now();
        final wall = collegeWall(at);
        final period = await openPeriod(session, type, wall, at);
        await checkCanGive(session, tx, giver.id!, type, wall.dayText, at);
        final dish = dishId == null
            ? null
            : await _menu.onTodaysMenu(
                session,
                tx,
                collegeId: giver.collegeId,
                type: type,
                dishId: dishId,
                wall: wall,
                field: 'dishId',
              );

        final offer = await MealOffer.db.insertRow(
          session,
          MealOffer(
            collegeId: giver.collegeId,
            giverId: giver.id!,
            mealType: type,
            day: wall.dayText,
            releaseAt: period.releaseAt,
            status: MealOfferState.open,
            createdAt: at,
            dishId: dish?.id,
            dishName: dish?.name,
          ),
          transaction: tx,
        );
        final notices = await _alerts.tellRequesters(session, tx, offer);
        final result = MealOfferResult(
          outcome: successOutcome(),
          now: at,
          offer: _view(offer, giver.id!, at, {giver.id!: giver.username}),
        );
        await _requests.store(
          session,
          tx,
          studentId: giver.id!,
          operation: _offerOperation,
          requestId: requestId,
          result: result.toJson(),
        );
        return (result: result, notices: notices);
      });
    } on DatabaseException {
      // Two copies of the same request ran at once and the other one committed; answer with what it saved.
      final stored = await _requests.findCommitted(
        session,
        studentId: giver.id!,
        operation: _offerOperation,
        requestId: requestId,
      );
      if (stored != null) return MealOfferResult.fromJson(stored);
      rethrow;
    }
    await _alerts.pushAfterCommit(session, saved.notices);
    return saved.result;
  }

  /// [giver] takes their meal [offerId] back. Only its giver may, and only while nobody has claimed it and its
  /// release time is still ahead. (A claimed meal cannot be taken back, so no claimer ever has to be told.)
  Future<MealOfferResult> withdraw(
    Session session,
    Student giver,
    int offerId,
  ) async {
    studentsOnly(giver);
    return session.db.transaction((tx) async {
      final offer = await lockOffer(session, tx, giver, offerId);
      final at = now();
      if (offer.giverId != giver.id) {
        throw RuleFailure.forbidden(onlyGiverTakesBack);
      }
      if (offer.status == MealOfferState.withdrawn) {
        throw RuleFailure.forbidden(alreadyTakenBack);
      }
      final claimerId = offer.claimerId;
      if (claimerId != null) {
        final names = await _usernames(session, {claimerId}, tx: tx);
        throw RuleFailure.forbidden(alreadyClaimedBy(names[claimerId] ?? ''));
      }
      if (!at.isBefore(offer.releaseAt)) {
        throw RuleFailure.forbidden(mealAlreadyEnded(offer.releaseAt));
      }
      final saved = await MealOffer.db.updateRow(
        session,
        offer.copyWith(status: MealOfferState.withdrawn),
        columns: (t) => [t.status],
        transaction: tx,
      );
      return MealOfferResult(
        outcome: successOutcome(),
        now: at,
        offer: _view(saved, giver.id!, at, {giver.id!: giver.username}),
      );
    });
  }

  // ---------------------------------------------------------------------------------------------------------
  // Claiming
  // ---------------------------------------------------------------------------------------------------------

  /// [claimer] claims the meal [offerId]. The first claim wins (the top of this file). Refused, in plain words:
  /// a meal of another college (it reads as one that does not exist), their own meal, one its giver took back,
  /// one whose release time has passed, one someone else holds, and, while the one-claim rule is on, when they
  /// already hold a meal of that meal time. Claiming a meal they already hold succeeds again and writes nothing.
  ///
  /// On success, in the one transaction: the offer names its claimer, LCM writes its status line into the chat
  /// between the two (made if they have none about this meal), and the giver is told.
  Future<MealOfferResult> claim(
    Session session,
    Student claimer,
    int offerId,
  ) async {
    studentsOnly(claimer);
    final oneClaim = await _oneClaim.isOn(session); // RULE: one claim

    final ({MealOfferResult result, StatusLine? line, Notification? note})
    saved = await session.db.transaction((tx) async {
      // One student's claims take turns, so two claims at once cannot both pass the one-claim rule. Always
      // taken before the offer's own lock, so two claims can never wait for each other.
      await lockStudent(session, tx, claimer.id!);
      final offer = await lockOffer(session, tx, claimer, offerId);
      final at = now();
      final names = await _usernames(session, {
        offer.giverId,
        claimer.id!,
      }, tx: tx);
      final giver = names[offer.giverId] ?? '';

      if (offer.giverId == claimer.id) {
        throw RuleFailure.forbidden(mealIsYourOwn);
      }
      if (offer.status == MealOfferState.withdrawn) {
        throw RuleFailure.forbidden(giverTookItBack(giver));
      }
      if (!at.isBefore(offer.releaseAt)) {
        throw RuleFailure.forbidden(
          mealAlreadyFree(offer.mealType, offer.releaseAt),
        );
      }
      if (offer.claimerId != null) {
        if (offer.claimerId != claimer.id) {
          throw RuleFailure.forbidden(someoneWasFaster);
        }
        // Theirs already: pressing Claim twice is not a refusal, and writes no second line.
        return (
          result: MealOfferResult(
            outcome: successOutcome(),
            now: at,
            offer: _view(offer, claimer.id!, at, names),
          ),
          line: null,
          note: null,
        );
      }
      if (oneClaim) {
        // RULE: one claim
        await _oneClaim.check(
          session,
          tx,
          claimerId: claimer.id!,
          offer: offer,
          now: at,
        );
      }

      final line = await _messaging.statusLineLocked(
        session,
        tx,
        contextKind: ConversationContextKind.meal,
        contextId: offer.id!,
        collegeId: offer.collegeId,
        ownerId: offer.giverId,
        otherId: claimer.id!,
        causedById: claimer.id!,
        body: claimedLine(
          giver: giver,
          receiver: claimer.username,
          type: offer.mealType,
          dayText: offer.day,
          claimedAt: at,
          dish: offer.dishName,
        ),
        at: at,
      );
      // The claimer has a meal of this meal time now, so their ask for one closes.
      await _asks.closeFor(session, tx, studentId: claimer.id!, offer: offer);
      final claimed = await MealOffer.db.updateRow(
        session,
        offer.copyWith(
          status: MealOfferState.claimed,
          claimerId: claimer.id,
          claimedAt: at,
          conversationId: line.conversationId,
        ),
        columns: (t) => [
          t.status,
          t.claimerId,
          t.claimedAt,
          t.conversationId,
        ],
        transaction: tx,
      );
      // "<name> claimed your lunch": about the chat the line went into, so opening that chat reads it.
      final note = await _notifications.addInTransaction(
        session,
        tx,
        recipientId: offer.giverId,
        actorId: claimer.id,
        kind: NotificationKind.meal_claimed,
        subjectKind: NotificationSubjectKind.conversation,
        subjectId: line.conversationId,
      );
      return (
        result: MealOfferResult(
          outcome: successOutcome(),
          now: at,
          offer: _view(claimed, claimer.id!, at, names),
        ),
        line: line,
        note: note,
      );
    });
    // Only what was committed is announced: the line to both students' streams, the push to the giver.
    final line = saved.line;
    if (line != null) await _messaging.publishStatusLine(session, line);
    final note = saved.note;
    if (note != null) await _notifications.queuePushIfWanted(session, note);
    return saved.result;
  }

  // ---------------------------------------------------------------------------------------------------------
  // The pass
  // ---------------------------------------------------------------------------------------------------------

  /// The meal pass of the claimed meal [offerId], for its giver and the student who claimed it only: both names,
  /// the meal, its day, when it was claimed and until when it is good. A pass past its release time is still
  /// answered (the app shows it as over). Everyone else is refused in the same words as for a meal that does not
  /// exist; the giver of a meal nobody holds learns that it has no pass.
  Future<MealPassResult> pass(
    Session session,
    Student viewer,
    int offerId,
  ) async {
    studentsOnly(viewer);
    final offer = await MealOffer.db.findById(session, offerId);
    if (offer == null || offer.collegeId != viewer.collegeId) {
      throw RuleFailure.forbidden(mealGone);
    }
    final claimerId = offer.claimerId;
    final claimedAt = offer.claimedAt;
    final isGiver = offer.giverId == viewer.id;
    if (claimerId == null || claimedAt == null) {
      throw RuleFailure.forbidden(isGiver ? nobodyHoldsIt : mealGone);
    }
    if (!isGiver && claimerId != viewer.id) {
      throw RuleFailure.forbidden(mealGone);
    }
    final names = await _usernames(session, {offer.giverId, claimerId});
    return MealPassResult(
      outcome: successOutcome(),
      now: now(),
      pass: MealPassView(
        offerId: offer.id!,
        giverId: offer.giverId,
        giverUsername: names[offer.giverId] ?? '',
        receiverId: claimerId,
        receiverUsername: names[claimerId] ?? '',
        type: offer.mealType,
        day: offer.day,
        claimedAt: claimedAt,
        goodUntil: offer.releaseAt,
        dishName: offer.dishName,
        pairedOfferId: offer.pairedOfferId,
      ),
    );
  }

  // ---------------------------------------------------------------------------------------------------------
  // What the other meal files share
  // ---------------------------------------------------------------------------------------------------------

  /// Meals are for students, a developer included: college staff do not eat on the meal plan
  /// (StudentMarket.usesMarketAsStudent).
  void studentsOnly(Student caller) {
    if (!caller.usesMarketAsStudent) {
      throw RuleFailure.forbidden(mealsForStudents);
    }
  }

  /// The [type] meal of the college day [wall], refused in plain words when it is not served that day or its
  /// release time is no longer ahead of [at].
  Future<MealPeriod> openPeriod(
    Session session,
    MealType type,
    CollegeWall wall,
    DateTime at,
  ) async {
    final periods = await _table.periodsOn(session, wall);
    final period = periods.where((p) => p.type == type).firstOrNull;
    if (period == null) {
      throw RuleFailure.forbidden(
        mealNotServed(type, wall.dayText, anyMealThatDay: periods.isNotEmpty),
      );
    }
    if (!at.isBefore(period.releaseAt)) {
      throw RuleFailure.forbidden(mealAlreadyFree(type, period.releaseAt));
    }
    return period;
  }

  /// Refuses when [giverId] may not give their [type] meal of [day]: they already gave it (a meal they took back
  /// does not count, nor one that went back in a cancelled trade), or they have a trade post up for it. Called
  /// under the giver's lock.
  Future<void> checkCanGive(
    Session session,
    Transaction tx,
    int giverId,
    MealType type,
    String day,
    DateTime at, {
    int? exceptTradeId,
  }) async {
    final gave = await MealOffer.db.findFirstRow(
      session,
      where: (t) =>
          t.giverId.equals(giverId) &
          t.day.equals(day) &
          t.mealType.equals(type) &
          t.status.notEquals(MealOfferState.withdrawn),
      transaction: tx,
    );
    if (gave != null) throw RuleFailure.forbidden(alreadyGave(type));
    final trade = await _trades.liveOf(
      session,
      tx,
      ownerId: giverId,
      type: type,
      day: day,
      at: at,
    );
    if (trade != null && trade.id != exceptTradeId) {
      throw RuleFailure.forbidden(tradeIsUp(type));
    }
  }

  /// Refuses, while the one-claim rule is on, when [receiverId] already holds another meal of [offer]'s college,
  /// day and meal. [offer] is the row they are about to hold, already saved in [tx]. Called under their lock.
  Future<void> checkCanReceive(
    Session session,
    Transaction tx,
    int receiverId,
    MealOffer offer,
    DateTime at,
  ) async {
    if (!await _oneClaim.isOn(session)) return; // RULE: one claim
    await _oneClaim.check(
      session,
      tx,
      claimerId: receiverId,
      offer: offer,
      now: at,
    );
  }

  /// True while the one-claim rule is switched on.
  Future<bool> oneClaimIsOn(Session session) =>
      _oneClaim.isOn(session); // RULE: one claim

  /// Makes the trade and ask writes of one college's [type] meal of [day] take turns for the rest of [tx], so two
  /// posts that fit each other cannot both miss the other, and two taps on one post cannot both win. Always the
  /// first lock such a write takes. Two-number advisory lock 4117207.
  Future<void> lockMealTime(
    Session session,
    Transaction tx, {
    required int collegeId,
    required String day,
    required MealType type,
  }) {
    final dayNumber = int.parse(day.replaceAll('-', ''));
    final key = (collegeId * 100000000 + dayNumber) * 2 + type.index;
    return session.db.unsafeExecute(
      'SELECT pg_advisory_xact_lock(4117207, '
      '(@key::bigint % 2147483647)::int)',
      parameters: QueryParameters.named({'key': key}),
      transaction: tx,
    );
  }

  /// [lockStudent] for every one of [studentIds], in ascending order.
  Future<void> lockStudents(
    Session session,
    Transaction tx,
    Iterable<int> studentIds,
  ) async {
    for (final id in studentIds.toSet().toList()..sort()) {
      await lockStudent(session, tx, id);
    }
  }

  /// Makes the meal writes of one student take turns for the rest of [tx]. The two-number form of the advisory
  /// lock: its numbers never meet the one-number locks, nor the other two-number ones (ratings: 4117202, match
  /// alerts: 4117203).
  Future<void> lockStudent(Session session, Transaction tx, int studentId) =>
      session.db.unsafeExecute(
        'SELECT pg_advisory_xact_lock(4117204, '
        '(@student::bigint % 2147483647)::int)',
        parameters: QueryParameters.named({'student': studentId}),
        transaction: tx,
      );

  /// Locks the offer [offerId] for the rest of [tx] and returns it. One that does not exist, or is of another
  /// college than [caller]'s, reads "no longer on LCM".
  Future<MealOffer> lockOffer(
    Session session,
    Transaction tx,
    Student caller,
    int offerId,
  ) async {
    final offer = await MealOffer.db.findById(
      session,
      offerId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (offer == null || offer.collegeId != caller.collegeId) {
      throw RuleFailure.forbidden(mealGone);
    }
    return offer;
  }

  /// [rows] as the student [viewerId] sees them at [now], in the same order.
  Future<List<MealOfferView>> viewsOf(
    Session session,
    List<MealOffer> rows, {
    required int viewerId,
    required DateTime now,
    Transaction? tx,
  }) async {
    final names = await _usernames(session, {
      for (final row in rows) ...[row.giverId, ?row.claimerId],
    }, tx: tx);
    return [for (final row in rows) _view(row, viewerId, now, names)];
  }

  /// The meals [ids] as the student [viewerId] sees them now, by id; the ones that are gone are left out. The
  /// bell's list reads it for the meal notices.
  Future<Map<int, MealOfferView>> viewsById(
    Session session,
    Set<int> ids, {
    required int viewerId,
  }) async {
    if (ids.isEmpty) return const {};
    final rows = await MealOffer.db.find(
      session,
      where: (t) => t.id.inSet(ids),
    );
    final views = await viewsOf(session, rows, viewerId: viewerId, now: now());
    return {for (final view in views) view.id: view};
  }

  Future<Map<int, String>> usernames(
    Session session,
    Set<int> ids, {
    Transaction? tx,
  }) => _usernames(session, ids, tx: tx);

  Future<Map<int, String>> _usernames(
    Session session,
    Set<int> ids, {
    Transaction? tx,
  }) async => {
    for (final student in (await _accounts.studentsById(
      session,
      ids,
      tx: tx,
    )).values)
      student.id!: student.username,
  };

  /// What the student [viewerId] is told about [offer] at [now]: who claimed it, when, and the chat between the
  /// two only when they are its giver or the student who claimed it.
  MealOfferView view(
    MealOffer offer,
    int viewerId,
    DateTime now,
    Map<int, String> names,
  ) => _view(offer, viewerId, now, names);

  MealOfferView _view(
    MealOffer offer,
    int viewerId,
    DateTime now,
    Map<int, String> names,
  ) {
    final party = viewerId == offer.giverId || viewerId == offer.claimerId;
    final claimerId = party ? offer.claimerId : null;
    return MealOfferView(
      id: offer.id!,
      type: offer.mealType,
      day: offer.day,
      giverId: offer.giverId,
      giverUsername: names[offer.giverId] ?? '',
      postedAt: offer.createdAt,
      releaseAt: offer.releaseAt,
      state: mealStateAt(offer, now),
      claimerId: claimerId,
      claimerUsername: claimerId == null ? null : names[claimerId],
      claimedAt: party ? offer.claimedAt : null,
      conversationId: party ? offer.conversationId : null,
      dishId: offer.dishId,
      dishName: offer.dishName,
      pairedOfferId: party ? offer.pairedOfferId : null,
    );
  }

  /// A time as SQL text in UTC with no zone, matching how Serverpod stores timestamps; cast with ::timestamp.
  static String sqlTime(DateTime at) =>
      at.toUtc().toIso8601String().replaceFirst('Z', '');
}
