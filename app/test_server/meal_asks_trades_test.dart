// Asks, trades and dishes in the SERVER build, against fakes (README.md in this folder): the meals interface over
// Serverpod's new Meals calls (protocol of 2026-12-20): "today" carries the menu, the asks and the trade posts as the
// app's own shapes; asking, answering an ask, posting and taking a trade send a request ID and send the same one again
// after a lost answer; taking a trade hands back the meal the student gets; cancelling goes by the meal's number; and
// the developer's Meal menu goes through the admin calls.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/meal_menu_port.dart';
import 'package:lcm/features/admin/data/serverpod_admin_api.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_asks.dart';
import 'package:lcm/features/listings/meals/data/meal_menu.dart';
import 'package:lcm/features/listings/meals/data/meals_api.dart';
import 'package:lcm/features/listings/meals/data/serverpod_meals.dart';
import 'package:lcm_client/lcm_client.dart' as api;

class _NoNetwork implements api.EndpointCaller {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a fake endpoint tried to reach the network: ${invocation.memberName}');
}

api.Outcome _ok() => api.Outcome(code: api.OutcomeCode.success);

DateTime at(int hour, [int minute = 0]) => collegeInstant(2026, 12, 15, hour, minute);

const String _tuesday = '2026-12-15';

api.MealOfferView _offer(int id, {int? dishId, String? dishName, int? paired}) => api.MealOfferView(
      id: id,
      type: api.MealType.lunch,
      day: _tuesday,
      giverId: 31,
      giverUsername: 'covy',
      postedAt: at(12),
      releaseAt: at(16, 30),
      state: api.MealOfferState.claimed,
      claimerId: 12,
      claimerUsername: 'sara_k',
      claimedAt: at(12),
      dishId: dishId,
      dishName: dishName,
      pairedOfferId: paired,
    );

/// The Meals endpoint, answering the new calls the way the protocol says.
class _Meals extends api.EndpointMeals {
  _Meals() : super(_NoNetwork());

  final List<String> asked = <String>[];
  final List<String> requestIds = <String>[];
  Object? failNext;

  void _maybeFail() {
    final Object? failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  @override
  Future<api.MealsTodayResult> getMealsToday() async => api.MealsTodayResult(
        outcome: _ok(),
        now: at(12),
        day: _tuesday,
        periods: <api.MealPeriodView>[
          api.MealPeriodView(type: api.MealType.lunch, releaseAt: at(16, 30), open: true),
        ],
        offers: <api.MealOfferView>[],
        myOffers: <api.MealOfferView>[],
        myClaims: <api.MealOfferView>[_offer(901, dishId: 3, dishName: 'Baked Ziti', paired: 902)],
        menu: <api.MealDishView>[
          api.MealDishView(id: 3, type: api.MealType.lunch, name: 'Baked Ziti', weekdays: <int>[2, 4]),
        ],
        asks: <api.MealAskView>[
          api.MealAskView(
            id: 7,
            type: api.MealType.lunch,
            day: _tuesday,
            askerId: 40,
            askerUsername: 'shmuel_t',
            note: 'Between labs',
            postedAt: at(11),
            releaseAt: at(16, 30),
            state: api.MealAskState.open,
          ),
        ],
        trades: <api.MealTradeView>[
          api.MealTradeView(
            id: 8,
            type: api.MealType.lunch,
            day: _tuesday,
            ownerId: 41,
            ownerUsername: 'eitan_r',
            haveDishId: 3,
            haveDishName: 'Baked Ziti',
            postedAt: at(12),
            releaseAt: at(16, 30),
            state: api.MealTradeState.open,
          ),
        ],
        myAsks: <api.MealAskView>[],
        myTrades: <api.MealTradeView>[],
      );

  @override
  Future<api.MealAskResult> postMealAsk(api.MealType type, String requestId, {int? dishId, String? note}) async {
    asked.add('ask ${type.name} $dishId $note');
    requestIds.add(requestId);
    _maybeFail();
    return api.MealAskResult(
      outcome: _ok(),
      now: at(12),
      ask: api.MealAskView(
        id: 70,
        type: type,
        day: _tuesday,
        askerId: 12,
        askerUsername: 'sara_k',
        postedAt: at(12),
        releaseAt: at(16, 30),
        state: api.MealAskState.open,
      ),
    );
  }

  @override
  Future<api.MealAskResult> deleteMealAsk(int askId) async {
    asked.add('delete ask $askId');
    return api.MealAskResult(outcome: _ok(), now: at(12));
  }

  @override
  Future<api.MealOfferResult> giveMealToAsk(int askId, String requestId, {int? dishId}) async {
    asked.add('give to ask $askId $dishId');
    requestIds.add(requestId);
    return api.MealOfferResult(outcome: _ok(), now: at(12), offer: _offer(903, dishId: dishId));
  }

  @override
  Future<api.MealTradeResult> postMealTrade(
    api.MealType type,
    int haveDishId,
    String requestId, {
    int? wantDishId,
  }) async {
    asked.add('trade ${type.name} $haveDishId $wantDishId');
    requestIds.add(requestId);
    _maybeFail();
    return api.MealTradeResult(outcome: _ok(), now: at(12));
  }

  @override
  Future<api.MealTradeResult> deleteMealTrade(int tradeId) async {
    asked.add('delete trade $tradeId');
    return api.MealTradeResult(outcome: _ok(), now: at(12));
  }

  @override
  Future<api.MealTradeResult> takeMealTrade(int tradeId, String requestId, {int? haveDishId}) async {
    asked.add('take trade $tradeId $haveDishId');
    requestIds.add(requestId);
    return api.MealTradeResult(
      outcome: _ok(),
      now: at(12),
      received: _offer(905, paired: 906),
      given: _offer(906, paired: 905),
    );
  }

  @override
  Future<api.MealOfferResult> cancelMealTrade(int offerId) async {
    asked.add('cancel $offerId');
    return api.MealOfferResult(outcome: _ok(), now: at(12));
  }
}

/// The admin endpoint's five dish calls.
class _Admin extends api.EndpointAdmin {
  _Admin() : super(_NoNetwork());

