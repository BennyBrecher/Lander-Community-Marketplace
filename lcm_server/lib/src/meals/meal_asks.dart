// ASKING FOR A MEAL: a student with no meal posts an ask for today's lunch or dinner, "Any dish" or one dish of
// today's menu, with an optional short note. One live ask per student per meal time; it ends at that meal's
// release time, and its owner may delete it. Another student answers it with "Give my meal": that gives the
// meal straight to the asker, who holds it at once (an ordinary meal_offer row, created already claimed), gets
// the notice and the pass, and the ask closes. Every give and claim rule applies to that give.
//
// The ask also closes whenever the asker gets a meal of that meal time by any other route (a claim, a trade
// pair: [closeFor]). When any student gives a meal the ordinary way, every student with a live ask it fits is
// told once (meal_alerts.dart).
//
// An ask is a meal thing, never a Looking For post: nothing that reads requests can pick one up.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../messaging/messaging_service.dart';
import '../notifications/notifications_service.dart';
import '../requests/requests_service.dart';
import '../shared/rule_failure.dart';
import 'college_time.dart';
import 'meal_menu_service.dart';
import 'meal_words.dart';
import 'meals_service.dart';

/// Where [ask] stands at [now]: the clock decides "over", as for a given meal.
MealAskState askStateAt(MealAsk ask, DateTime now) {
  if (ask.status != MealAskState.open) return ask.status;
  return now.isBefore(ask.releaseAt) ? MealAskState.open : MealAskState.over;
}

class MealAsks {
  const MealAsks();

  static const _meals = MealsService();
  static const _menu = MealMenuService();
  static const _requests = RequestsService();
  static const _messaging = MessagingService();
  static const _notifications = NotificationsService();
  static const _postOperation = 'postMealAsk';
  static const _giveOperation = 'giveMealToAsk';

  /// [asker] asks for their [type] meal of today, for [dishId] (one dish of today's menu) or any dish (null),
  /// with an optional [note]. Refused, in plain words: the meal is not served today or is already free, they
  /// already have a live ask for it, they hold one already (while the one-claim rule is on), they have a trade
  /// up for it. A retry with the same request ID returns the first answer.
  Future<MealAskResult> post(
    Session session,
    Student asker,
    MealType type,
    String requestId, {
    int? dishId,
    String? note,
  }) async {
    _requests.checkRequestId(requestId);
    _meals.studentsOnly(asker);
    final cleanNote = _cleanNote(note);
    try {
      return await session.db.transaction((tx) async {
        final at = MealsService.now();
        final wall = collegeWall(at);
        await _meals.lockMealTime(
          session,
          tx,
          collegeId: asker.collegeId,
          day: wall.dayText,
          type: type,
        );
        await _meals.lockStudent(session, tx, asker.id!);
        final stored = await _requests.find(
          session,
          tx,
          studentId: asker.id!,
          operation: _postOperation,
          requestId: requestId,
        );
        if (stored != null) return MealAskResult.fromJson(stored);

        final period = await _meals.openPeriod(session, type, wall, at);
        final live = await MealAsk.db.findFirstRow(
          session,
          where: (t) =>
              t.askerId.equals(asker.id!) &
              t.day.equals(wall.dayText) &
              t.mealType.equals(type) &
              t.status.equals(MealAskState.open),
          transaction: tx,
        );
        if (live != null) throw RuleFailure.forbidden(alreadyAsked(type));
        if (await _holds(session, tx, asker.id!, type, wall.dayText, at)) {
          throw RuleFailure.forbidden(askWhileHolding(type));
        }
        final trade = await MealTrade.db.findFirstRow(
          session,
          where: (t) =>
              t.ownerId.equals(asker.id!) &
              t.day.equals(wall.dayText) &
              t.mealType.equals(type) &
              t.status.inSet({MealTradeState.open, MealTradeState.paired}),
          transaction: tx,
        );
        if (trade != null) throw RuleFailure.forbidden(tradeIsUp(type));
        final dish = dishId == null
            ? null
            : await _menu.onTodaysMenu(
                session,
                tx,
                collegeId: asker.collegeId,
                type: type,
                dishId: dishId,
                wall: wall,
                field: 'dishId',
              );
        final ask = await MealAsk.db.insertRow(
          session,
          MealAsk(
            collegeId: asker.collegeId,
            askerId: asker.id!,
            mealType: type,
            day: wall.dayText,
            releaseAt: period.releaseAt,
            dishId: dish?.id,
            dishName: dish?.name,
            note: cleanNote,
            status: MealAskState.open,
            createdAt: at,
          ),
          transaction: tx,
        );
        final result = MealAskResult(
          outcome: successOutcome(),
          now: at,
          ask: view(ask, asker.id!, at, {asker.id!: asker.username}),
        );
        await _requests.store(
          session,
          tx,
          studentId: asker.id!,
          operation: _postOperation,
          requestId: requestId,
          result: result.toJson(),
        );
        return result;
      });
    } on DatabaseException {
      final stored = await _requests.findCommitted(
        session,
        studentId: asker.id!,
        operation: _postOperation,
        requestId: requestId,
      );
      if (stored != null) return MealAskResult.fromJson(stored);
      rethrow;
    }
  }

