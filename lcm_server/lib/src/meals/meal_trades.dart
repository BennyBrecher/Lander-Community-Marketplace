// TRADING A MEAL: a student who has a meal but wants another dish posts a trade for today's lunch or dinner: "I
// have" (one dish of today's menu, required) and "I want" (one other dish, or "Anything else"). Same meal, same
// day only. One live trade post per student per meal time, and not while they gave that meal. It ends at the
// release time; its owner may delete it while it is unpaired.
//
// PAIRING, by LCM: when a trade is posted, the oldest live post of the same college, day and meal that fits it
// both ways is paired with it at once. By a tap: any other student may tap "Trade" on a live post; first tap wins.
// A pair is two ordinary meal_offer rows given to each other in one step, each already claimed by the other side
// and naming its partner (paired_offer_id), so the pass, the chat line and the one-claim rule work unchanged.
// Each side gets a notice and the pass. Either side may cancel the pair until the release time: both meals go
// back to their owners, the other side is told, the other side's post (if it was a post) goes back up, and the
// canceller's post is gone.
//
// A post ends in exactly three ways: it is paired or taken, its owner deletes it, or its release time passes.
//
// Locks: the meal-time lock, then every student lock the write needs, taken at once in ascending order and never
// one more later, then rows (meals_service.dart, top of the file).
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../messaging/messaging_service.dart';
import '../notifications/notifications_service.dart';
import '../requests/requests_service.dart';
import '../shared/rule_failure.dart';
import 'college_time.dart';
import 'meal_asks.dart';
import 'meal_menu_service.dart';
import 'meal_words.dart';
import 'meals_service.dart';
import 'rule_one_claim.dart';

/// Where [trade] stands at [now]. An open post is over once its release time has come.
MealTradeState tradeStateAt(MealTrade trade, DateTime now) {
  if (trade.status != MealTradeState.open) return trade.status;
  if (!now.isBefore(trade.releaseAt)) return MealTradeState.over;
  return MealTradeState.open;
}

/// True when two posts fit each other both ways: what each has is what the other wants, or the other wants
/// anything else and the dishes differ.
bool tradesFit(MealTrade a, MealTrade b) =>
    _gives(a, b) && _gives(b, a) && a.haveDishId != b.haveDishId;

/// What [from] has is what [to] wants (or [to] wants anything else).
bool _gives(MealTrade from, MealTrade to) {
  final want = to.wantDishId;
  return want == null
      ? from.haveDishId != to.haveDishId
      : from.haveDishId == want;
}

/// What one write saved and what to announce once it is committed.
typedef _Saved<R> = ({
  R result,
  List<StatusLine> lines,
  List<Notification> notes,
});

class MealTrades {
  const MealTrades();

  static const _meals = MealsService();
  static const _menu = MealMenuService();
  static const _asks = MealAsks();
  static const _requests = RequestsService();
  static const _messaging = MessagingService();
  static const _notifications = NotificationsService();
  static const _postOperation = 'postMealTrade';
  static const _takeOperation = 'takeMealTrade';

  // ---------------------------------------------------------------------------------------------------------
  // Posting, and pairing with the oldest post that fits
  // ---------------------------------------------------------------------------------------------------------

