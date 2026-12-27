// The categories a Looking For post may be filed under: every open category of every board (item, service and
// request-only), from the server's one category list (listings.listCategories, the same call the service form uses). The
// practice copy's are its own copy of that list, which the router hands over (practice_world.dart). Plain values, so the
// Bounty Board never imports the listings world's category catalogue (AGENTS.md rule 7).
import 'package:flutter/foundation.dart';

import 'bounty.dart';

/// The server's short name for Meals, under Food (its category list): a request filed there hears of a meal given.
const String mealsBountyCategorySlug = 'meals';

/// More of the server's short names: the categories the practice copy's made-up requests are filed under. (Here, and not
/// with those requests, because they are the live list's own words.)
abstract final class BountySlug {
  static const String techRepair = 'tech-repair';
  static const String hats = 'hats-bags-watches-accessories';
  static const String tailoring = 'tailoring-alterations';
  static const String calculators = 'calculators-study-supplies';
  static const String moving = 'moving-hauling';
  static const String furniture = 'furniture';
  static const String tutoring = 'tutoring-lessons';
}

/// Which board a category belongs to on the server.
enum BountyBoard {
  item,
  service,

  /// Request-only: Gigs & jobs, Rides. Things a student does for you, so the Services chip shows them.
  request;

  /// The Bounty Board's own two kinds: a request-only category counts as a service.
  BountyKind get kind => this == BountyBoard.item ? BountyKind.item : BountyKind.service;
}

@immutable
class BountyCategory {
  const BountyCategory({
    required this.id,
    required this.slug,
    required this.label,
    required this.board,
    required this.order,
    this.parentId,
    this.retired = false,
  });

  /// The server's id, as text ("14"); in the practice copy its short name.
  final String id;

  /// The server's short name ("electronics"), which a listing card names its category by.
  final String slug;

  /// The name shown ("Electronics").
  final String label;
  final BountyBoard board;

  /// The server's order (its sort order).
  final int order;

  /// The top-level category this one sits under, or null for a top-level one.
  final String? parentId;

  /// True when it (or its parent) was retired: nothing new is filed under it, but an old post keeps its name.
  final bool retired;

  BountyKind get kind => board.kind;

  bool get topLevel => parentId == null;

  @override
  bool operator ==(Object other) =>
      other is BountyCategory &&
      other.id == id &&
      other.slug == slug &&
      other.label == label &&
      other.board == board &&
      other.order == order &&
      other.parentId == parentId &&
      other.retired == retired;

  @override
  int get hashCode => Object.hash(id, slug, label, board, order, parentId, retired);

  @override
  String toString() => 'BountyCategory($id, $slug)';
}

/// The categories the post form offers, from [all]: the ones not retired, by board (items, services, request-only),
/// each top-level category followed by the ones under it, each group in the server's order.
List<BountyCategory> offeredBountyCategories(List<BountyCategory> all) {
  int byOrder(BountyCategory a, BountyCategory b) {
    final int order = a.order.compareTo(b.order);
    return order != 0 ? order : a.label.compareTo(b.label);
  }

  final List<BountyCategory> open = <BountyCategory>[
    for (final BountyCategory c in all)
      if (!c.retired) c,
  ];
  final List<BountyCategory> shown = <BountyCategory>[];
  for (final BountyBoard board in BountyBoard.values) {
    final List<BountyCategory> tops = <BountyCategory>[
      for (final BountyCategory c in open)
        if (c.board == board && c.topLevel) c,
    ]..sort(byOrder);
    for (final BountyCategory top in tops) {
      shown.add(top);
      shown.addAll(<BountyCategory>[
        for (final BountyCategory c in open)
          if (c.parentId == top.id) c,
      ]..sort(byOrder));
    }
  }
  return List<BountyCategory>.unmodifiable(shown);
}

/// The category [id] among [all], or null when the app does not know it (yet).
BountyCategory? bountyCategoryById(List<BountyCategory> all, String? id) {
  if (id == null) return null;
  for (final BountyCategory c in all) {
    if (c.id == id) return c;
  }
  return null;
}

/// The top-level category of the category [id] among [all] (itself when it is one), or null when there is none.
String? topBountyCategoryId(List<BountyCategory> all, String? id) {
  final BountyCategory? c = bountyCategoryById(all, id);
  return c == null ? null : c.parentId ?? c.id;
}