  /// [asker] deletes their ask [askId]. Only its owner may, only while it is up. Deleting one already deleted
  /// answers with it again.
  Future<MealAskResult> delete(
    Session session,
    Student asker,
    int askId,
  ) async {
    _meals.studentsOnly(asker);
    return session.db.transaction((tx) async {
      final first = await _find(session, tx, asker, askId);
      await _meals.lockMealTime(
        session,
        tx,
        collegeId: first.collegeId,
        day: first.day,
        type: first.mealType,
      );
      await _meals.lockStudent(session, tx, asker.id!);
      final ask = await _lock(session, tx, asker, askId);
      final at = MealsService.now();
      if (ask.askerId != asker.id) {
        throw RuleFailure.forbidden(onlyAskerDeletes);
      }
      if (ask.status == MealAskState.deleted) {
        return MealAskResult(
          outcome: successOutcome(),
          now: at,
          ask: view(ask, asker.id!, at, {asker.id!: asker.username}),
        );
      }
      if (askStateAt(ask, at) != MealAskState.open) {
        throw RuleFailure.forbidden(askNoLongerOpen);
      }
      final saved = await MealAsk.db.updateRow(
        session,
        ask.copyWith(status: MealAskState.deleted, closedAt: at),
        columns: (t) => [t.status, t.closedAt],
        transaction: tx,
      );
      return MealAskResult(
        outcome: successOutcome(),
        now: at,
        ask: view(saved, asker.id!, at, {asker.id!: asker.username}),
      );
    });
  }