  /// [owner] posts a trade for their [type] meal of today: [haveDishId] (today's menu, required) for
  /// [wantDishId] (another dish of today's menu) or anything else (null). LCM pairs it at once with the
  /// oldest live post that fits.
  /// Refused, in plain words: the meal is not served today or already free, they already have a trade up for it,
  /// they already gave it, a dish not on today's menu, the same dish twice. A retry with the same request ID
  /// returns the first answer.
  Future<MealTradeResult> post(
    Session session,
    Student owner,
    MealType type,
    int haveDishId,
    String requestId, {
    int? wantDishId,
  }) async {
    _requests.checkRequestId(requestId);
    _meals.studentsOnly(owner);
    final _Saved<MealTradeResult> saved;
    try {
      saved = await session.db.transaction((tx) async {
        final at = MealsService.now();
        final wall = collegeWall(at);
        await _meals.lockMealTime(
          session,
          tx,
          collegeId: owner.collegeId,
          day: wall.dayText,
          type: type,
        );
        final period = await _meals.openPeriod(session, type, wall, at);
        final have = await _menu.onTodaysMenu(
          session,
          tx,
          collegeId: owner.collegeId,
          type: type,
          dishId: haveDishId,
          wall: wall,
          field: 'haveDishId',
        );
        final want = wantDishId == null
            ? null
            : await _menu.onTodaysMenu(
                session,
                tx,
                collegeId: owner.collegeId,
                type: type,
                dishId: wantDishId,
                wall: wall,
                field: 'wantDishId',
              );
        if (want != null && want.id == have.id) {
          throw RuleFailure.invalid('wantDishId', wantSameAsHave);
        }
        final draft = MealTrade(
          collegeId: owner.collegeId,
          ownerId: owner.id!,
          mealType: type,
          day: wall.dayText,
          releaseAt: period.releaseAt,
          haveDishId: have.id!,
          haveDishName: have.name,
          wantDishId: want?.id,
          wantDishName: want?.name,
          status: MealTradeState.open,
          createdAt: at,
        );
        // Under the meal-time lock no other post of this meal can change, so the list read here is the list.
        final candidates = [
          for (final other in await _openPosts(
            session,
            tx,
            collegeId: owner.collegeId,
            day: wall.dayText,
            type: type,
            at: at,
          ))
            if (other.ownerId != owner.id && tradesFit(draft, other)) other,
        ];
        // Every student this post may pair with is locked now, with the poster, all in ascending order: student
        // locks are never taken out of that order, so two pairings (this meal and another meal of the same two
        // students, say) can never wait for each other. The candidates were picked without their owners' locks;
        // each one's post and one-claim state is read again below, under the locks, before it is paired.
        await _meals.lockStudents(session, tx, [
          owner.id!,
          for (final candidate in candidates) candidate.ownerId,
        ]);
        final stored = await _requests.find(
          session,
          tx,
          studentId: owner.id!,
          operation: _postOperation,
          requestId: requestId,
        );
        if (stored != null) {
          return (
            result: MealTradeResult.fromJson(stored),
            lines: <StatusLine>[],
            notes: <Notification>[],
          );
        }
        if (await liveOf(
              session,
              tx,
              ownerId: owner.id!,
              type: type,
              day: wall.dayText,
              at: at,
            ) !=
            null) {
          throw RuleFailure.forbidden(alreadyTrading(type));
        }
        await _meals.checkCanGive(
          session,
          tx,
          owner.id!,
          type,
          wall.dayText,
          at,
        );
        var mine = await MealTrade.db.insertRow(
          session,
          draft,
          transaction: tx,
        );

        _Pair? pair;
        for (final candidate in candidates) {
          final other = await MealTrade.db.findById(
            session,
            candidate.id!,
            transaction: tx,
            lockMode: LockMode.forUpdate,
          );
          if (other == null ||
              tradeStateAt(other, at) != MealTradeState.open ||
              !tradesFit(mine, other)) {
            continue;
          }
          if (!await _canReceive(session, tx, owner.id!, mine, at)) break;
          if (!await _canReceive(session, tx, other.ownerId, other, at)) {
            continue;
          }
          // The older post gives first: its owner's meal is the chat's subject.
          pair = await _pair(
            session,
            tx,
            post: other,
            otherPost: mine,
            otherId: owner.id!,
            otherDishId: mine.haveDishId,
            otherDishName: mine.haveDishName,
            at: at,
          );
          mine = pair.otherPost!;
          break;
        }
        final names = await _meals.usernames(session, {
          owner.id!,
          ?mine.partnerId,
        }, tx: tx);
        final result = MealTradeResult(
          outcome: successOutcome(),
          now: at,
          trade: view(mine, owner.id!, at, names),
          received: pair == null
              ? null
              : _meals.view(pair.otherGets, owner.id!, at, names),
          given: pair == null
              ? null
              : _meals.view(pair.otherGives, owner.id!, at, names),
        );
        await _requests.store(
          session,
          tx,
          studentId: owner.id!,
          operation: _postOperation,
          requestId: requestId,
          result: result.toJson(),
        );
        return (
          result: result,
          lines: [?pair?.line],
          notes: pair?.notes ?? <Notification>[],
        );
      });
    } on DatabaseException {
      final stored = await _requests.findCommitted(
        session,
        studentId: owner.id!,
        operation: _postOperation,
        requestId: requestId,
      );
      if (stored != null) return MealTradeResult.fromJson(stored);
      rethrow;
    }
    return _announce(session, saved);
  }

