// Meals with dishes, asks and trades: today's menu and the dish seed; giving with a dish; asking, the ask's one
// rule per meal time, giving straight to an ask (with two givers at the same moment), the notice an ordinary give
// sends to fitting asks, and a claim closing the claimer's ask; trade posts, LCM's pairing with the oldest post
// that fits (and two fitting posts at the same moment), "Trade" with several takers at the same moment, the pair's
// two linked meals, passes, chat line and notices, cancelling and what goes back up, release refused on a pair;
// a post nobody takes, which stays up until the release time and never becomes a free meal; and the developer's Meal
// menu with its audit lines.
// Each group works in a college of its own with dishes of its own. The clock the meal rules go by is set here.
import 'package:lcm_server/src/admin/admin_gate.dart';
import 'package:lcm_server/src/generated/protocol.dart';
import 'package:lcm_server/src/meals/dish_seed.dart';
import 'package:lcm_server/src/meals/meals_service.dart';
import 'package:lcm_server/src/notifications/notifications_service.dart';
import 'package:lcm_server/src/notifications/push_job_queue.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:serverpod/serverpod.dart' hide Message;
import 'package:test/test.dart';

import 'support.dart';
import 'test_tools/serverpod_test_tools.dart';

String tag() => requestId().substring(0, 8);

class _Queue implements PushJobQueue {
  @override
  Future<void> enqueue(Session session, PushJob job) async {}
}

// 15 December 2026 is a Tuesday (weekday 2). Noon in New York is 17:00 UTC; lunch is released at 4:30 PM.
final tuesdayNoon = DateTime.utc(2026, 12, 15, 17);
final tuesdayLunchRelease = DateTime.utc(2026, 12, 15, 21, 30);