  final List<String> asked = <String>[];

  api.AdminMealDishesResult _list() => api.AdminMealDishesResult(
        outcome: _ok(),
        dishes: <api.AdminMealDishRow>[
          api.AdminMealDishRow(
            id: 3,
            collegeId: 1,
            type: api.MealType.lunch,
            name: 'Baked Ziti',
            weekdays: <int>[2, 4],
            active: true,
            sortOrder: 0,
          ),
        ],
      );

  /// The server's answer to the next invitation.
  api.Outcome inviteAnswer = api.Outcome(code: api.OutcomeCode.success);

  @override
  Future<api.StaffInviteResult> inviteStaff(int collegeId, String name, String email) async {
    asked.add('invite $collegeId $name');
    return api.StaffInviteResult(outcome: inviteAnswer);
  }

  @override
  Future<api.StaffInviteResult> resendStaffInvite(int inviteId) async =>
      api.StaffInviteResult(outcome: inviteAnswer);

  @override
  Future<api.AdminMealDishesResult> listMealDishes(int collegeId) async {
    asked.add('list $collegeId');
    return _list();
  }

  @override
  Future<api.AdminMealDishesResult> addMealDish(int collegeId, api.MealType type, String name, List<int> weekdays) async {
    asked.add('add $collegeId ${type.name} $name $weekdays');
    return _list();
  }

  @override
  Future<api.AdminMealDishesResult> setMealDishActive(int dishId, bool active) async {
    asked.add('active $dishId $active');
    return _list();
  }

  @override
  Future<api.AdminMealDishesResult> reorderMealDishes(int collegeId, api.MealType type, List<int> orderedIds) async {
    asked.add('reorder $collegeId ${type.name} $orderedIds');
    return _list();
  }
}

class _Client extends api.Client {
  _Client(this._fakeAdmin) : super('http://api.test/');

  final _Admin _fakeAdmin;