  /// [owner] deletes their trade post [tradeId]. Only its owner may, and only while it is up and unpaired (a
  /// paired one is cancelled from the pass). Deleting one already deleted answers with it again.
  Future<MealTradeResult> delete(
    Session session,
    Student owner,
    int tradeId,
  ) async {
    _meals.studentsOnly(owner);
    return session.db.transaction((tx) async {
      final first = await _find(session, tx, owner, tradeId);
      await _meals.lockMealTime(
        session,
        tx,
        collegeId: first.collegeId,
        day: first.day,
        type: first.mealType,
      );
      await _meals.lockStudent(session, tx, owner.id!);
      final trade = await _lock(session, tx, owner, tradeId);
      final at = MealsService.now();
      if (trade.ownerId != owner.id) {
        throw RuleFailure.forbidden(onlyOwnerDeletesTrade);
      }
      final names = {owner.id!: owner.username};
      switch (tradeStateAt(trade, at)) {
        case MealTradeState.open:
          break;
        case MealTradeState.deleted:
          return MealTradeResult(
            outcome: successOutcome(),
            now: at,
            trade: view(trade, owner.id!, at, names),
          );
        case MealTradeState.paired:
          throw RuleFailure.forbidden(tradePairedNoDelete);
        case MealTradeState.over:
          throw RuleFailure.forbidden(tradeNoLongerUp);
      }
      final saved = await MealTrade.db.updateRow(
        session,
        trade.copyWith(status: MealTradeState.deleted, closedAt: at),
        columns: (t) => [t.status, t.closedAt],
        transaction: tx,
      );
      return MealTradeResult(
        outcome: successOutcome(),
        now: at,
        trade: view(saved, owner.id!, at, names),
      );
    });
  }

  // ---------------------------------------------------------------------------------------------------------
  // "Trade": another student takes a live post
  // ---------------------------------------------------------------------------------------------------------