  /// [giver] gives their meal straight to the ask [askId]: in one transaction the meal is saved already claimed
  /// by the asker (with the dish the ask named, or [dishId] of today's menu, or none, when the ask said "Any
  /// dish"), LCM writes its status line into the two students' chat, the asker is told, and the ask closes.
  /// Refused, in plain words: their own ask, an ask no longer up (someone was faster, deleted, over), the meal
  /// is already free, the giver already gave that meal today or has a trade up for it, and, while the one-claim
  /// rule is on, the asker already holds one. A retry with the same request ID returns the first answer.
  Future<MealOfferResult> give(
    Session session,
    Student giver,
    int askId,
    String requestId, {
    int? dishId,
  }) async {
    _requests.checkRequestId(requestId);
    _meals.studentsOnly(giver);
    final ({MealOfferResult result, StatusLine? line, Notification? note})
    saved;
    try {
      saved = await session.db.transaction((tx) async {
        final first = await _find(session, tx, giver, askId);
        await _meals.lockMealTime(
          session,
          tx,
          collegeId: first.collegeId,
          day: first.day,
          type: first.mealType,
        );
        await _meals.lockStudents(session, tx, [giver.id!, first.askerId]);
        final stored = await _requests.find(
          session,
          tx,
          studentId: giver.id!,
          operation: _giveOperation,
          requestId: requestId,
        );
        if (stored != null) {
          return (
            result: MealOfferResult.fromJson(stored),
            line: null,
            note: null,
          );
        }
        final ask = await _lock(session, tx, giver, askId);
        final at = MealsService.now();
        if (ask.askerId == giver.id) {
          throw RuleFailure.forbidden(askIsYourOwn);
        }
        switch (askStateAt(ask, at)) {
          case MealAskState.open:
            break;
          case MealAskState.got_meal:
            throw RuleFailure.forbidden(askAlreadyAnswered);
          case MealAskState.over:
            throw RuleFailure.forbidden(
              mealAlreadyFree(ask.mealType, ask.releaseAt),
            );
          case MealAskState.deleted:
            throw RuleFailure.forbidden(askNoLongerOpen);
        }
        final wall = collegeWall(at);
        await _meals.checkCanGive(
          session,
          tx,
          giver.id!,
          ask.mealType,
          ask.day,
          at,
        );
        // A named dish is given as that dish; "Any dish" takes the giver's word, or none.
        final askedDish = ask.dishId;
        final dish = askedDish != null
            ? null
            : dishId == null
            ? null
            : await _menu.onTodaysMenu(
                session,
                tx,
                collegeId: ask.collegeId,
                type: ask.mealType,
                dishId: dishId,
                wall: wall,
                field: 'dishId',
              );
        final names = await _meals.usernames(session, {
          giver.id!,
          ask.askerId,
        }, tx: tx);
        final asker = names[ask.askerId] ?? '';
        var offer = await MealOffer.db.insertRow(
          session,
          MealOffer(
            collegeId: ask.collegeId,
            giverId: giver.id!,
            mealType: ask.mealType,
            day: ask.day,
            releaseAt: ask.releaseAt,
            status: MealOfferState.claimed,
            claimerId: ask.askerId,
            claimedAt: at,
            createdAt: at,
            dishId: askedDish ?? dish?.id,
            dishName: askedDish != null ? ask.dishName : dish?.name,
            askId: ask.id,
          ),
          transaction: tx,
        );
        await _meals.checkCanReceive(session, tx, ask.askerId, offer, at);
        final line = await _messaging.statusLineLocked(
          session,
          tx,
          contextKind: ConversationContextKind.meal,
          contextId: offer.id!,
          collegeId: offer.collegeId,
          ownerId: giver.id!,
          otherId: ask.askerId,
          causedById: giver.id!,
          body: claimedLine(
            giver: giver.username,
            receiver: asker,
            type: offer.mealType,
            dayText: offer.day,
            claimedAt: at,
            dish: offer.dishName,
          ),
          at: at,
        );
        offer = await MealOffer.db.updateRow(
          session,
          offer.copyWith(conversationId: line.conversationId),
          columns: (t) => [t.conversationId],
          transaction: tx,
        );
        await closeFor(session, tx, studentId: ask.askerId, offer: offer);
        final note = await _notifications.addInTransaction(
          session,
          tx,
          recipientId: ask.askerId,
          actorId: giver.id,
          kind: NotificationKind.meal_given_to_you,
          subjectKind: NotificationSubjectKind.meal,
          subjectId: offer.id!,
        );
        final result = MealOfferResult(
          outcome: successOutcome(),
          now: at,
          offer: _meals.view(offer, giver.id!, at, names),
        );
        await _requests.store(
          session,
          tx,
          studentId: giver.id!,
          operation: _giveOperation,
          requestId: requestId,
          result: result.toJson(),
        );
        return (result: result, line: line, note: note);
      });
    } on DatabaseException {
      final stored = await _requests.findCommitted(
        session,
        studentId: giver.id!,
        operation: _giveOperation,
        requestId: requestId,
      );
      if (stored != null) return MealOfferResult.fromJson(stored);
      rethrow;
    }
    final line = saved.line;
    if (line != null) await _messaging.publishStatusLine(session, line);
    final note = saved.note;
    if (note != null) await _notifications.queuePushIfWanted(session, note);
    return saved.result;
  }

  /// [studentId] now holds [offer]: their open ask for that college, day and meal closes, naming the meal.
  /// Inside the transaction [tx] that gave them the meal.
  Future<void> closeFor(
    Session session,
    Transaction tx, {
    required int studentId,
    required MealOffer offer,
  }) async {
    await session.db.unsafeExecute(
      "UPDATE meal_ask SET status = 'got_meal', offer_id = @offer, "
      'closed_at = @now::timestamp '
      "WHERE asker_id = @student AND status = 'open' AND college_id = @college "
      'AND day = @day AND meal_type = @type',
      parameters: QueryParameters.named({
        'offer': offer.id,
        'now': MealsService.sqlTime(MealsService.now()),
        'student': studentId,
        'college': offer.collegeId,
        'day': offer.day,
        'type': offer.mealType.name,
      }),
      transaction: tx,
    );
  }