void main() {
  withServerpod(
    'Given meals with dishes, asks and trades',
    (sessionBuilder, endpoints) {
      late Session session;
      late TestStudent developer;
      var clockNow = tuesdayNoon;

      setUpAll(() async {
        session = sessionBuilder.build();
        await lander(session);
        developer = await promote(
          sessionBuilder,
          await makeStudent(sessionBuilder),
          StudentRole.developer,
        );
      });
      setUp(() {
        resetRateLimits();
        final now = DateTime.now().toUtc();
        AdminGate.settings = const OpsSettings();
        AdminGate.clock = () => now;
        AdminGate.signInTimeForTests = (_) => now;
        clockNow = tuesdayNoon;
        MealsService.clock = () => clockNow;
        NotificationsService.pushQueue = _Queue();
      });
      tearDownAll(() {
        MealsService.clock = DateTime.now;
        NotificationsService.pushQueue = PushNotConfigured();
        AdminGate.clock = DateTime.now;
        AdminGate.signInTimeForTests = null;
        AdminGate.settings = OpsSettings.fromEnvironment();
      });

      /// A college of its own with four lunch dishes served every day, and one served on Mondays only.
      Future<({College college, Map<String, int> dish})> newCollege() async {
        final t = tag();
        final college = await College.db.insertRow(
          session,
          College(
            name: 'Trade College $t',
            shortName: 'trade-$t',
            emailDomains: ['trade-$t.test'],
          ),
        );
        final dish = <String, int>{};
        var place = 0;
        for (final name in ['Salmon', 'Pizza', 'Ziti', 'Falafel']) {
          final row = await MealDish.db.insertRow(
            session,
            MealDish(
              collegeId: college.id!,
              mealType: MealType.lunch,
              name: name,
              weekdays: [1, 2, 3, 4, 5, 6, 7],
              active: true,
              sortOrder: place += 100,
            ),
          );
          dish[name] = row.id!;
        }
        final monday = await MealDish.db.insertRow(
          session,
          MealDish(
            collegeId: college.id!,
            mealType: MealType.lunch,
            name: 'Pot Roast',
            weekdays: [1],
            active: true,
            sortOrder: place += 100,
          ),
        );
        dish['Pot Roast'] = monday.id!;
        for (final name in ['Salmon', 'Pizza']) {
          final row = await MealDish.db.insertRow(
            session,
            MealDish(
              collegeId: college.id!,
              mealType: MealType.dinner,
              name: name,
              weekdays: [1, 2, 3, 4, 5, 6, 7],
              active: true,
              sortOrder: place += 100,
            ),
          );
          dish['dinner $name'] = row.id!;
        }
        return (college: college, dish: dish);
      }

      Future<TestStudent> studentOf(College college) =>
          makeStudent(sessionBuilder, collegeId: college.id);

      void ok(Outcome outcome) =>
          expect(outcome.code, OutcomeCode.success, reason: outcome.reason);

      void refused(Outcome outcome, String reason) {
        expect(outcome.code, isNot(OutcomeCode.success));
        expect(outcome.reason, reason);
      }

      Future<MealsTodayResult> today(TestStudent who) async {
        final result = await endpoints.meals.getMealsToday(who.calls);
        ok(result.outcome);
        return result;
      }

      Future<List<Notification>> notices(
        TestStudent who,
        NotificationKind kind,
      ) => Notification.db.find(
        session,
        where: (t) => t.recipientId.equals(who.id) & t.kind.equals(kind),
      );

      Future<MealTradeResult> postTrade(
        TestStudent who,
        int have, {
        int? want,
      }) => endpoints.meals.postMealTrade(
        who.calls,
        MealType.lunch,
        have,
        requestId(),
        wantDishId: want,
      );

      // -----------------------------------------------------------------------------------------------------
      group('when the menu is read', () {
        test('then every college that existed got the dining sheets\' 57 '
            'dishes, in the file\'s order', () async {
          final lander0 = await lander(session);
          final rows = await MealDish.db.find(
            session,
            where: (t) => t.collegeId.equals(lander0.id!),
            orderByList: (t) => [t.sortOrder.asc(), t.id.asc()],
          );
          expect(rows, hasLength(dishSeed.length));
          expect(dishSeed, hasLength(57));
          final lunch = rows
              .where((r) => r.mealType == MealType.lunch)
              .toList();
          expect(lunch.first.name, '2 Slices of Pizza');
          expect(lunch.first.weekdays, [2, 4, 5, 7]);
        });

        test('then today\'s menu holds the switched-on dishes served today, in '
            'order, and a college with none shows none', () async {
          final c = await newCollege();
          final s = await studentOf(c.college);
          final read = await today(s);
          expect(
            read.menu!
                .where((d) => d.type == MealType.lunch)
                .map((d) => d.name),
            [
              'Salmon',
              'Pizza',
              'Ziti',
              'Falafel',
            ],
          );
          await MealDish.db.updateRow(
            session,
            (await MealDish.db.findById(session, c.dish['Ziti']!))!.copyWith(
              active: false,
            ),
          );
          expect(
            (await today(
              s,
            )).menu!.where((d) => d.type == MealType.lunch).map((d) => d.name),
            [
              'Salmon',
              'Pizza',
              'Falafel',
            ],
          );
          final empty = await College.db.insertRow(
            session,
            College(
              name: 'Empty ${tag()}',
              shortName: 'empty-${tag()}',
              emailDomains: ['empty-${tag()}.test'],
            ),
          );
          final e = await studentOf(empty);
          expect((await today(e)).menu, isEmpty);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a meal is given with a dish', () {
        test('then the card and the pass carry it, and a dish not on today\'s '
            'menu is refused', () async {
          final c = await newCollege();
          final giver = await studentOf(c.college);
          final taker = await studentOf(c.college);
          final notToday = await endpoints.meals.offerMeal(
            giver.calls,
            MealType.lunch,
            requestId(),
            dishId: c.dish['Pot Roast'],
          );
          expect(notToday.outcome.code, OutcomeCode.invalid_input);
          expect(notToday.outcome.field, 'dishId');
          expect(
            notToday.outcome.reason,
            "That dish is not on today's lunch menu.",
          );

          final given = await endpoints.meals.offerMeal(
            giver.calls,
            MealType.lunch,
            requestId(),
            dishId: c.dish['Salmon'],
          );
          ok(given.outcome);
          expect(given.offer!.dishName, 'Salmon');
          final seen = (await today(taker)).offers.single;
          expect(seen.dishName, 'Salmon');
          ok((await endpoints.meals.claimMeal(taker.calls, seen.id)).outcome);
          final pass = await endpoints.meals.getMealPass(taker.calls, seen.id);
          expect(pass.pass!.dishName, 'Salmon');
          expect(pass.pass!.pairedOfferId, isNull);
          // A dish renamed later leaves the given meal's name alone.
          await endpoints.admin.updateMealDish(
            developer.calls,
            c.dish['Salmon']!,
            'Grilled Salmon',
            [1, 2, 3, 4, 5, 6, 7],
          );
          expect(
            (await MealOffer.db.findById(session, seen.id))!.dishName,
            'Salmon',
          );
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a student asks for a meal', () {
        test('then one live ask per meal time, others see it, and a meal given '
            'straight to it is the asker\'s at once', () async {
          final c = await newCollege();
          final asker = await studentOf(c.college);
          final giver = await studentOf(c.college);
          final posted = await endpoints.meals.postMealAsk(
            asker.calls,
            MealType.lunch,
            requestId(),
            note: '  hungry  ',
          );
          ok(posted.outcome);
          expect(posted.ask!.note, 'hungry');
          expect(posted.ask!.dishId, isNull);
          refused(
            (await endpoints.meals.postMealAsk(
              asker.calls,
              MealType.lunch,
              requestId(),
            )).outcome,
            "You already asked for today's lunch.",
          );
          final seen = (await today(giver)).asks!.single;
          expect(seen.id, posted.ask!.id);
          expect((await today(asker)).asks, isEmpty);
          expect((await today(asker)).myAsks!.single.state, MealAskState.open);

          final given = await endpoints.meals.giveMealToAsk(
            giver.calls,
            seen.id,
            requestId(),
            dishId: c.dish['Pizza'],
          );
          ok(given.outcome);
          final offer = (await MealOffer.db.findById(
            session,
            given.offer!.id,
          ))!;
          expect(offer.claimerId, asker.id);
          expect(offer.status, MealOfferState.claimed);
          expect(offer.dishName, 'Pizza');
          expect(offer.askId, seen.id);
          expect(offer.conversationId, isNotNull);
          final ask = (await MealAsk.db.findById(session, seen.id))!;
          expect(ask.status, MealAskState.got_meal);
          expect(ask.offerId, offer.id);
          expect(
            await notices(asker, NotificationKind.meal_given_to_you),
            hasLength(1),
          );
          final pass = await endpoints.meals.getMealPass(
            asker.calls,
            offer.id!,
          );
          ok(pass.outcome);
          expect(pass.pass!.giverId, giver.id);
          // The giver gave their lunch: no second give.
          refused(
            (await endpoints.meals.offerMeal(
              giver.calls,
              MealType.lunch,
              requestId(),
            )).outcome,
            "You already gave today's lunch.",
          );
        });

        test(
          'then with five givers at the same moment exactly one gives',
          () async {
            final c = await newCollege();
            final asker = await studentOf(c.college);
            final askId = (await endpoints.meals.postMealAsk(
              asker.calls,
              MealType.lunch,
              requestId(),
            )).ask!.id;
            final givers = [
              for (var i = 0; i < 5; i++) await studentOf(c.college),
            ];
            final results = await Future.wait([
              for (final g in givers)
                endpoints.meals.giveMealToAsk(g.calls, askId, requestId()),
            ]);
            final wins = results.where(
              (r) => r.outcome.code == OutcomeCode.success,
            );
            expect(wins, hasLength(1));
            for (final r in results) {
              if (r.outcome.code == OutcomeCode.success) continue;
              refused(
                r.outcome,
                'Someone gave a meal to this ask a moment before you.',
              );
            }
            final held = await MealOffer.db.find(
              session,
              where: (t) => t.claimerId.equals(asker.id),
            );
            expect(held, hasLength(1));
          },
        );

        test('then an ordinary give tells the asks it fits once, and a claim '
            'closes the claimer\'s ask', () async {
          final c = await newCollege();
          final anyDish = await studentOf(c.college);
          final pizzaOnly = await studentOf(c.college);
          final giver = await studentOf(c.college);
          ok(
            (await endpoints.meals.postMealAsk(
              anyDish.calls,
              MealType.lunch,
              requestId(),
            )).outcome,
          );
          ok(
            (await endpoints.meals.postMealAsk(
              pizzaOnly.calls,
              MealType.lunch,
              requestId(),
              dishId: c.dish['Pizza'],
            )).outcome,
          );
          final given = await endpoints.meals.offerMeal(
            giver.calls,
            MealType.lunch,
            requestId(),
            dishId: c.dish['Salmon'],
          );
          ok(given.outcome);
          expect(
            await notices(anyDish, NotificationKind.meal_offered),
            hasLength(1),
          );
          expect(
            await notices(pizzaOnly, NotificationKind.meal_offered),
            isEmpty,
          );

          ok(
            (await endpoints.meals.claimMeal(
              anyDish.calls,
              given.offer!.id,
            )).outcome,
          );
          final mine = (await today(anyDish)).myAsks!.single;
          expect(mine.state, MealAskState.got_meal);
          expect(mine.offerId, given.offer!.id);
          // Deleting it now is refused; the pizza ask can still be deleted.
          refused(
            (await endpoints.meals.deleteMealAsk(
              anyDish.calls,
              mine.id,
            )).outcome,
            'This ask is no longer up.',
          );
          final pizzaAsk = (await today(pizzaOnly)).myAsks!.single;
          final deleted = await endpoints.meals.deleteMealAsk(
            pizzaOnly.calls,
            pizzaAsk.id,
          );
          ok(deleted.outcome);
          expect(deleted.ask!.state, MealAskState.deleted);
        });
      });

      // -----------------------------------------------------------------------------------------------------
      group('when students trade', () {
        test(
          'then a post that fits the oldest live post pairs at once: two '
          'claimed meals that name each other, one chat line, both told',
          () async {
            final c = await newCollege();
            final ari = await studentOf(c.college);
            final dov = await studentOf(c.college);
            final eli = await studentOf(c.college);
            // Eli's post does not fit Dov's (wants Ziti); Ari's does.
            final eliPost = await postTrade(
              eli,
              c.dish['Falafel']!,
              want: c.dish['Ziti'],
            );
            ok(eliPost.outcome);
            final ariPost = await postTrade(
              ari,
              c.dish['Salmon']!,
              want: c.dish['Pizza'],
            );
            ok(ariPost.outcome);
            expect(ariPost.trade!.state, MealTradeState.open);
            expect((await today(dov)).trades!.map((t) => t.id).toSet(), {
              eliPost.trade!.id,
              ariPost.trade!.id,
            });

            final dovPost = await postTrade(dov, c.dish['Pizza']!);
            ok(dovPost.outcome);
            expect(dovPost.trade!.state, MealTradeState.paired);
            expect(dovPost.trade!.partnerId, ari.id);
            expect(dovPost.received!.dishName, 'Salmon');
            expect(dovPost.given!.dishName, 'Pizza');

            final dovGets = (await MealOffer.db.findById(
              session,
              dovPost.received!.id,
            ))!;
            final ariGets = (await MealOffer.db.findById(
              session,
              dovPost.given!.id,
            ))!;
            expect(dovGets.giverId, ari.id);
            expect(dovGets.claimerId, dov.id);
            expect(ariGets.giverId, dov.id);
            expect(ariGets.claimerId, ari.id);
            expect(dovGets.pairedOfferId, ariGets.id);
            expect(ariGets.pairedOfferId, dovGets.id);
            expect(dovGets.conversationId, ariGets.conversationId);
            final lines = await Message.db.find(
              session,
              where: (t) => t.conversationId.equals(dovGets.conversationId!),
            );
            expect(lines, hasLength(1));
            expect(lines.single.body, contains('traded'));
            expect(
              await notices(ari, NotificationKind.meal_trade_paired),
              hasLength(1),
            );
            expect(
              await notices(dov, NotificationKind.meal_trade_paired),
              hasLength(1),
            );
            final ariTrade = (await MealTrade.db.findById(
              session,
              ariPost.trade!.id,
            ))!;
            expect(ariTrade.status, MealTradeState.paired);
            expect(ariTrade.getOfferId, ariGets.id);
            expect(
              (await MealTrade.db.findById(session, eliPost.trade!.id))!.status,
              MealTradeState.open,
            );
            // The pass of a trade meal offers cancelling, and releasing is refused.
            final pass = await endpoints.meals.getMealPass(
              dov.calls,
              dovGets.id!,
            );
            expect(pass.pass!.pairedOfferId, ariGets.id);
            expect(pass.pass!.dishName, 'Salmon');
            refused(
              (await endpoints.meals.releaseMeal(
                dov.calls,
                dovGets.id!,
              )).outcome,
              'This meal is part of a trade. Cancel the trade instead.',
            );
            // A paired post cannot be deleted.
            refused(
              (await endpoints.meals.deleteMealTrade(
                ari.calls,
                ariTrade.id!,
              )).outcome,
              'This trade is already paired. Cancel it from your pass instead.',
            );
          },
        );

        test('then two posts that fit each other, posted at the same moment, '
            'pair with each other', () async {
          final c = await newCollege();
          final a = await studentOf(c.college);
          final b = await studentOf(c.college);
          final results = await Future.wait([
            postTrade(a, c.dish['Salmon']!, want: c.dish['Pizza']),
            postTrade(b, c.dish['Pizza']!, want: c.dish['Salmon']),
          ]);
          for (final r in results) {
            ok(r.outcome);
          }
          final rows = await MealTrade.db.find(
            session,
            where: (t) => t.collegeId.equals(c.college.id!),
          );
          expect(rows.map((r) => r.status).toSet(), {MealTradeState.paired});
          expect(
            await MealOffer.db.count(
              session,
              where: (t) => t.collegeId.equals(c.college.id!),
            ),
            2,
          );
        });

        test('then with six students tapping Trade at the same moment exactly '
            'one wins', () async {
          final c = await newCollege();
          final owner = await studentOf(c.college);
          final post = await postTrade(owner, c.dish['Salmon']!);
          ok(post.outcome);
          final takers = [
            for (var i = 0; i < 6; i++) await studentOf(c.college),
          ];
          final results = await Future.wait([
            for (final t in takers)
              endpoints.meals.takeMealTrade(
                t.calls,
                post.trade!.id,
                requestId(),
                haveDishId: c.dish['Ziti'],
              ),
          ]);
          final wins = results
              .where((r) => r.outcome.code == OutcomeCode.success)
              .toList();
          expect(wins, hasLength(1));
          expect(wins.single.received!.dishName, 'Salmon');
          for (final r in results) {
            if (r.outcome.code == OutcomeCode.success) continue;
            refused(r.outcome, 'Someone traded a moment before you.');
          }
          expect(
            await MealOffer.db.count(
              session,
              where: (t) => t.collegeId.equals(c.college.id!),
            ),
            2,
          );
          // "Anything else" needs the taker's dish, and not the post's own.
          final again = await postTrade(
            await studentOf(c.college),
            c.dish['Pizza']!,
          );
          final late = await studentOf(c.college);
          final missing = await endpoints.meals.takeMealTrade(
            late.calls,
            again.trade!.id,
            requestId(),
          );
          expect(missing.outcome.field, 'haveDishId');
          expect(missing.outcome.reason, 'Pick the dish you have.');
          final same = await endpoints.meals.takeMealTrade(
            late.calls,
            again.trade!.id,
            requestId(),
            haveDishId: c.dish['Pizza'],
          );
          expect(
            same.outcome.reason,
            'Pick a dish other than the one they have.',
          );
        });

        test('then a lunch pairing and a dinner pairing of the same two '
            'students, started at the same moment, never wait for each other, '
            'even when the first candidate cannot take the meal', () async {
          for (var round = 0; round < 8; round++) {
            final c = await newCollege();
            // Made in this order, so a < b < cee by id.
            final a = await studentOf(c.college);
            final b = await studentOf(c.college);
            final cee = await studentOf(c.college);
            final helper = await studentOf(c.college);
            // Cee already holds a dinner, so Cee's dinner post, the oldest that fits, cannot take another one.
            final helperDinner = await endpoints.meals.offerMeal(
              helper.calls,
              MealType.dinner,
              requestId(),
            );
            ok(
              (await endpoints.meals.claimMeal(
                cee.calls,
                helperDinner.offer!.id,
              )).outcome,
            );
            Future<MealTradeResult> dinner(
              TestStudent who,
              int have,
              int want,
            ) => endpoints.meals.postMealTrade(
              who.calls,
              MealType.dinner,
              have,
              requestId(),
              wantDishId: want,
            );
            ok(
              (await dinner(
                cee,
                c.dish['dinner Salmon']!,
                c.dish['dinner Pizza']!,
              )).outcome,
            );
            ok(
              (await dinner(
                a,
                c.dish['dinner Salmon']!,
                c.dish['dinner Pizza']!,
              )).outcome,
            );
            ok(
              (await postTrade(
                b,
                c.dish['Pizza']!,
                want: c.dish['Salmon'],
              )).outcome,
            );
            // At once: A's lunch pairs with B's lunch post; B's dinner skips Cee's post and pairs with A's.
            final results = await Future.wait([
              postTrade(a, c.dish['Salmon']!, want: c.dish['Pizza']),
              dinner(b, c.dish['dinner Pizza']!, c.dish['dinner Salmon']!),
            ]);
            for (final r in results) {
              ok(r.outcome);
              expect(r.trade!.state, MealTradeState.paired);
            }
            expect(results[0].trade!.partnerId, b.id);
            expect(results[1].trade!.partnerId, a.id);
            final ceePost = (await today(cee)).myTrades!.single;
            expect(ceePost.state, MealTradeState.open);
          }
        });

        test(
          'then cancelling gives both meals back, puts the other side\'s post '
          'back up, removes the canceller\'s and tells the other side',
          () async {
            final c = await newCollege();
            final a = await studentOf(c.college);
            final b = await studentOf(c.college);
            final aPost = await postTrade(
              a,
              c.dish['Salmon']!,
              want: c.dish['Pizza'],
            );
            final bPost = await postTrade(b, c.dish['Pizza']!);
            expect(bPost.trade!.state, MealTradeState.paired);
            final canceled = await endpoints.meals.cancelMealTrade(
              b.calls,
              bPost.received!.id,
            );
            ok(canceled.outcome);
            expect(canceled.offer!.state, MealOfferState.withdrawn);
            for (final id in [bPost.received!.id, bPost.given!.id]) {
              final o = (await MealOffer.db.findById(session, id))!;
              expect(o.status, MealOfferState.withdrawn);
              expect(o.claimerId, isNull);
            }
            expect(
              (await MealTrade.db.findById(session, aPost.trade!.id))!.status,
              MealTradeState.open,
            );
            expect(
              (await MealTrade.db.findById(session, bPost.trade!.id))!.status,
              MealTradeState.deleted,
            );
            expect(
              await notices(a, NotificationKind.meal_trade_canceled),
              hasLength(1),
            );
            expect(
              await notices(b, NotificationKind.meal_trade_canceled),
              isEmpty,
            );
            refused(
              (await endpoints.meals.cancelMealTrade(
                a.calls,
                bPost.received!.id,
              )).outcome,
              'This trade was already canceled.',
            );
            // A's post can pair again, and B may post again.
            final again = await postTrade(b, c.dish['Pizza']!);
            expect(again.trade!.state, MealTradeState.paired);
          },
        );
      });

      // -----------------------------------------------------------------------------------------------------
      group('when nobody trades', () {
        test(
          'then the post stays up until the release time, and never becomes a '
          'free meal',
          () async {
            final c = await newCollege();
            final owner = await studentOf(c.college);
            final other = await studentOf(c.college);
            ok((await postTrade(owner, c.dish['Ziti']!)).outcome);
            for (final minutes in [29, 31, 240]) {
              clockNow = tuesdayNoon.add(Duration(minutes: minutes));
              final read = await today(other);
              expect(read.offers, isEmpty, reason: '$minutes minutes');
              expect(read.trades!.single.ownerId, owner.id);
            }
            await endpoints.notifications.listMyNotifications(
              owner.calls,
              pageSize: 30,
            );
            expect(
              await Notification.db.count(
                session,
                where: (t) => t.recipientId.equals(owner.id),
              ),
              0,
            );
            clockNow = tuesdayLunchRelease;
            final after = await today(owner);
            expect(after.myTrades!.single.state, MealTradeState.over);
            expect(after.myOffers, isEmpty);
          },
        );
      });

      // -----------------------------------------------------------------------------------------------------
      group('when a developer edits the Meal menu', () {
        test('then each of the five actions leaves a line that names the dish, '
            'never its id, with the college filled', () async {
          final c = await newCollege();
          final college = c.college.id!;
          Future<AdminAudit> last() async => (await AdminAudit.db.findFirstRow(
            session,
            where: (t) => t.collegeId.equals(college),
            orderBy: (t) => t.id.desc(),
          ))!;
          void named(AdminAudit a, String action, String detail) {
            expect(a.action, action);
            expect(a.collegeId, college);
            expect(a.detail, detail);
          }

          ok(
            (await endpoints.admin.addMealDish(
              developer.calls,
              college,
              MealType.lunch,
              'Chulent',
              [4],
            )).outcome,
          );
          final add = await last();
          expect(add.action, 'meal_dish.add');
          expect(add.collegeId, college);
          expect(add.detail, startsWith('Added "Chulent" to the lunch menu'));

          ok(
            (await endpoints.admin.updateMealDish(
              developer.calls,
              c.dish['Ziti']!,
              'Baked Ziti',
              [1, 2, 3, 4, 5, 6, 7],
            )).outcome,
          );
          named(
            await last(),
            'meal_dish.update',
            'Renamed the lunch dish "Ziti" to "Baked Ziti".',
          );
          // Only the days: the line still names the dish.
          ok(
            (await endpoints.admin.updateMealDish(
              developer.calls,
              c.dish['Falafel']!,
              'Falafel',
              [2, 3],
            )).outcome,
          );
          final days = await last();
          expect(days.action, 'meal_dish.update');
          expect(
            days.detail,
            startsWith('Changed the days of the lunch dish "Falafel" to '),
          );

          ok(
            (await endpoints.admin.setMealDishActive(
              developer.calls,
              c.dish['Pizza']!,
              false,
            )).outcome,
          );
          final off = await last();
          expect(off.action, 'meal_dish.off');
          expect(off.collegeId, college);
          expect(off.detail, contains('"Pizza"'));
          ok(
            (await endpoints.admin.setMealDishActive(
              developer.calls,
              c.dish['Pizza']!,
              true,
            )).outcome,
          );
          final on = await last();
          expect(on.action, 'meal_dish.on');
          expect(on.detail, contains('"Pizza"'));

          // One arrow press: Salmon (first) moves down below Pizza.
          final list = await endpoints.admin.listMealDishes(
            developer.calls,
            college,
          );
          final lunch = [
            for (final d in list.dishes)
              if (d.type == MealType.lunch) d.id,
          ];
          expect(lunch.first, c.dish['Salmon']);
          ok(
            (await endpoints.admin.reorderMealDishes(
              developer.calls,
              college,
              MealType.lunch,
              [lunch[1], lunch[0], ...lunch.skip(2)],
            )).outcome,
          );
          named(
            await last(),
            'meal_dish.reorder',
            'Swapped "Pizza" and "Salmon" on the lunch menu: "Pizza" is now '
                'place 1 of ${lunch.length}.',
          );
          // A drag that takes the last dish to the top names it.
          final now = [lunch[1], lunch[0], ...lunch.skip(2)];
          ok(
            (await endpoints.admin.reorderMealDishes(
              developer.calls,
              college,
              MealType.lunch,
              [now.last, ...now.take(now.length - 1)],
            )).outcome,
          );
          final dragged = await last();
          expect(dragged.detail, contains('to place 1 of ${lunch.length}'));
          for (final a in [add, days, off, on, dragged]) {
            expect(a.detail, isNot(contains('dish-')));
            expect(a.detail, isNot(matches(RegExp(r'\b(id|#)\s*\d'))));
          }
        });

        test('then add, rename, switch off and reorder work, each leaves an '
            'audit line, and staff are refused', () async {
          final c = await newCollege();
          final added = await endpoints.admin.addMealDish(
            developer.calls,
            c.college.id!,
            MealType.dinner,
            '  Chulent ',
            [4],
          );
          ok(added.outcome);
          final chulent = added.dishes.singleWhere((d) => d.name == 'Chulent');
          expect(chulent.type, MealType.dinner);
          expect(chulent.weekdays, [4]);
          final dup = await endpoints.admin.addMealDish(
            developer.calls,
            c.college.id!,
            MealType.dinner,
            'chulent',
            [4],
          );
          expect(dup.outcome.field, 'name');
          ok(
            (await endpoints.admin.setMealDishActive(
              developer.calls,
              c.dish['Pizza']!,
              false,
            )).outcome,
          );
          final lunchIds = [
            c.dish['Falafel']!,
            c.dish['Ziti']!,
            c.dish['Pizza']!,
            c.dish['Salmon']!,
            c.dish['Pot Roast']!,
          ];
          final reordered = await endpoints.admin.reorderMealDishes(
            developer.calls,
            c.college.id!,
            MealType.lunch,
            lunchIds,
          );
          ok(reordered.outcome);
          expect(
            reordered.dishes
                .where((d) => d.type == MealType.lunch)
                .map((d) => d.id),
            lunchIds,
          );
          final audits = await AdminAudit.db.find(
            session,
            where: (t) => t.collegeId.equals(c.college.id!),
          );
          expect(audits.map((a) => a.action).toSet(), {
            'meal_dish.add',
            'meal_dish.off',
            'meal_dish.reorder',
          });
          final s = await studentOf(c.college);
          expect(
            (await today(
              s,
            )).menu!.where((d) => d.type == MealType.lunch).map((d) => d.name),
            [
              'Falafel',
              'Ziti',
              'Salmon',
            ],
          );
          final staff = await promote(
            sessionBuilder,
            await makeStudent(sessionBuilder),
            StudentRole.college_staff,
          );
          final denied = await endpoints.admin.listMealDishes(
            staff.calls,
            c.college.id!,
          );
          expect(denied.outcome.code, OutcomeCode.forbidden);
        });
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    configOverride: testDatabase,
  );
}