  /// [taker] taps "Trade" on the post [tradeId]. When the post wants one dish, the taker gives that dish
  /// ([haveDishId] may be left out, or must name it); when it wants anything else, [haveDishId] is what the taker
  /// has (today's menu, not the post's own dish). First tap wins. Refused, in plain words: their own post, a post
  /// no longer up (someone was faster, deleted, over), the taker already gave that meal or has a
  /// trade up for it, and, while the one-claim rule is on, the taker already holds one. A retry with the same
  /// request ID returns the first answer.
  Future<MealTradeResult> take(
    Session session,
    Student taker,
    int tradeId,
    String requestId, {
    int? haveDishId,
  }) async {
    _requests.checkRequestId(requestId);
    _meals.studentsOnly(taker);
    final _Saved<MealTradeResult> saved;
    try {
      saved = await session.db.transaction((tx) async {
        final first = await _find(session, tx, taker, tradeId);
        await _meals.lockMealTime(
          session,
          tx,
          collegeId: first.collegeId,
          day: first.day,
          type: first.mealType,
        );
        await _meals.lockStudents(session, tx, [taker.id!, first.ownerId]);
        final stored = await _requests.find(
          session,
          tx,
          studentId: taker.id!,
          operation: _takeOperation,
          requestId: requestId,
        );
        if (stored != null) {
          return (
            result: MealTradeResult.fromJson(stored),
            lines: <StatusLine>[],
            notes: <Notification>[],
          );
        }
        final trade = await _lock(session, tx, taker, tradeId);
        final at = MealsService.now();
        if (trade.ownerId == taker.id) {
          throw RuleFailure.forbidden(tradeIsYourOwn);
        }
        switch (tradeStateAt(trade, at)) {
          case MealTradeState.open:
            break;
          case MealTradeState.paired:
            throw RuleFailure.forbidden(tradeAlreadyTaken);
          case MealTradeState.over:
            throw RuleFailure.forbidden(
              mealAlreadyFree(trade.mealType, trade.releaseAt),
            );
          case MealTradeState.deleted:
            throw RuleFailure.forbidden(tradeNoLongerUp);
        }
        final wall = collegeWall(at);
        final wantId = trade.wantDishId;
        final int dishId;
        final String dishName;
        if (wantId != null) {
          if (haveDishId != null && haveDishId != wantId) {
            throw RuleFailure.invalid(
              'haveDishId',
              'This trade is for ${trade.wantDishName}.',
            );
          }
          dishId = wantId;
          dishName = trade.wantDishName ?? '';
        } else {
          if (haveDishId == null) {
            throw RuleFailure.invalid('haveDishId', pickWhatYouHave);
          }
          final dish = await _menu.onTodaysMenu(
            session,
            tx,
            collegeId: trade.collegeId,
            type: trade.mealType,
            dishId: haveDishId,
            wall: wall,
            field: 'haveDishId',
          );
          if (dish.id == trade.haveDishId) {
            throw RuleFailure.invalid('haveDishId', takerSameDish);
          }
          dishId = dish.id!;
          dishName = dish.name;
        }
        await _meals.checkCanGive(
          session,
          tx,
          taker.id!,
          trade.mealType,
          trade.day,
          at,
        );
        if (!await _canReceive(session, tx, trade.ownerId, trade, at)) {
          throw RuleFailure.forbidden(tradeNoLongerUp);
        }
        if (!await _canReceive(session, tx, taker.id!, trade, at)) {
          throw RuleFailure.forbidden(alreadyHoldsOne(trade.mealType));
        }
        final pair = await _pair(
          session,
          tx,
          post: trade,
          otherPost: null,
          otherId: taker.id!,
          otherDishId: dishId,
          otherDishName: dishName,
          at: at,
        );
        final names = await _meals.usernames(session, {
          taker.id!,
          trade.ownerId,
        }, tx: tx);
        final result = MealTradeResult(
          outcome: successOutcome(),
          now: at,
          trade: view(pair.post, taker.id!, at, names),
          received: _meals.view(pair.otherGets, taker.id!, at, names),
          given: _meals.view(pair.otherGives, taker.id!, at, names),
        );
        await _requests.store(
          session,
          tx,
          studentId: taker.id!,
          operation: _takeOperation,
          requestId: requestId,
          result: result.toJson(),
        );
        return (
          result: result,
          lines: [pair.line],
          notes: pair.notes,
        );
      });
    } on DatabaseException {
      final stored = await _requests.findCommitted(
        session,
        studentId: taker.id!,
        operation: _takeOperation,
        requestId: requestId,
      );
      if (stored != null) return MealTradeResult.fromJson(stored);
      rethrow;
    }
    return _announce(session, saved);
  }

  // ---------------------------------------------------------------------------------------------------------
  // Cancelling a pair
  // ---------------------------------------------------------------------------------------------------------

