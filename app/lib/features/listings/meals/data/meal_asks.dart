// Asking for a meal and trading one, as plain values: what the meals interface answers with (meals_api.dart), the
// same in the practice copy and from the server. Meals are free: no price anywhere.
//
//   An ASK: a student with no meal asks for a lunch or a dinner, any dish or one dish of today's menu. One live ask per
//   student and meal time; it ends at that meal's release time, when its owner deletes it, or when they get a meal.
//   A TRADE: a student who has a meal and wants another dish posts what they have and what they want ("Anything else",
//   or one dish). LCM pairs two that fit at once; anyone else may tap "Trade". A pair is two meals given to each other
//   in one step; either side may cancel it until the release time.
import 'package:flutter/foundation.dart';

import 'meal.dart';

/// Where an ask stands.
enum MealAskState {
  /// Live: on the Bounty Board and Home until its release time.
  open,

  /// Its owner got a meal for that meal time (given to them, or claimed).
  gotMeal,

  /// Its owner deleted it.
  deleted,

  /// Its release time came.
  over,
}

/// One student's ask for a meal.
@immutable
class MealAsk {
  const MealAsk({
    required this.id,
    required this.type,
    required this.day,
    required this.asker,
    required this.postedAt,
    required this.releaseAt,
    required this.state,
    this.dishId,
    this.dishName,
    this.note,
    this.offerId,
  });

  final String id;
  final MealType type;
  final MealDay day;
  final MealPerson asker;

  /// The one dish asked for, or null for "Any dish".
  final String? dishId;
  final String? dishName;

  /// An optional short note.
  final String? note;
  final DateTime postedAt;
  final DateTime releaseAt;
  final MealAskState state;

  /// The meal given to the asker in answer, once one was.
  final String? offerId;

  bool get isLive => state == MealAskState.open;

  @override
  bool operator ==(Object other) =>
      other is MealAsk &&
      other.id == id &&
      other.type == type &&
      other.day == day &&
      other.asker == asker &&
      other.dishId == dishId &&
      other.dishName == dishName &&
      other.note == note &&
      other.postedAt == postedAt &&
      other.releaseAt == releaseAt &&
      other.state == state &&
      other.offerId == offerId;

  @override
  int get hashCode =>
      Object.hash(id, type, day, asker, dishId, dishName, note, postedAt, releaseAt, state, offerId);

  @override
  String toString() => 'MealAsk($id, ${type.name}, ${asker.id}, ${state.name})';
}

/// Where a trade post stands.
enum MealTradeState {
  /// Up, waiting for someone to trade.
  open,

  /// Traded: two meals given to each other.
  paired,

  /// Its owner deleted it (or canceled the trade it was in).
  deleted,

  /// Its release time came.
  over,
}

/// One student's trade post.
@immutable
class MealTrade {
  const MealTrade({
    required this.id,
    required this.type,
    required this.day,
    required this.owner,
    required this.haveDishId,
    required this.haveDishName,
    required this.postedAt,
    required this.releaseAt,
    required this.state,
    this.wantDishId,
    this.wantDishName,
    this.partner,
    this.giveOfferId,
    this.getOfferId,
  });

  final String id;
  final MealType type;
  final MealDay day;
  final MealPerson owner;

  /// The dish the owner has.
  final String haveDishId;
  final String haveDishName;

  /// The dish they want, or null for "Anything else".
  final String? wantDishId;
  final String? wantDishName;

  final DateTime postedAt;
  final DateTime releaseAt;
  final MealTradeState state;

  /// Once paired: the other student, the meal the owner gave them, and the meal the owner got. Told to the two
  /// students only.
  final MealPerson? partner;
  final String? giveOfferId;
  final String? getOfferId;

  bool get isLive => state == MealTradeState.open;

  /// True when the post takes any other dish.
  bool get wantsAnything => wantDishId == null;

  @override
  bool operator ==(Object other) =>
      other is MealTrade &&
      other.id == id &&
      other.type == type &&
      other.day == day &&
      other.owner == owner &&
      other.haveDishId == haveDishId &&
      other.haveDishName == haveDishName &&
      other.wantDishId == wantDishId &&
      other.wantDishName == wantDishName &&
      other.postedAt == postedAt &&
      other.releaseAt == releaseAt &&
      other.state == state &&
      other.partner == partner &&
      other.giveOfferId == giveOfferId &&
      other.getOfferId == getOfferId;

  @override
  int get hashCode => Object.hash(
        id,
        type,
        day,
        owner,
        haveDishId,
        haveDishName,
        wantDishId,
        wantDishName,
        postedAt,
        releaseAt,
        state,
        partner,
        giveOfferId,
        getOfferId,
      );

  @override
  String toString() => 'MealTrade($id, ${type.name}, ${owner.id}: $haveDishName for ${wantDishName ?? 'anything'})';
}