  @override
  api.EndpointAdmin get admin => _fakeAdmin;
}

void main() {
  staffInviteTests();

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  test('"today" carries the menu, the asks and the trade posts, and a trade\'s meal is told by its pair', () async {
    final MealsTodayAnswerReader read = MealsTodayAnswerReader(ServerpodMealsApi(_Meals()));
    final MealsToday t = await read.today();
    expect(t.menu, <MealDish>[
      const MealDish(id: '3', type: MealType.lunch, name: 'Baked Ziti', weekdays: <int>[2, 4]),
    ]);
    expect(t.asks.single.id, '7');
    expect(t.asks.single.asker.name, 'shmuel_t');
    expect(t.asks.single.note, 'Between labs');
    expect(t.asks.single.state, MealAskState.open);
    final MealTrade trade = t.trades.single;
    expect(trade.haveDishName, 'Baked Ziti');
    expect(trade.wantsAnything, isTrue);
    expect(t.myClaims.single.dishName, 'Baked Ziti');
    expect(t.myClaims.single.isTrade, isTrue);
  });

  test('asking and posting a trade send a request ID, and the same one again after a lost answer', () async {
    final _Meals server = _Meals();
    final ServerpodMealsApi meals = ServerpodMealsApi(server);
    server.failNext = TimeoutException('no answer');
    expect(await meals.ask(MealType.lunch, dishId: '3', note: 'Any is fine'), isA<Failed>());
    final Outcome asked = await meals.ask(MealType.lunch, dishId: '3', note: 'Any is fine');
    expect((asked as Succeeded).id, '70');
    expect(server.requestIds[1], server.requestIds[0]);
    expect(server.asked.last, 'ask lunch 3 Any is fine');
    server.failNext = TimeoutException('no answer');
    expect(await meals.postTrade(MealType.lunch, haveDishId: '3'), isA<Failed>());
    expect(await meals.postTrade(MealType.lunch, haveDishId: '3'), isA<Succeeded>());
    expect(server.requestIds[3], server.requestIds[2]);
    expect(server.asked.last, 'trade lunch 3 null');
    // A dish id that is no number asks nobody.
    expect(await meals.postTrade(MealType.lunch, haveDishId: 'x'), isA<NotAllowed>());
  });

  test('answering an ask, taking a trade (the meal got comes back), cancelling and deleting', () async {
    final _Meals server = _Meals();
    final ServerpodMealsApi meals = ServerpodMealsApi(server);
    expect(((await meals.giveToAsk('7', dishId: '3')) as Succeeded).id, '903');
    expect(server.asked.last, 'give to ask 7 3');
    expect(((await meals.takeTrade('8', haveDishId: '3')) as Succeeded).id, '905');
    expect(server.asked.last, 'take trade 8 3');
    expect(await meals.cancelTrade('905'), isA<Succeeded>());
    expect(server.asked.last, 'cancel 905');
    expect(await meals.deleteAsk('70'), isA<Succeeded>());
    expect(await meals.deleteTrade('8'), isA<Succeeded>());
    expect(server.asked.sublist(server.asked.length - 2), <String>['delete ask 70', 'delete trade 8']);
  });

  test('the Meal menu goes through the admin calls, ids as text', () async {
    final _Admin admin = _Admin();
    final ServerpodAdminApi dashboard = ServerpodAdminApi(_Client(admin));
    final List<MealDishRow> rows = (await dashboard.mealDishes('1')).valueOrNull!;
    expect(rows.single.id, '3');
    expect(rows.single.meal, MealDishMeal.lunch);
    expect(rows.single.weekdays, <int>[2, 4]);
    await dashboard.addMealDish(collegeId: '1', meal: MealDishMeal.dinner, name: 'Soup', weekdays: <int>[1]);
    await dashboard.setMealDishActive('3', active: false);
    await dashboard.reorderMealDishes(collegeId: '1', meal: MealDishMeal.lunch, orderedIds: <String>['3']);
    expect(admin.asked, <String>['list 1', 'add 1 dinner Soup [1]', 'active 3 false', 'reorder 1 lunch [3]']);
  });
}

/// Part 3 (2026-12-20): the server's staff-invitation refusals reach the dashboard as the dialog needs them.
void staffInviteTests() {
  test('a one-word name: refused against the Name box, in the server\'s words', () async {
    final _Admin admin = _Admin()
      ..inviteAnswer = api.Outcome(
        code: api.OutcomeCode.invalid_input,
        reason: "Give the person's first and last name.",
        field: 'name',
      );
    final AdminProblem problem =
        (await ServerpodAdminApi(_Client(admin)).inviteStaff(collegeId: '1', name: 'Avery', email: 'a@x.edu'))
            .problemOrNull!;
    expect(problem.kind, AdminProblemKind.invalid);
    expect(problem.field, 'name');
    expect(problem.sentence, "Give the person's first and last name.");
  });

  test('"Send again" refused by Keycloak: the whole sentence, as the server wrote it', () async {
    const String sentence = 'Keycloak refused to send the email: Invalid redirect uri. This is a setting in Keycloak, '
        'not the mail server.';
    final _Admin admin = _Admin()..inviteAnswer = api.Outcome(code: api.OutcomeCode.forbidden, reason: sentence);
    final AdminProblem problem = (await ServerpodAdminApi(_Client(admin)).resendStaffInvite('4')).problemOrNull!;
    expect(problem.sentence, sentence);
  });
}

/// Reads "today" from [api] as the screens get it.
class MealsTodayAnswerReader {
  MealsTodayAnswerReader(this.api);

  final MealsApi api;

  Future<MealsToday> today() async => (await api.today()).value!;
}