  /// [student] cancels the trade that the meal [offerId] (either half of the pair) belongs to. Only its two
  /// sides may, until the release time. Both meals go back to their owners, LCM writes a line in their chat, the
  /// other side is told, the other side's post goes back up (if they had one)
  /// and the canceller's post is gone. Answers with the meal the canceller gave, now taken back.
  Future<MealOfferResult> cancel(
    Session session,
    Student student,
    int offerId,
  ) async {
    _meals.studentsOnly(student);
    final saved = await session.db.transaction((tx) async {
      final first = await MealOffer.db.findById(
        session,
        offerId,
        transaction: tx,
      );
      if (first == null || first.collegeId != student.collegeId) {
        throw RuleFailure.forbidden(mealGone);
      }
      final partnerId = first.pairedOfferId;
      if (partnerId == null) throw RuleFailure.forbidden(notATrade);
      final partnerFirst = await MealOffer.db.findById(
        session,
        partnerId,
        transaction: tx,
      );
      if (partnerFirst == null) throw RuleFailure.forbidden(mealGone);
      await _meals.lockMealTime(
        session,
        tx,
        collegeId: first.collegeId,
        day: first.day,
        type: first.mealType,
      );
      await _meals.lockStudents(session, tx, [
        first.giverId,
        partnerFirst.giverId,
      ]);
      final ids = [first.id!, partnerId]..sort();
      final locked = <int, MealOffer>{};
      for (final id in ids) {
        final row = await MealOffer.db.findById(
          session,
          id,
          transaction: tx,
          lockMode: LockMode.forUpdate,
        );
        if (row == null) throw RuleFailure.forbidden(mealGone);
        locked[id] = row;
      }
      final mineGiven = locked.values
          .where((o) => o.giverId == student.id)
          .firstOrNull;
      if (mineGiven == null) throw RuleFailure.forbidden(onlyTradersCancel);
      final theirsGiven = locked.values.firstWhere((o) => o.id != mineGiven.id);
      final at = MealsService.now();
      if (mineGiven.status == MealOfferState.withdrawn &&
          theirsGiven.status == MealOfferState.withdrawn) {
        throw RuleFailure.forbidden(tradeAlreadyCanceled);
      }
      if (!at.isBefore(mineGiven.releaseAt)) {
        throw RuleFailure.forbidden(mealAlreadyEnded(mineGiven.releaseAt));
      }
      final other = theirsGiven.giverId;
      final names = await _meals.usernames(session, {
        student.id!,
        other,
      }, tx: tx);
      // The chat of the pair is about its older meal (see [_pair]); the line goes there.
      final subject = locked[ids.first]!;
      final line = await _messaging.statusLineLocked(
        session,
        tx,
        contextKind: ConversationContextKind.meal,
        contextId: subject.id!,
        collegeId: subject.collegeId,
        ownerId: subject.giverId,
        otherId: subject.giverId == student.id ? other : student.id!,
        causedById: student.id!,
        body: tradeCanceledLine(
          who: student.username,
          type: subject.mealType,
          dayText: subject.day,
        ),
        at: at,
      );
      MealOffer? mineBack;
      for (final row in locked.values) {
        final back = await MealOffer.db.updateRow(
          session,
          row.copyWith(
            status: MealOfferState.withdrawn,
            claimerId: null,
            claimedAt: null,
            conversationId: null,
          ),
          columns: (t) => [
            t.status,
            t.claimerId,
            t.claimedAt,
            t.conversationId,
          ],
          transaction: tx,
        );
        if (back.id == mineGiven.id) mineBack = back;
      }
      final posts = await MealTrade.db.find(
        session,
        where: (t) => t.giveOfferId.inSet({mineGiven.id!, theirsGiven.id!}),
        transaction: tx,
        lockMode: LockMode.forUpdate,
      );
      for (final post in posts) {
        if (post.ownerId == student.id) {
          await MealTrade.db.updateRow(
            session,
            post.copyWith(status: MealTradeState.deleted, closedAt: at),
            columns: (t) => [t.status, t.closedAt],
            transaction: tx,
          );
        } else {
          await MealTrade.db.updateRow(
            session,
            post.copyWith(
              status: MealTradeState.open,
              partnerId: null,
              pairedTradeId: null,
              giveOfferId: null,
              getOfferId: null,
              pairedAt: null,
            ),
            columns: (t) => [
              t.status,
              t.partnerId,
              t.pairedTradeId,
              t.giveOfferId,
              t.getOfferId,
              t.pairedAt,
            ],
            transaction: tx,
          );
        }
      }
      // "<name> canceled your trade": about the meal the other side was getting.
      final note = await _notifications.addInTransaction(
        session,
        tx,
        recipientId: other,
        actorId: student.id,
        kind: NotificationKind.meal_trade_canceled,
        subjectKind: NotificationSubjectKind.meal,
        subjectId: mineGiven.id!,
      );
      return (
        result: MealOfferResult(
          outcome: successOutcome(),
          now: at,
          offer: _meals.view(mineBack!, student.id!, at, names),
        ),
        line: line,
        note: note,
      );
    });
    await _messaging.publishStatusLine(session, saved.line);
    await _notifications.queuePushIfWanted(session, saved.note);
    return saved.result;
  }

