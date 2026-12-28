// The shape of a Looking For post (the SRS's "LFL", or "bounty"): something a student needs and could not find on
// LCM, what kind of thing it is (an item or a service), the details, the most they would pay, and where it stands.
// SRS 2.2 and 3.7. Value-equal, like every model a provider hands out.
//
// A post names its owner and the students who claimed it by account id and name only. It never points at a listing
// or a service, so this feature imports neither world (AGENTS.md rule 7; data_boundary_test.dart checks).
//
// The server build fills in a few more parts the practice copy leaves empty (a claim count from a card, whether the
// signed-in student claimed it); server_bounties.dart says where each comes from. Both builds give a post its end
// (the practice copy only those written on this phone: practice_expiry.dart).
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
  const BountyClaim({required this.claimantId, required this.claimantName, required this.at, this.conversationId});

  final String claimantId;
  final String claimantName;
  final DateTime at;

  /// Server build: the chat the claim opened, which "Open chat" on the requester's page opens. Null in the practice
  /// copy (its claim message joins the chat the messages feature keeps for the two students and the post).
  final String? conversationId;

  @override
  bool operator ==(Object other) =>
      other is BountyClaim &&
      other.claimantId == claimantId &&
      other.claimantName == claimantName &&
      other.at == at &&
      other.conversationId == conversationId;

  @override
  int get hashCode => Object.hash(claimantId, claimantName, at, conversationId);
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
    this.categoryId,
    this.requestOnly = false,
    this.expiresAt,
    this.claimTotal,
    this.viewerClaimantId,
    this.mealTag,
    this.mealLine,
    this.mealStatus,
    this.mealDinner = false,
    this.mealAction,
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

  /// When it was settled or taken down (server build: settled, or taken down or run out).
  final DateTime? closedAt;


  /// The id of the post's category (bounty_category.dart). Any open category of any board: item, service or
  /// request-only. Null only on a meal's note.
  final String? categoryId;

  // ─── Mostly the server build's (null or false in the practice copy, but for [expiresAt]) ───

  /// True when that category is request-only (Gigs & jobs, Rides: things a student does for you). [kind] is then
  /// [BountyKind.service], which is where the server's Services chip puts it.
  final bool requestOnly;

  /// When it leaves the Bounty Board by itself: 30 days after posting or its last renewal. In the server build a
  /// post its owner took down and a post that ran out are the same state (status [BountyStatus.takenDown] here,
  /// `expired` on the server), and the owner may renew either ([canRenew]). The practice copy reads the same. Null for
  /// its made-up posts, which never end.
  final DateTime? expiresAt;

  /// How many students claimed it, when the server said so on a card (the board, Account) without naming them: the
  /// names come to the requester only, with the post's own page. Null: count [claims].
  final int? claimTotal;

  /// The signed-in student's account id when the server said they claimed this post ([claims] lists other students'
  /// claims to the requester only, so the claimer learns of their own claim this way). Null otherwise.
  final String? viewerClaimantId;

  // ─── A note another part of LCM hangs on the board (meals: an ask or a trade, 2026-12-20) ───
  // The Bounty Board shows them beside the requests but never holds them: they are not Looking For posts. The router
  // hands the board these as plain values; a tap on one is answered where it came from.

  /// The note's tag in place of ITEM or SERVICE ("MEAL", "TRADE"), or null for an ordinary request.
  final String? mealTag;

  /// The line in place of "Up to $40" (meals are free), and the status line under it.
  final String? mealLine;
  final String? mealStatus;

  /// True for a meal note about dinner: it shows the moon, as Home's row does, and a lunch note the sun.
  final bool mealDinner;

  /// A meal note's action at its foot: "Give my meal" on another student's ask, "Trade" on another's trade, "Delete"
  /// on the student's own; null when the student cannot act on it now (P16).
  final String? mealAction;

  /// True for a note from the meals, not a request.
  bool get isMealNote => mealTag != null;

  bool get isOpen => status == BountyStatus.open;

  /// True when the student [accountId] has claimed it.
  bool claimedBy(String accountId) =>
      viewerClaimantId == accountId || claims.any((BountyClaim c) => c.claimantId == accountId);

  /// How many students claimed it.
  int get claimCount => claimTotal ?? claims.length;

  /// True once an open post's time has run out by [now] (the practice copy; the server says so itself).
  bool ranOutAt(DateTime now) => isOpen && expiresAt != null && !expiresAt!.isAfter(now);

  /// True when its owner may put it back on the board for 30 days (open or closed without settling). Always false for a
  /// post with no end.
  bool get canRenew => expiresAt != null && status != BountyStatus.settled;

  /// "Up to $40", or "Hoping for free" for a budget of zero.
  String get budgetWords => budget == 0 ? 'Hoping for free' : 'Up to \$$budget';

  /// "1 claim", "3 claims", "No claims yet".
  String get claimWords => switch (claimCount) {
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
    String? categoryId,
    bool? requestOnly,
    DateTime? expiresAt,
    int? claimTotal,
    String? viewerClaimantId,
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
    categoryId: categoryId ?? this.categoryId,
    requestOnly: requestOnly ?? this.requestOnly,
    expiresAt: expiresAt ?? this.expiresAt,
    claimTotal: claimTotal ?? this.claimTotal,
    viewerClaimantId: viewerClaimantId ?? this.viewerClaimantId,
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
      other.closedAt == closedAt &&
      other.categoryId == categoryId &&
      other.requestOnly == requestOnly &&
      other.expiresAt == expiresAt &&
      other.claimTotal == claimTotal &&
      other.viewerClaimantId == viewerClaimantId &&
      other.mealTag == mealTag &&
      other.mealLine == mealLine &&
      other.mealStatus == mealStatus &&
      other.mealDinner == mealDinner &&
      other.mealAction == mealAction;

  @override
  int get hashCode => Object.hashAll(<Object?>[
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
    categoryId,
    requestOnly,
    expiresAt,
    claimTotal,
    viewerClaimantId,
    mealTag,
    mealLine,
    mealStatus,
    mealDinner,
    mealAction,
  ]);

  @override
  String toString() => 'Bounty($id, ${status.name}, "$title", $claimCount claims)';
}