  /// The students whose live ask [offer] fits: same college, day and meal, and "Any dish" or the offer's own dish.
  /// Never its giver. meal_alerts.dart tells them.
  Future<Set<int>> fittingAskers(
    Session session,
    Transaction tx,
    MealOffer offer,
  ) async {
    final rows = await MealAsk.db.find(
      session,
      where: (t) =>
          t.collegeId.equals(offer.collegeId) &
          t.day.equals(offer.day) &
          t.mealType.equals(offer.mealType) &
          t.status.equals(MealAskState.open) &
          (t.releaseAt > MealsService.now()) &
          t.askerId.notEquals(offer.giverId),
      transaction: tx,
    );
    return {
      for (final ask in rows)
        if (ask.dishId == null || ask.dishId == offer.dishId) ask.askerId,
    };
  }

  /// Every ask of [collegeId]'s [day] as [viewerId] sees it at [now], oldest first.
  Future<List<MealAskView>> viewsOfDay(
    Session session, {
    required int collegeId,
    required String day,
    required int viewerId,
    required DateTime now,
  }) async {
    final rows = await MealAsk.db.find(
      session,
      where: (t) => t.collegeId.equals(collegeId) & t.day.equals(day),
      orderByList: (t) => [t.createdAt.asc(), t.id.asc()],
    );
    final names = await _meals.usernames(session, {
      for (final r in rows) r.askerId,
    });
    return [for (final r in rows) view(r, viewerId, now, names)];
  }

  MealAskView view(
    MealAsk ask,
    int viewerId,
    DateTime now,
    Map<int, String> names,
  ) => MealAskView(
    id: ask.id!,
    type: ask.mealType,
    day: ask.day,
    askerId: ask.askerId,
    askerUsername: names[ask.askerId] ?? '',
    dishId: ask.dishId,
    dishName: ask.dishName,
    note: ask.note,
    postedAt: ask.createdAt,
    releaseAt: ask.releaseAt,
    state: askStateAt(ask, now),
    offerId: viewerId == ask.askerId ? ask.offerId : null,
  );

  // ---------------------------------------------------------------------------------------------------------

  /// True when [studentId] holds a claimed meal of [type] on [day] whose release time is still ahead, while the
  /// one-claim rule is on (with it off, a student may hold any number, so asking for another is fine).
  Future<bool> _holds(
    Session session,
    Transaction tx,
    int studentId,
    MealType type,
    String day,
    DateTime at,
  ) async {
    final held = await MealOffer.db.findFirstRow(
      session,
      where: (t) =>
          t.claimerId.equals(studentId) &
          t.day.equals(day) &
          t.mealType.equals(type) &
          t.status.equals(MealOfferState.claimed) &
          (t.releaseAt > at),
      transaction: tx,
    );
    if (held == null) return false;
    return _meals.oneClaimIsOn(session);
  }

  Future<MealAsk> _find(
    Session session,
    Transaction tx,
    Student caller,
    int askId,
  ) async {
    final ask = await MealAsk.db.findById(session, askId, transaction: tx);
    if (ask == null || ask.collegeId != caller.collegeId) {
      throw RuleFailure.forbidden(askGone);
    }
    return ask;
  }

  Future<MealAsk> _lock(
    Session session,
    Transaction tx,
    Student caller,
    int askId,
  ) async {
    final ask = await MealAsk.db.findById(
      session,
      askId,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    if (ask == null || ask.collegeId != caller.collegeId) {
      throw RuleFailure.forbidden(askGone);
    }
    return ask;
  }

  static String? _cleanNote(String? note) {
    final clean = note?.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean == null || clean.isEmpty) return null;
    if (clean.length > maxAskNoteLength) {
      throw RuleFailure.invalid('note', askNoteTooLong);
    }
    return clean;
  }
}