  // ---------------------------------------------------------------------------------------------------------
  // What the other meal files read
  // ---------------------------------------------------------------------------------------------------------

  /// [ownerId]'s live trade post of [type] on [day]: open or paired, its release time still ahead of [at].
  Future<MealTrade?> liveOf(
    Session session,
    Transaction tx, {
    required int ownerId,
    required MealType type,
    required String day,
    required DateTime at,
  }) => MealTrade.db.findFirstRow(
    session,
    where: (t) =>
        t.ownerId.equals(ownerId) &
        t.day.equals(day) &
        t.mealType.equals(type) &
        t.status.inSet({MealTradeState.open, MealTradeState.paired}) &
        (t.releaseAt > at),
    transaction: tx,
  );

  /// Every trade post of [collegeId]'s [day] as [viewerId] sees it at [now], oldest first.
  Future<List<MealTradeView>> viewsOfDay(
    Session session, {
    required int collegeId,
    required String day,
    required int viewerId,
    required DateTime now,
  }) async {
    final rows = await MealTrade.db.find(
      session,
      where: (t) => t.collegeId.equals(collegeId) & t.day.equals(day),
      orderByList: (t) => [t.createdAt.asc(), t.id.asc()],
    );
    final names = await _meals.usernames(session, {
      for (final r in rows) ...[r.ownerId, ?r.partnerId],
    });
    return [for (final r in rows) view(r, viewerId, now, names)];
  }

  MealTradeView view(
    MealTrade trade,
    int viewerId,
    DateTime now,
    Map<int, String> names,
  ) {
    final party = viewerId == trade.ownerId || viewerId == trade.partnerId;
    final partnerId = party ? trade.partnerId : null;
    return MealTradeView(
      id: trade.id!,
      type: trade.mealType,
      day: trade.day,
      ownerId: trade.ownerId,
      ownerUsername: names[trade.ownerId] ?? '',
      haveDishId: trade.haveDishId,
      haveDishName: trade.haveDishName,
      wantDishId: trade.wantDishId,
      wantDishName: trade.wantDishName,
      postedAt: trade.createdAt,
      releaseAt: trade.releaseAt,
      state: tradeStateAt(trade, now),
      partnerId: partnerId,
      partnerUsername: partnerId == null ? null : names[partnerId],
      giveOfferId: party ? trade.giveOfferId : null,
      getOfferId: party ? trade.getOfferId : null,
    );
  }

  // ---------------------------------------------------------------------------------------------------------

