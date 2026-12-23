// A hefker meal, as plain values. A student on the cafeteria meal plan who will not eat a meal gives it away
// ("hefker" means ownerless); the first student to claim it gets it, and shows the meal pass at the counter.
//
// These are the shapes the app's meals interface answers with (meals_api.dart), the same in the practice copy and
// from the server. Every time is a MOMENT (never "4:30 PM" as text): the screens print it in the college's own time
// (college_time.dart). Value-equal, like every model a provider hands out.
import 'package:flutter/foundation.dart';

import 'college_time.dart';
import 'meal_asks.dart';
import 'meal_menu.dart';

/// The two meals the college's posted paper lists. There is no breakfast.
enum MealType {
  lunch('Lunch', 'lunch'),
  dinner('Dinner', 'dinner');

  const MealType(this.label, this.word);

  /// At the start of a line: "Lunch".
  final String label;

  /// Inside a sentence: "lunch".
  final String word;
}

/// One day on the college's calendar. (The college's day, not the phone's: a phone in another time zone still sees
/// the cafeteria's Tuesday.)
@immutable
class MealDay implements Comparable<MealDay> {
  const MealDay(this.year, this.month, this.day);

  /// The college's day at [moment].
  factory MealDay.at(DateTime moment) {
    final CollegeWall wall = collegeWall(moment);
    return MealDay(wall.year, wall.month, wall.day);
  }

  final int year;
  final int month;
  final int day;

  /// Monday is 1 and Sunday is 7, as [DateTime.weekday] counts them.
  int get weekday => DateTime.utc(year, month, day).weekday;

  /// "20261215": for an id that has to name its day.
  String get compact =>
      '$year${month.toString().padLeft(2, '0')}${day.toString().padLeft(2, '0')}';

  @override
  int compareTo(MealDay other) => compact.compareTo(other.compact);

  @override
  bool operator ==(Object other) =>
      other is MealDay && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => 'MealDay($compact)';
}

/// One of a day's meals: when it is released, and whether that time is still ahead.
@immutable
class MealPeriod {
  const MealPeriod({required this.type, required this.releaseAt, required this.open});

  final MealType type;

  /// The hefker (release) time: from this moment every unclaimed meal is free for anyone, so a meal can be given
  /// and claimed only before it.
  final DateTime releaseAt;

  /// True while [releaseAt] is still ahead.
  final bool open;

  @override
  bool operator ==(Object other) =>
      other is MealPeriod && other.type == type && other.releaseAt == releaseAt && other.open == open;

  @override
  int get hashCode => Object.hash(type, releaseAt, open);
}

/// A student as a meal names them: their account id, and their name as the app shows people.
@immutable
class MealPerson {
  const MealPerson({required this.id, required this.name});

  final String id;
  final String name;

  @override
  bool operator ==(Object other) => other is MealPerson && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'MealPerson($id, $name)';
}

/// Where a given meal stands.
enum MealOfferState {
  /// Up for anyone to claim.
  open,

  /// Someone claimed it; the pass is good until the release time.
  claimed,

  /// Its release time has passed (whether or not anyone claimed it).
  over,

  /// Its giver took it back before anyone claimed it.
  withdrawn,
}

/// One meal a student gave away.
@immutable
class MealOffer {
  const MealOffer({
    required this.id,
    required this.type,
    required this.day,
    required this.giver,
    required this.postedAt,
    required this.releaseAt,
    required this.state,
    this.claimer,
    this.claimedAt,
    this.conversationId,
    this.dishId,
    this.dishName,
    this.tradeId,
    this.pairedOfferId,
  });

  final String id;
  final MealType type;
  final MealDay day;
  final MealPerson giver;
  final DateTime postedAt;

  /// What the giver ordered, when they said ("Teriyaki Salmon"); null for "Not sure". The name is the one it had when
  /// the meal was given, so a dish renamed later does not change it.
  final String? dishId;
  final String? dishName;

  /// For one of the two meals of a trade: the trade it belongs to, and the other meal of the pair. Told to the two
  /// students only.
  final String? tradeId;
  final String? pairedOfferId;

  /// True for one of the two meals of a trade.
  bool get isTrade => pairedOfferId != null;

  /// When it ends by itself: its meal's release time.
  final DateTime releaseAt;
  final MealOfferState state;

  /// Who claimed it, when, and the conversation between the two. Told to the giver and the claimer only: null for
  /// everyone else, and for a meal nobody holds.
  final MealPerson? claimer;
  final DateTime? claimedAt;
  final String? conversationId;

  /// True while the meal still matters today: up for a claim, or claimed and not yet over.
  bool get isLive => state == MealOfferState.open || state == MealOfferState.claimed;

  @override
  bool operator ==(Object other) =>
      other is MealOffer &&
      other.id == id &&
      other.type == type &&
      other.day == day &&
      other.giver == giver &&
      other.postedAt == postedAt &&
      other.releaseAt == releaseAt &&
      other.state == state &&
      other.claimer == claimer &&
      other.claimedAt == claimedAt &&
      other.conversationId == conversationId &&
      other.dishId == dishId &&
      other.dishName == dishName &&
      other.tradeId == tradeId &&
      other.pairedOfferId == pairedOfferId;

