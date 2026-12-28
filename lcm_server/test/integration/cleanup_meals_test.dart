// The hourly clean-up's step for old hefker meals (MealsService.sweepOld, export F, spec 3.5): a meal, an ask and
// a trade post go 30 days after their release time, with the notices about those meals; the chats LCM opened for
// them stay. A file of its own, because the step looks at every meal there is.
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/meals/meal_words.dart';
import 'package:lcm_server/src/meals/meals_service.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'cleanup_support.dart';
import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given hefker meals of many days',
    (sessionBuilder, endpoints) {
      const meals = MealsService();
      // One moment for the test and for the step, so "30 days past" is exact.
      final now = DateTime.utc(2026, 12, 28, 18);
      late Session session;
      late ChatTools chats;
      late TestStudent giver;
      late TestStudent claimer;
      late TestStudent other;

      setUpAll(() async {
        session = sessionBuilder.build();
        chats = ChatTools(endpoints, session);
        await lander(session);
        giver = await makeStudent(sessionBuilder);
        claimer = await makeStudent(sessionBuilder);
        other = await makeStudent(sessionBuilder);
      });
      setUp(() async {
        resetRateLimits();
        MealsService.clock = () => now;
        // Every test starts with no meal of an earlier one.
        await Notification.db.deleteWhere(
          session,
          where: (t) => t.subjectKind.equals(NotificationSubjectKind.meal),
        );
        for (final table in ['meal_offer', 'meal_ask', 'meal_trade']) {
          await session.db.unsafeExecute('DELETE FROM $table');
        }
      });
      tearDownAll(() => MealsService.clock = DateTime.now);

      DateTime past(Duration ago) => now.subtract(ago);

      /// A meal whose release time was [ago] before now. With [claimed], the claimer holds it.
      Future<MealOffer> mealReleased(
        Duration ago, {
        MealOfferState status = MealOfferState.over,
        bool claimed = false,
        TestStudent? by,
      }) => MealOffer.db.insertRow(
        session,
        MealOffer(
          collegeId: giver.row.collegeId,
          giverId: (by ?? giver).id,
          mealType: MealType.lunch,
          day: '2026-11-20',
          releaseAt: past(ago),
          status: status,
          claimerId: claimed ? claimer.id : null,
          claimedAt: claimed
              ? past(ago).subtract(const Duration(hours: 1))
              : null,
        ),
      );

      Future<MealAsk> askReleased(Duration ago) => MealAsk.db.insertRow(
        session,
        MealAsk(
          collegeId: giver.row.collegeId,
          askerId: other.id,
          mealType: MealType.lunch,
          day: '2026-11-20',
          releaseAt: past(ago),
          status: MealAskState.over,
        ),
      );

      Future<MealTrade> tradeReleased(Duration ago) => MealTrade.db.insertRow(
        session,
        MealTrade(
          collegeId: giver.row.collegeId,
          ownerId: other.id,
          mealType: MealType.lunch,
          day: '2026-11-20',
          releaseAt: past(ago),
          haveDishId: 1,
          haveDishName: 'Teriyaki Salmon',
          status: MealTradeState.over,
        ),
      );

      /// "A meal was just given" in [to]'s bell: a notice about the meal itself.
      Future<Notification> noticeAbout(MealOffer meal, TestStudent to) =>
          Notification.db.insertRow(
            session,
            Notification(
              recipientId: to.id,
              actorId: meal.giverId,
              kind: NotificationKind.meal_offered,
              subjectKind: NotificationSubjectKind.meal,
              subjectId: meal.id!,
            ),
          );

      /// The chat LCM opened between the giver and the claimer of [meal], with LCM's line, one message of the
      /// claimer's and the giver's "claimed" notice, which is about the chat.
      Future<int> chatAbout(MealOffer meal) async {
        final chat = await Conversation.db.insertRow(
          session,
          Conversation(
            collegeId: meal.collegeId,
            contextKind: ConversationContextKind.meal,
            contextId: meal.id!,
          ),
        );
        await ConversationParticipant.db.insert(session, [
          ConversationParticipant(
            conversationId: chat.id!,
            studentId: claimer.id,
          ),
          ConversationParticipant(
            conversationId: chat.id!,
            studentId: giver.id,
          ),
        ]);
        await Message.db.insertRow(
          session,
          Message(
            conversationId: chat.id!,
            senderId: claimer.id,
            body: 'Claimed the lunch.',
            kind: MessageKind.status,
          ),
        );
        await MealOffer.db.updateRow(
          session,
          meal.copyWith(conversationId: chat.id),
          columns: (t) => [t.conversationId],
        );
        await Notification.db.insertRow(
          session,
          Notification(
            recipientId: giver.id,
            actorId: claimer.id,
            kind: NotificationKind.meal_claimed,
            subjectKind: NotificationSubjectKind.conversation,
            subjectId: chat.id!,
          ),
        );
        final said = await chats.say(claimer, chat.id!, 'Thank you!');
        expect(said.outcome.code, OutcomeCode.success);
        return chat.id!;
      }

      Future<List<int>> ids(String table) async => [
        for (final row in await session.db.unsafeQuery(
          'SELECT id FROM $table ORDER BY id',
        ))
          row[0] as int,
      ];

      Future<List<int>> mealNotices() async => [
        for (final row in await Notification.db.find(
          session,
          where: (t) => t.subjectKind.equals(NotificationSubjectKind.meal),
          orderBy: (t) => t.id,
        ))
          row.id!,
      ];

      const thirtyOne = Duration(days: 31);
      const twentyNine = Duration(days: 29);

      test('FC23: when a meal is more than 30 days past its release time '
          'then it goes with its ask, its trade post and the notices about '
          'it, the chat LCM opened for it stays, and the menu is not '
          'touched', () async {
        final old = await mealReleased(
          thirtyOne,
          status: MealOfferState.claimed,
          claimed: true,
        );
        await askReleased(thirtyOne);
        await tradeReleased(thirtyOne);
        await noticeAbout(old, other);
        final chatId = await chatAbout(old);
        final messages = await chats.messageCount(chatId);
        final chatNotices = await chats.noticeCount(chatId);
        expect(chatNotices, greaterThanOrEqualTo(2));
        final menu = await MealDish.db.count(session);
        expect(menu, greaterThan(0));

        // One meal, one ask, one trade post.
        expect(await meals.sweepOld(session), 3);
        expect(await ids('meal_offer'), isEmpty);
        expect(await ids('meal_ask'), isEmpty);
        expect(await ids('meal_trade'), isEmpty);
        expect(await mealNotices(), isEmpty);
        expect(await MealDish.db.count(session), menu);

        // The chat stays whole; its title reads as no longer available.
        expect(await chats.exists(chatId), isTrue);
        expect(await chats.messageCount(chatId), messages);
        expect(await chats.noticeCount(chatId), chatNotices);
        final list = await endpoints.chat.listMyConversations(
          claimer.calls,
          pageSize: 20,
        );
        final row = list.items.singleWhere((c) => c.id == chatId);
        expect(row.contextAvailable, isFalse);
        expect(row.contextTitle, isNull);
        expect(
          (await chats.say(giver, chatId, 'Any time.')).outcome.code,
          OutcomeCode.success,
        );
        // The pass of a meal that is gone is refused in words.
        final pass = await endpoints.meals.getMealPass(claimer.calls, old.id!);
        expect(pass.outcome.code, OutcomeCode.forbidden);
        expect(pass.outcome.reason, mealGone);
      });

      test('FC24: when a meal is 29 days past its release time, or exactly '
          '30, then it stays with its notices, its ask and its trade '
          'post', () async {
        final young = await mealReleased(twentyNine);
        final exact = await mealReleased(const Duration(days: 30));
        final ask = await askReleased(twentyNine);
        final trade = await tradeReleased(const Duration(days: 30));
        final notices = [
          (await noticeAbout(young, other)).id!,
          (await noticeAbout(exact, other)).id!,
        ];
        expect(await meals.sweepOld(session), 0);
        expect(await ids('meal_offer'), [young.id, exact.id]);
        expect(await ids('meal_ask'), [ask.id]);
        expect(await ids('meal_trade'), [trade.id]);
        expect(await mealNotices(), notices);
      });

      test('FC25: when an old ask and an old trade post carry the same '
          'number as a newer meal then the notices about that meal '
          'stay', () async {
        final newer = await mealReleased(const Duration(days: 1));
        final kept = (await noticeAbout(newer, other)).id!;
        // An ask and a trade post count from 1 by themselves, so one of each can carry the newer meal's number.
        final ask = await askReleased(thirtyOne);
        final trade = await tradeReleased(thirtyOne);
        await session.db.unsafeExecute(
          'UPDATE meal_ask SET id = ${newer.id} WHERE id = ${ask.id}',
        );
        await session.db.unsafeExecute(
          'UPDATE meal_trade SET id = ${newer.id} WHERE id = ${trade.id}',
        );

        expect(await meals.sweepOld(session), 2);
        expect(await ids('meal_ask'), isEmpty);
        expect(await ids('meal_trade'), isEmpty);
        expect(await ids('meal_offer'), [newer.id]);
        expect(await mealNotices(), [kept]);
      });

      test('FC26: when old meals differ in status then every one of them '
          'goes: the clock decides, not the status', () async {
        await mealReleased(thirtyOne, status: MealOfferState.open);
        await mealReleased(
          thirtyOne,
          status: MealOfferState.claimed,
          claimed: true,
        );
        await mealReleased(thirtyOne, status: MealOfferState.withdrawn);
        await mealReleased(thirtyOne, status: MealOfferState.over);
        final kept = await mealReleased(
          twentyNine,
          status: MealOfferState.over,
        );
        expect(await meals.sweepOld(session), 4);
        expect(await ids('meal_offer'), [kept.id]);
      });

      test(
        'FC27: when the two meals of an old trade name each other '
        'then both go in the same run, with their chat left behind',
        () async {
          final mine = await mealReleased(
            thirtyOne,
            status: MealOfferState.claimed,
            claimed: true,
          );
          final theirs = await mealReleased(
            thirtyOne,
            status: MealOfferState.claimed,
            claimed: true,
          );
          await session.db.unsafeExecute(
            'UPDATE meal_offer SET paired_offer_id = '
            'CASE id WHEN ${mine.id} THEN ${theirs.id} ELSE ${mine.id} END '
            'WHERE id IN (${mine.id}, ${theirs.id})',
          );
          final chatId = await chatAbout(mine);
          // Both meals of a pair point at the one chat.
          await session.db.unsafeExecute(
            'UPDATE meal_offer SET conversation_id = $chatId '
            'WHERE id = ${theirs.id}',
          );
          expect(await meals.sweepOld(session), 2);
          expect(await ids('meal_offer'), isEmpty);
          expect(await chats.exists(chatId), isTrue);
        },
      );

      test('FC28: when the sweep only counts then it says how many rows it '
          'would delete and leaves every table as it was', () async {
        final old = await mealReleased(thirtyOne);
        await askReleased(thirtyOne);
        await noticeAbout(old, other);
        await chatAbout(old);
        await mealReleased(twentyNine);
        final before = await tableFingerprints(session);
        expect(await meals.sweepOld(session, countOnly: true), 2);
        expect(await tableFingerprints(session), before);
        // The count was right.
        expect(await meals.sweepOld(session), 2);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