  /// The two meals of a pair, in [tx], under the meal-time lock and both students' locks: [post]'s owner gives
  /// their dish to [otherId], [otherId] gives [otherDishId] to [post]'s owner. Both meals are saved already
  /// claimed and name each other; LCM writes one line in the chat about [post]'s owner's meal; both sides are
  /// told; their asks for this meal close; the post (and [otherPost], when the other side posted too) is paired.
  Future<_Pair> _pair(
    Session session,
    Transaction tx, {
    required MealTrade post,
    required MealTrade? otherPost,
    required int otherId,
    required int otherDishId,
    required String otherDishName,
    required DateTime at,
  }) async {
    MealOffer meal({
      required int giver,
      required int receiver,
      required int dishId,
      required String dishName,
      int? tradeId,
    }) => MealOffer(
      collegeId: post.collegeId,
      giverId: giver,
      mealType: post.mealType,
      day: post.day,
      releaseAt: post.releaseAt,
      status: MealOfferState.claimed,
      claimerId: receiver,
      claimedAt: at,
      createdAt: at,
      dishId: dishId,
      dishName: dishName,
      tradeId: tradeId,
    );
    var ownerGives = await MealOffer.db.insertRow(
      session,
      meal(
        giver: post.ownerId,
        receiver: otherId,
        dishId: post.haveDishId,
        dishName: post.haveDishName,
        tradeId: post.id,
      ),
      transaction: tx,
    );
    var otherGives = await MealOffer.db.insertRow(
      session,
      meal(
        giver: otherId,
        receiver: post.ownerId,
        dishId: otherDishId,
        dishName: otherDishName,
        tradeId: otherPost?.id,
      ).copyWith(pairedOfferId: ownerGives.id),
      transaction: tx,
    );
    // The one-claim rule, as for any claim (checked before, so this only guards a change of the rule itself).
    await _meals.checkCanReceive(session, tx, otherId, ownerGives, at);
    await _meals.checkCanReceive(session, tx, post.ownerId, otherGives, at);
    final names = await _meals.usernames(session, {
      post.ownerId,
      otherId,
    }, tx: tx);
    final line = await _messaging.statusLineLocked(
      session,
      tx,
      contextKind: ConversationContextKind.meal,
      contextId: ownerGives.id!,
      collegeId: post.collegeId,
      ownerId: post.ownerId,
      otherId: otherId,
      causedById: otherId,
      body: tradedLine(
        first: names[post.ownerId] ?? '',
        firstDish: post.haveDishName,
        second: names[otherId] ?? '',
        secondDish: otherDishName,
        type: post.mealType,
        dayText: post.day,
        at: at,
      ),
      at: at,
    );
    ownerGives = await MealOffer.db.updateRow(
      session,
      ownerGives.copyWith(
        pairedOfferId: otherGives.id,
        conversationId: line.conversationId,
      ),
      columns: (t) => [t.pairedOfferId, t.conversationId],
      transaction: tx,
    );
    otherGives = await MealOffer.db.updateRow(
      session,
      otherGives.copyWith(conversationId: line.conversationId),
      columns: (t) => [t.conversationId],
      transaction: tx,
    );
    final pairedPost = await MealTrade.db.updateRow(
      session,
      post.copyWith(
        status: MealTradeState.paired,
        partnerId: otherId,
        pairedTradeId: otherPost?.id,
        giveOfferId: ownerGives.id,
        getOfferId: otherGives.id,
        pairedAt: at,
      ),
      columns: (t) => [
        t.status,
        t.partnerId,
        t.pairedTradeId,
        t.giveOfferId,
        t.getOfferId,
        t.pairedAt,
      ],
      transaction: tx,
    );
    final pairedOther = otherPost == null
        ? null
        : await MealTrade.db.updateRow(
            session,
            otherPost.copyWith(
              status: MealTradeState.paired,
              partnerId: post.ownerId,
              pairedTradeId: post.id,
              giveOfferId: otherGives.id,
              getOfferId: ownerGives.id,
              pairedAt: at,
            ),
            columns: (t) => [
              t.status,
              t.partnerId,
              t.pairedTradeId,
              t.giveOfferId,
              t.getOfferId,
              t.pairedAt,
            ],
            transaction: tx,
          );
    await _asks.closeFor(session, tx, studentId: otherId, offer: ownerGives);
    await _asks.closeFor(
      session,
      tx,
      studentId: post.ownerId,
      offer: otherGives,
    );
    // Each side is told, about the meal they now hold (its pass).
    final notes = [
      await _notifications.addInTransaction(
        session,
        tx,
        recipientId: post.ownerId,
        actorId: otherId,
        kind: NotificationKind.meal_trade_paired,
        subjectKind: NotificationSubjectKind.meal,
        subjectId: otherGives.id!,
      ),
      await _notifications.addInTransaction(
        session,
        tx,
        recipientId: otherId,
        actorId: post.ownerId,
        kind: NotificationKind.meal_trade_paired,
        subjectKind: NotificationSubjectKind.meal,
        subjectId: ownerGives.id!,
      ),
    ];
    return _Pair(
      post: pairedPost,
      otherPost: pairedOther,
      otherGets: ownerGives,
      otherGives: otherGives,
      line: line,
      notes: notes,
    );
  }