  @override
  int get hashCode => Object.hash(
        id,
        type,
        day,
        giver,
        postedAt,
        releaseAt,
        state,
        claimer,
        claimedAt,
        conversationId,
        dishId,
        dishName,
        tradeId,
        pairedOfferId,
      );

  @override
  String toString() => 'MealOffer($id, ${type.name}, ${state.name})';
}

/// What "today" answers: the college's day, its meals, what other students are giving, and the signed-in student's
/// own meals.
@immutable
class MealsToday {
  const MealsToday({
    required this.now,
    required this.day,
    required this.periods,
    required this.offers,
    required this.myOffers,
    required this.myClaims,
    this.menu = const <MealDish>[],
    this.asks = const <MealAsk>[],
    this.trades = const <MealTrade>[],
    this.myAsks = const <MealAsk>[],
    this.myTrades = const <MealTrade>[],
    this.nextMealDay,
    this.nextMealType,
  });

  /// The moment this was answered, by the clock of whoever answered (the server's, in the server build), so the
  /// phone can follow that clock and not its own.
  final DateTime now;

  /// The college's day.
  final MealDay day;

  /// The meals served that day, in the day's order. Empty on a day with none (Saturday).
  final List<MealPeriod> periods;

  /// Other students' meals that can be claimed right now: unclaimed and not over.
  final List<MealOffer> offers;

  /// What the signed-in student gave today, in any state.
  final List<MealOffer> myOffers;

  /// What the signed-in student holds today (claimed, or claimed and now over).
  final List<MealOffer> myClaims;

  /// Today's menu at the student's college: the switched-on dishes served today, lunch first, each meal in order.
  /// Empty at a college with no dishes.
  final List<MealDish> menu;

  /// Other students' live asks, and their trade posts still waiting for a trade.
  final List<MealAsk> asks;
  final List<MealTrade> trades;

  /// The signed-in student's own asks and trade posts of today, in any state.
  final List<MealAsk> myAsks;
  final List<MealTrade> myTrades;

  /// The next meal time still ahead (today's included), as the server worked it out from the college's own meal
  /// times: the Looking For form's "The next one is Sunday's lunch." Both null when none is listed in the coming week,
  /// and always null in the practice copy, whose form works it out from its own table (meal_request_page.dart).
  final MealDay? nextMealDay;
  final MealType? nextMealType;

  /// The period of [type] today, or null when that meal is not served today.
  MealPeriod? period(MealType type) {
    for (final MealPeriod p in periods) {
      if (p.type == type) return p;
    }
    return null;
  }

  /// True while some meal of the day has not reached its release time.
  bool get hasOpenPeriod => periods.any((MealPeriod p) => p.open);

  @override
  bool operator ==(Object other) =>
      other is MealsToday &&
      other.now == now &&
      other.day == day &&
      listEquals(other.periods, periods) &&
      listEquals(other.offers, offers) &&
      listEquals(other.myOffers, myOffers) &&
      listEquals(other.myClaims, myClaims) &&
      listEquals(other.menu, menu) &&
      listEquals(other.asks, asks) &&
      listEquals(other.trades, trades) &&
      listEquals(other.myAsks, myAsks) &&
      listEquals(other.myTrades, myTrades) &&
      other.nextMealDay == nextMealDay &&
      other.nextMealType == nextMealType;

  @override
  int get hashCode => Object.hash(
        now,
        day,
        Object.hashAll(periods),
        Object.hashAll(offers),
        Object.hashAll(myOffers),
        Object.hashAll(myClaims),
        Object.hashAll(menu),
        Object.hashAll(asks),
        Object.hashAll(trades),
        Object.hashAll(myAsks),
        Object.hashAll(myTrades),
        nextMealDay,
        nextMealType,
      );
}

/// The meal pass: what the student who claimed a meal shows at the counter. Only the two students on it can ask
/// for it.
@immutable
class MealPass {
  const MealPass({
    required this.offerId,
    required this.giver,
    required this.receiver,
    required this.type,
    required this.day,
    required this.claimedAt,
    required this.goodUntil,
    required this.now,
    this.dishName,
    this.pairedOfferId,
  });

  final String offerId;

  /// What to pick up, when the giver said ("Teriyaki Salmon").
  final String? dishName;

  /// For one of a trade's two meals, the other one: its pass then offers "Cancel trade".
  final String? pairedOfferId;

  /// True for one of a trade's two meals.
  bool get isTrade => pairedOfferId != null;
  final MealPerson giver;
  final MealPerson receiver;
  final MealType type;
  final MealDay day;
  final DateTime claimedAt;

  /// The meal's release time: the pass is good until then, and over after.
  final DateTime goodUntil;

  /// The moment this was answered, by the answerer's clock (see [MealsToday.now]).
  final DateTime now;

  @override
  bool operator ==(Object other) =>
      other is MealPass &&
      other.offerId == offerId &&
      other.giver == giver &&
      other.receiver == receiver &&
      other.type == type &&
      other.day == day &&
      other.claimedAt == claimedAt &&
      other.goodUntil == goodUntil &&
      other.now == now &&
      other.dishName == dishName &&
      other.pairedOfferId == pairedOfferId;

  @override
  int get hashCode =>
      Object.hash(offerId, giver, receiver, type, day, claimedAt, goodUntil, now, dishName, pairedOfferId);
}
