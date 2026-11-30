// The shape of a Looking For post (the SRS's "LFL", or "bounty"): something a student needs and could not find on
// LCM, what kind of thing it is (an item or a service), the details, the most they would pay, and where it stands.
// SRS 2.2 and 3.7. Value-equal, like every model a provider hands out.
//
// A post names its owner and the students who claimed it by account id and name only. It never points at a listing
// or a service, so this feature imports neither world (AGENTS.md rule 7; data_boundary_test.dart checks).
import 'package:flutter/foundation.dart';

/// What the student is looking for: an item to buy or a service to hire (SRS 2.2: "request an item or service").
enum BountyKind {
  item('Item'),
  service('Service');

  const BountyKind(this.label);

  final String label;
}

/// Where a post is in its life (SRS 3.7).
enum BountyStatus {
  /// On the Bounty Board: anyone at the college can claim it.
  open('Open'),

  /// Its owner settled it with a student who claimed it, and rated them. Off the board for good: the SRS's
  /// "Unbrowsable" (SRS 3.7, Settle A Bounty: "The LFL is no longer findable"). Its owner still sees it on Account.
  settled('Settled'),

  /// Its owner took it down without settling it (found it elsewhere, no longer needed). Off the board too.
  takenDown('Taken down');

  const BountyStatus(this.label);

  /// The status word shown on the post and on Account (SRS 4.1.3: "Each Looking For post shall show ... its current
  /// status").
  final String label;
}

/// One student's claim: "I can help with that" (SRS 3.7, Claiming A Bounty). Their message is in the Chat Archives;
/// the claim itself only says who and when.
@immutable
class BountyClaim {
  const BountyClaim({required this.claimantId, required this.claimantName, required this.at});

  final String claimantId;
  final String claimantName;
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is BountyClaim && other.claimantId == claimantId && other.claimantName == claimantName && other.at == at;

  @override
  int get hashCode => Object.hash(claimantId, claimantName, at);
}

@immutable
class Bounty {
  const Bounty({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.tenantId,
    required this.kind,
    required this.title,
    required this.details,
    required this.budget,
    required this.postedAt,
    this.status = BountyStatus.open,
    this.claims = const <BountyClaim>[],
    this.settledWithId,
    this.settledWithName,
    this.stars,
    this.closedAt,
  });

  /// Never changes ("lf-1"); its page is `/bounty/lf-1`.
  final String id;

  /// The student asking, by account id and the name others see.
  final String ownerId;
  final String ownerName;

  /// Which college ("lander"). A student sees only their own college's posts (SRS 1.2).
  final String tenantId;

  final BountyKind kind;

  /// What they are looking for, in a few words ("Mini fridge for my dorm room").
  final String title;

  /// The specifications of their need (SRS 2.2: "detailing the specifications of their need").
  final String details;

  /// The most they would pay, in whole dollars (SRS 2.2: "how much they'd be willing to pay for it"). Zero means
  /// they hope for it free (the plan's default for open question 6: a budget is required, $0 allowed).
  final int budget;

  final DateTime postedAt;
  final BountyStatus status;

  /// Everyone who claimed it, first claim first. Several students may claim one post; the owner picks one when
  /// settling (SRS 3.7, Settle A Bounty: "select the User who claimed their bounty").
  final List<BountyClaim> claims;

  /// Once settled: who helped, and how many stars the owner gave them.
  final String? settledWithId;
  final String? settledWithName;
  final int? stars;

  /// When it was settled or taken down.
  final DateTime? closedAt;

  bool get isOpen => status == BountyStatus.open;

  /// True when the student [accountId] has claimed it.
  bool claimedBy(String accountId) => claims.any((BountyClaim c) => c.claimantId == accountId);

  /// "Up to $40", or "Hoping for free" for a budget of zero.
  String get budgetWords => budget == 0 ? 'Hoping for free' : 'Up to \$$budget';

  /// "1 claim", "3 claims", "No claims yet".
  String get claimWords => switch (claims.length) {
    0 => 'No claims yet',
    1 => '1 claim',
    final int n => '$n claims',
  };

  Bounty copyWith({
    BountyKind? kind,
    String? title,
    String? details,
    int? budget,
    BountyStatus? status,
    List<BountyClaim>? claims,
    String? settledWithId,
    String? settledWithName,
    int? stars,
    DateTime? closedAt,
  }) => Bounty(
    id: id,
    ownerId: ownerId,
    ownerName: ownerName,
    tenantId: tenantId,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    details: details ?? this.details,
    budget: budget ?? this.budget,
    postedAt: postedAt,
    status: status ?? this.status,
    claims: claims ?? this.claims,
    settledWithId: settledWithId ?? this.settledWithId,
    settledWithName: settledWithName ?? this.settledWithName,
    stars: stars ?? this.stars,
    closedAt: closedAt ?? this.closedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is Bounty &&
      other.id == id &&
      other.ownerId == ownerId &&
      other.ownerName == ownerName &&
      other.tenantId == tenantId &&
      other.kind == kind &&
      other.title == title &&
      other.details == details &&
      other.budget == budget &&
      other.postedAt == postedAt &&
      other.status == status &&
      listEquals(other.claims, claims) &&
      other.settledWithId == settledWithId &&
      other.settledWithName == settledWithName &&
      other.stars == stars &&
      other.closedAt == closedAt;

  @override
  int get hashCode => Object.hash(
    id,
    ownerId,
    ownerName,
    tenantId,
    kind,
    title,
    details,
    budget,
    postedAt,
    status,
    Object.hashAll(claims),
    settledWithId,
    settledWithName,
    stars,
    closedAt,
  );

  @override
  String toString() => 'Bounty($id, ${status.name}, "$title", ${claims.length} claims)';
}