  /// True when [studentId] may receive a meal of [trade]'s college, day and meal: always while the one-claim rule
  /// is off; otherwise when they hold no other claimed meal of it whose release time is still ahead.
  Future<bool> _canReceive(
    Session session,
    Transaction tx,
    int studentId,
    MealTrade trade,
    DateTime at,
  ) async {
    if (!await _meals.oneClaimIsOn(session)) return true;
    final held = await MealOffer.db.findFirstRow(
      session,
      where: (t) =>
          t.claimerId.equals(studentId) &
          t.collegeId.equals(trade.collegeId) &
          t.day.equals(trade.day) &
          t.mealType.equals(trade.mealType) &
          t.status.equals(MealOfferState.claimed) &
          (t.releaseAt > at),
      transaction: tx,
    );
    return held == null;
  }

  /// The posts of one meal that are still up at [at], oldest first.
  Future<List<MealTrade>> _openPosts(
    Session session,
    Transaction tx, {
    required int collegeId,
    required String day,
    required MealType type,
    required DateTime at,
  }) async => [
    for (final row in await MealTrade.db.find(
      session,
      where: (t) =>
          t.collegeId.equals(collegeId) &
          t.day.equals(day) &
          t.mealType.equals(type) &
          t.status.equals(MealTradeState.open),
      orderByList: (t) => [t.createdAt.asc(), t.id.asc()],
      transaction: tx,
    ))
      if (tradeStateAt(row, at) == MealTradeState.open) row,
  ];

  Future<MealTrade> _find(
    Session session,
    Transaction tx,
    Student caller,
    int tradeId,
  ) async {
    final trade = await MealTrade.db.findById(
      session,
      tradeId,
      transaction: tx,
    );
    if (trade == null || trade.collegeId != caller.collegeId) {
      throw RuleFailure.forbidden(tradeGone);
    }
    return trade;
  }

  Future<MealTrade> _lock(
    Session session,
    Transaction tx,
    Student caller,
    int tradeId,
  ) async {
    final trade = await MealTrade.db.findById(
      session,
      tradeId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (trade == null || trade.collegeId != caller.collegeId) {
      throw RuleFailure.forbidden(tradeGone);
    }
    return trade;
  }

  /// Announces only what was committed: the lines to both students' streams, the pushes.
  Future<R> _announce<R>(Session session, _Saved<R> saved) async {
    for (final line in saved.lines) {
      await _messaging.publishStatusLine(session, line);
    }
    for (final note in saved.notes) {
      await _notifications.queuePushIfWanted(session, note);
    }
    return saved.result;
  }
}

/// One pair as [MealTrades._pair] saved it. "Other" is the second side: the student who tapped Trade, or the
/// owner of the newer post.
class _Pair {
  const _Pair({
    required this.post,
    required this.otherPost,
    required this.otherGets,
    required this.otherGives,
    required this.line,
    required this.notes,
  });

  final MealTrade post;
  final MealTrade? otherPost;
  final MealOffer otherGets;
  final MealOffer otherGives;
  final StatusLine line;
  final List<Notification> notes;
}
