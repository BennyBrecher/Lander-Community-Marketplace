// What a student has typed into the Looking For form so far, and the rules it must pass before it can be posted
// (SRS 3.7, Post A Bounty: "the required fields to enter to create his LFL"; SRS 2.2: "detailing the specifications
// of their need and how much they'd be willing to pay"; SRS 4.1.1, form feedback). The form checks these rules as the
// student types, and the pretend server (bounty_writes.dart) checks the very same rules again.
//
// The server build asks for a CATEGORY in place of "an item or a service?" (any open category of any board; the
// post's kind follows from it). The category picker takes that question's place on the form, so its sentence is
// filed under the same box, [BountyField.kind]. Serverpod checks the same rules again, with the same sentences.
import 'package:flutter/foundation.dart';

import '../../../core/backend/backend.dart';
import 'bounty.dart';

/// The fields of the Looking For form that can be wrong. Each wrong field gets one plain sentence under it. In the
/// server build [kind] is the category picker's box.
enum BountyField { title, kind, details, budget }

/// The most characters each box takes, and the highest budget.
const int bountyTitleMaxLength = 60;
const int bountyDetailsMaxLength = 240;
const int bountyBudgetMax = 9999;

/// Seven or more digits in a row (allowing spaces, dots, dashes or brackets between them): a phone number. A post
/// carries none; students answer through LCM messages.
final RegExp _phoneNumber = RegExp(r'(\d[\s.\-()]*){7,}');

@immutable
class BountyDraft {
  const BountyDraft({this.title = '', this.kind, this.details = '', this.budget = '', this.categoryId});

  /// The draft for editing [b]: every field filled in from it.
  factory BountyDraft.fromBounty(Bounty b) =>
      BountyDraft(title: b.title, kind: b.kind, details: b.details, budget: '${b.budget}', categoryId: b.categoryId);

  final String title;
  final BountyKind? kind;
  final String details;

  /// The most they would pay, as typed (digits only; the form's box takes nothing else).
  final String budget;

  /// Server build: the server's id of the category picked (bounty_category.dart), or null while none is.
  final String? categoryId;

  /// The budget as a number, or null when the box is empty or holds something that is not a whole number.
  int? get budgetDollars => int.tryParse(budget.trim());

  BountyDraft copyWith({String? title, BountyKind? kind, String? details, String? budget, String? categoryId}) =>
      BountyDraft(
        title: title ?? this.title,
        kind: kind ?? this.kind,
        details: details ?? this.details,
        budget: budget ?? this.budget,
        categoryId: categoryId ?? this.categoryId,
      );

  /// Every field that is wrong, with one plain sentence for each, in the form's order. Empty = ready to post.
  /// [needsCategory] (the server build's rule, its default there): a category must be picked, and "an item or a
  /// service?" is not asked.
  Map<BountyField, String> problems({bool needsCategory = usesServer}) {
    final Map<BountyField, String> found = <BountyField, String>{};
    void text(BountyField field, String value, {required String missing, required int max}) {
      final String typed = value.trim();
      if (typed.isEmpty) {
        found[field] = missing;
      } else if (typed.length > max) {
        found[field] = 'Keep it to $max characters.';
      } else if (_phoneNumber.hasMatch(typed)) {
        found[field] = 'Leave phone numbers out: students answer you through LCM messages.';
      }
    }

    text(BountyField.title, title, missing: 'Say what you are looking for.', max: bountyTitleMaxLength);
    if (needsCategory) {
      if (categoryId == null) found[BountyField.kind] = 'Choose what kind of thing you are looking for.';
    } else if (kind == null) {
      found[BountyField.kind] = 'Choose whether it is an item or a service.';
    }
    text(
      BountyField.details,
      details,
      missing: 'Add the details: size, edition, when you need it.',
      max: bountyDetailsMaxLength,
    );
    final int? dollars = budgetDollars;
    if (budget.trim().isEmpty) {
      found[BountyField.budget] = r"Say the most you'd pay. $0 is fine if you hope for free.";
    } else if (dollars == null || dollars < 0) {
      found[BountyField.budget] = r'Write a whole number of dollars, like 40.';
    } else if (dollars > bountyBudgetMax) {
      found[BountyField.budget] = 'Keep it under \$${bountyBudgetMax + 1}.';
    }
    return found;
  }

  /// The line above the button while something is still empty: "Still needed: what you need and the most you'd pay."
  String missingSentence({bool needsCategory = usesServer}) {
    final Map<BountyField, String> words = <BountyField, String>{
      BountyField.title: 'what you need',
      BountyField.kind: needsCategory ? 'a category' : 'item, service or meal',
      BountyField.details: 'details',
      BountyField.budget: "the most you'd pay",
    };
    final List<String> parts = <String>[
      for (final BountyField f in problems(needsCategory: needsCategory).keys) words[f]!,
    ];
    if (parts.isEmpty) return '';
    if (parts.length == 1) return 'Still needed: ${parts.single}.';
    return 'Still needed: ${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}.';
  }

  @override
  bool operator ==(Object other) =>
      other is BountyDraft &&
      other.title == title &&
      other.kind == kind &&
      other.details == details &&
      other.budget == budget &&
      other.categoryId == categoryId;

  @override
  int get hashCode => Object.hash(title, kind, details, budget, categoryId);
}
