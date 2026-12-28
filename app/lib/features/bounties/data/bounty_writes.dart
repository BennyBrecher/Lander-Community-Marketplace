// Every change to a Looking For post goes through here: posting, editing and taking down (the owner's), claiming
// (another student's), and settling with a rating (the owner's). Each one answers with an Outcome (SRS 4.4, "Request
// outcomes"): Succeeded, Invalid (a sentence per field), NotAllowed, or Failed.
//
// It plays the part of the server the app does not have yet, in the order a server would work:
//   1. the request has to get through: the demo connection (Settings → Demo controls) can stop it;
//   2. the person asking has to be allowed (SRS 5.2): only a student posts or claims, nobody claims their own post,
//      only the owner edits, settles or takes a post down;
//   3. the post has to exist in the student's college and still be open. This is where two people acting at once
//      are kept apart (SRS 6.2, "competing claims"): any number of students may claim an open post (the owner picks
//      one when settling), but once it is settled or taken down every later claim, and a second settle, is refused
//      with a sentence that says why, and nothing changes;
//   4. what was typed must pass the same rules the form checks (bounty_draft.dart);
//   5. only then does the store change.
//
// THE TWO BUILDS. [BountyWrites] below is the practice copy's pretend server, and answers at once. [LookingForWrites]
// is the interface both builds fill in, each method answering LATER (a Future), because a real request goes to a
// server and back: [PracticeLookingForWrites] here hands each call to [BountyWrites], and ServerLookingForWrites
// (server_bounties.dart) sends it to Serverpod. Screens that should work in both builds read
// [lookingForWritesProvider]; [bountyWritesProvider] stays the practice copy's own.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_network.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/router/route_paths.dart';
import '../../auth/data/account.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../../messages/data/messages_repository.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/data/post_notifications.dart';
import '../../notifications/data/rating_notifications.dart';
import '../../settings/data/notification_settings.dart';
import 'bounties_providers.dart';
import 'bounty.dart';
import 'bounty_chat.dart';
import 'bounty_draft.dart';
import 'practice_expiry.dart';
import 'server_bounties.dart';
import 'simulated_claims.dart';

/// The field names the settle outcome files its sentences under.
const String settleClaimantField = 'claimant';
const String settleStarsField = 'stars';
const String settleTextField = 'body';

/// What the settle page says when staff removed the requester's earlier rating of the chosen student: the settle goes
/// through, but no rating is added (the server answers the same and throws nothing). [reason] is staff's.
String settleRatingRemovedWords(String name, String? reason) {
  final String why = (reason ?? '').trim();
  final String said = why.isEmpty ? '' : ' Their reason: ${RegExp(r'[.!?]$').hasMatch(why) ? why : '$why.'}';
  return 'Staff removed your earlier rating of $name, so settling adds no rating.$said';
}

class BountyWrites {
  BountyWrites(this._ref);

  final Ref _ref;

  DateTime get _now => _ref.read(demoClockProvider)();

  Failed? get _networkFailure => demoNetworkFailure(_ref.read(demoConnectionProvider));

  Account? get _me => _ref.read(currentAccountProvider);

  BountyStore get _store => _ref.read(bountyStoreProvider.notifier);

  /// The post [id] as the store holds it NOW, in the signed-in student's college, or null. Read fresh on every
  /// write, so a write always meets the latest state (what makes the SRS 6.2 checks work).
  Bounty? _find(String id) {
    final String? tenant = _me?.tenantId;
    for (final Bounty b in _ref.read(allBountiesProvider)) {
      if (b.id == id && b.tenantId == tenant) return b;
    }
    return null;
  }

  /// Why the signed-in person may not post or claim, or null when they may.
  NotAllowed? get _notAStudent {
    final Account? me = _me;
    if (me == null || me.role.usesDashboardOnly) {
      return const NotAllowed('Looking For posts are for students. Sign in with a student account.');
    }
    return null;
  }

  static Invalid _invalid(Map<BountyField, String> problems) =>
      Invalid(<String, String>{for (final MapEntry<BountyField, String> p in problems.entries) p.key.name: p.value});

  /// Why [b] takes no more claims or changes, said to someone other than its owner, or null while it is open.
  static NotAllowed? _closed(Bounty b) => switch (b.status) {
    BountyStatus.open => null,
    BountyStatus.settled => NotAllowed('${b.ownerName} already settled this request, so it takes no more claims.'),
    // One with an end may have run out, or LCM staff closed it: the server's sentence, which holds for all three.
    BountyStatus.takenDown when b.expiresAt != null =>
      const NotAllowed('This request is no longer open, so it takes no more claims.'),
    BountyStatus.takenDown => NotAllowed('${b.ownerName} took this request down, so it takes no more claims.'),
  };

  /// Posts [draft] as a new Looking For post by the signed-in student, in their college, on the Bounty Board at once
  /// (SRS 3.7, Post A Bounty). Succeeded carries the new id.
  Outcome post(BountyDraft draft) {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final NotAllowed? refused = _notAStudent;
    if (refused != null) return refused;
    final Map<BountyField, String> problems = draft.problems();
    if (problems.isNotEmpty) return _invalid(problems);
    final Account me = _me!;
    final Bounty posted = Bounty(
      id: _store.nextId(),
      ownerId: me.id,
      ownerName: me.displayName,
      tenantId: me.tenantId,
      kind: draft.kind!,
      title: draft.title.trim(),
      details: draft.details.trim(),
      budget: draft.budgetDollars!,
      postedAt: _now,
      categoryId: draft.categoryId,
      expiresAt: _now.add(practiceRequestLife),
    );
    _store.put(posted);
    // Demo only: a simulated student claims it a few seconds later, so settling and rating can be shown on one phone.
    _ref.read(simulatedClaimsProvider).claimSoon(posted);
    return Succeeded(id: posted.id);
  }

  /// Saves [draft] over the post [id] (SRS 4.1.4: the owner's editing controls). Only its owner may, while it is open.
  Outcome saveEdit(String id, BountyDraft draft) {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Bounty? before = _find(id);
    if (before == null) return const NotAllowed('This request is no longer on LCM.');
    if (before.ownerId != _me?.id) return const NotAllowed('Only the student who posted this request can change it.');
    if (!before.isOpen) return const NotAllowed('This request is closed, so it cannot be changed.');
    final Map<BountyField, String> problems = draft.problems();
    if (problems.isNotEmpty) return _invalid(problems);
    _store.put(
      before.copyWith(
        kind: draft.kind,
        title: draft.title.trim(),
        details: draft.details.trim(),
        budget: draft.budgetDollars,
        categoryId: draft.categoryId,
      ),
    );
    return Succeeded(id: id);
  }

  /// Records the signed-in student's claim on the post [id] (SRS 3.7, Claiming A Bounty). The claim's message is sent
  /// right after, tagged as a bounty, by the messages feature; that message is what tells the requester. Claiming
  /// again is fine and changes nothing (the second message joins the same chat).
  Outcome claim(String id) {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final NotAllowed? refused = _notAStudent;
    if (refused != null) return refused;
    final Account me = _me!;
    final Bounty? b = _find(id);
    if (b == null) return const NotAllowed("This request is not on your college's Bounty Board.");
    if (b.ownerId == me.id) return const NotAllowed('This is your own request, so there is nobody to claim it from.');
    final NotAllowed? closed = _closed(b);
    if (closed != null) return closed;
    if (b.claimedBy(me.id)) return Succeeded(id: id);
    _store.put(
      b.copyWith(
        claims: <BountyClaim>[
          ...b.claims,
          BountyClaim(claimantId: me.id, claimantName: me.displayName, at: _now),
        ],
      ),
    );
    return Succeeded(id: id);
  }

  /// A simulated student's claim (Settings → Demo controls → Simulated students). It is "someone else's phone", so
  /// the demo connection does not stop it; the same open-post rule does. True when the claim was recorded.
  bool claimAsSimulated(String id, Account claimant) {
    Bounty? b;
    for (final Bounty x in _ref.read(allBountiesProvider)) {
      if (x.id == id) b = x;
    }
    if (b == null || !b.isOpen || b.ownerId == claimant.id || b.claimedBy(claimant.id)) return false;
    _store.put(
      b.copyWith(
        claims: <BountyClaim>[
          ...b.claims,
          BountyClaim(claimantId: claimant.id, claimantName: claimant.displayName, at: _now),
        ],
      ),
    );
    return true;
  }

  /// Settles the post [id] with [claimantId], one of the students who claimed it, and gives them [stars] (1 to 5)
  /// and, if the requester wrote any, [body] (at most 300 characters) (SRS 3.7, Settle A Bounty: "The LFL post is
  /// immediately changed to 'Unbrowsable' and the User's ratings are updated as well"). One voice (rules approved
  /// 2026-12-14): a requester who rated that student before replaces their earlier rating; one whose earlier rating
  /// staff removed cannot rate them again, so the settle goes through with no rating added (no stars are needed
  /// then, and the removed rating stays removed). The post leaves the board at once, and the student who helped is
  /// told that it was settled with them, and how they were rated.
  Outcome settle(String id, {required String? claimantId, required int? stars, String? body}) {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    final Bounty? b = _find(id);
    if (me == null || b == null) return const NotAllowed('This request is no longer on LCM.');
    if (b.ownerId != me.id) return const NotAllowed('Only the student who posted this request can settle it.');
    if (b.status == BountyStatus.settled) return const NotAllowed('This request was already settled.');
    if (b.status == BountyStatus.takenDown) {
      return const NotAllowed('This request was taken down, so it cannot be settled.');
    }
    // No rating can be added for a student whose earlier rating from this requester staff removed.
    final RatingsStore ratings = _ref.read(ratingsStoreProvider.notifier);
    final bool removed = claimantId != null && ratings.isRemoved(me.id, claimantId);
    final Map<String, String> problems = <String, String>{
      if (claimantId == null || !b.claimedBy(claimantId)) settleClaimantField: 'Choose the student who helped you.',
      if (!removed && (stars == null || stars < lowestStars || stars > highestStars))
        settleStarsField: 'Choose how many stars to give, from 1 to 5.',
      if (ratingTextLength(body ?? '') > ratingTextMax) settleTextField: 'Keep the text to $ratingTextMax characters.',
    };
    if (problems.isNotEmpty) return Invalid(problems);
    final BountyClaim helper = b.claims.firstWhere((BountyClaim c) => c.claimantId == claimantId);
    final DateTime now = _now;
    _store.put(
      b.copyWith(
        status: BountyStatus.settled,
        settledWithId: helper.claimantId,
        settledWithName: helper.claimantName,
        stars: removed ? null : stars,
        closedAt: now,
      ),
    );
    if (!removed) {
      ratings.add(
        Rating(
          raterId: me.id,
          ratedId: helper.claimantId,
          stars: stars!,
          bountyId: id,
          at: now,
          body: tidyRatingText(body),
          basedOnTitle: b.title,
        ),
      );
    }
    final NotificationsStore notes = _ref.read(notificationsStoreProvider.notifier);
    // That it was settled with them names the requester; the rating itself never says who wrote it (rule 6).
    notes.raise(
      recipientId: helper.claimantId,
      kind: NotificationKind.lookingFor,
      title: '${me.displayName} settled their Looking For post with\u00A0you',
      body: b.title,
      route: RoutePaths.bounty(id),
      actorId: me.id,
    );
    if (!removed) notes.studentRated(studentId: helper.claimantId, stars: stars!, postTitle: b.title);
    return Succeeded(id: id);
  }

  /// Takes the post [id] off the board without settling it (SRS 4.1.4: the owner's delisting control). Only its
  /// owner may, while it is open.
  Outcome takeDown(String id) {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Bounty? b = _find(id);
    if (b == null) return const NotAllowed('This request is no longer on LCM.');
    if (b.ownerId != _me?.id) return const NotAllowed('Only the student who posted this request can take it down.');
    if (!b.isOpen) return const NotAllowed('This request is already closed.');
    final DateTime now = _now;
    // A post with an end ends now, as on the server: closed is closed, whoever or whatever closed it.
    _store.put(b.copyWith(status: BountyStatus.takenDown, closedAt: now, expiresAt: b.expiresAt == null ? null : now));
    return const Succeeded();
  }

  /// Puts the post [id] on the board for 30 days from now (the server's renewMyRequest): an open one, one its owner
  /// took down, one that ran out, or one LCM staff closed. What the bell said about staff closing it is no longer
  /// true and goes; what it said about its end goes by itself (practice_expiry.dart). Only its owner may, and not once
  /// settled.
  Outcome renew(String id) {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Bounty? b = _find(id);
    if (b == null) return const NotAllowed('This request is no longer on LCM.');
    if (b.ownerId != _me?.id) return const NotAllowed('Only the student who posted this request can renew it.');
    if (b.status == BountyStatus.settled) {
      return const NotAllowed('This request was settled, so it cannot be renewed.');
    }
    if (!b.canRenew) return const NotAllowed(practiceHasNoExpiryWords);
    _store.put(b.copyWith(status: BountyStatus.open, expiresAt: _now.add(practiceRequestLife)));
    _ref.read(notificationsStoreProvider.notifier).dropStaffTookDown(RoutePaths.bounty(id));
    return Succeeded(id: id);
  }

  /// LCM staff close the open post [id] on the practice dashboard. The dashboard has already asked who may.
  void closeAsStaff(String id) {
    for (final Bounty b in _ref.read(allBountiesProvider)) {
      if (b.id != id || !b.isOpen) continue;
      _store.put(b.copyWith(status: BountyStatus.takenDown, closedAt: _now, expiresAt: _now));
      return;
    }
  }
}

/// The one [BountyWrites]: the PRACTICE copy's pretend server. Screens call
/// `ref.read(bountyWritesProvider).post(draft)` and so on. The server build never reaches it once the screens read
/// [lookingForWritesProvider].
final Provider<BountyWrites> bountyWritesProvider = Provider<BountyWrites>(BountyWrites.new);

// ─── Both builds ──────────────────────────────────────────────────────────────

/// What settling answered: the outcome, and whether a rating was written. [ratingNote] is the sentence to show when
/// none was because staff removed the requester's earlier rating of that student (the settle still went through).
/// [bounty] is the post as the server now has it (server build only).
@immutable
class SettleAnswer {
  const SettleAnswer(this.outcome, {this.ratingWritten = false, this.ratingNote, this.bounty});

  final Outcome outcome;
  final bool ratingWritten;
  final String? ratingNote;
  final Bounty? bounty;
}

/// Every change to a Looking For post, in both builds. Each answers with an Outcome.
abstract interface class LookingForWrites {
  /// Posts [draft]. [answerCheckId] is the "Already on LCM?" check shown just before (server build), which the
  /// server links to the post. Succeeded carries the new id.
  Future<Outcome> post(BountyDraft draft, {String? answerCheckId});

  /// Saves [draft] over the owner's open post [id].
  Future<Outcome> saveEdit(String id, BountyDraft draft);

  /// Claims the post [id] with [text], the claim's first message to its requester (SRS 3.7, Claiming A Bounty).
  /// Succeeded carries the CONVERSATION's id, which the message sheet's "Open chat" opens (RoutePaths.chat). Claiming
  /// again adds no claim; its words go into the same chat.
  Future<Outcome> claim(String id, {required String text});

  /// Settles the owner's post [id] with [claimantId] and [stars] (null allowed when staff removed the requester's
  /// earlier rating of that student) and [body].
  Future<SettleAnswer> settle(String id, {required String? claimantId, required int? stars, String? body});

  /// Takes the owner's open post [id] off the board without settling it.
  Future<Outcome> takeDown(String id);

  /// Puts the owner's post [id], open or closed without settling, on the board for 30 days from now.
  Future<Outcome> renew(String id);
}

/// The practice copy's [LookingForWrites]: each call is [BountyWrites]'s, answered at once (the `async` word only
/// wraps it in the Future the interface asks for). Its simulated claim and made-up notices stay where they are.
class PracticeLookingForWrites implements LookingForWrites {
  PracticeLookingForWrites(this._ref);

  final Ref _ref;

  BountyWrites get _writes => _ref.read(bountyWritesProvider);

  @override
  Future<Outcome> post(BountyDraft draft, {String? answerCheckId}) async => _writes.post(draft);

  @override
  Future<Outcome> saveEdit(String id, BountyDraft draft) async => _writes.saveEdit(id, draft);

  /// Records the claim, then sends [text] through the messages feature, tagged as a bounty: the same two steps the
  /// message sheet takes in the practice copy today.
  @override
  Future<Outcome> claim(String id, {required String text}) async {
    if (text.trim().isEmpty) return const Invalid(<String, String>{messageTextField: 'Write a message first.'});
    final Outcome claimed = _writes.claim(id);
    if (!claimed.succeeded) return claimed;
    Bounty? b;
    for (final Bounty x in _ref.read(allBountiesProvider)) {
      if (x.id == id) b = x;
    }
    if (b == null) return const NotAllowed('This request is no longer on LCM.');
    return _ref
        .read(messagesWritesProvider)
        .send(peerId: b.ownerId, peerName: b.ownerName, subject: bountyChatSubject(b), text: text, bounty: true)
        .outcome;
  }

  @override
  Future<SettleAnswer> settle(String id, {required String? claimantId, required int? stars, String? body}) async {
    final Account? me = _ref.read(currentAccountProvider);
    final RatingsStore ratings = _ref.read(ratingsStoreProvider.notifier);
    final bool removed = me != null && claimantId != null && ratings.isRemoved(me.id, claimantId);
    String? name;
    for (final Bounty b in _ref.read(allBountiesProvider)) {
      if (b.id != id) continue;
      for (final BountyClaim c in b.claims) {
        if (c.claimantId == claimantId) name = c.claimantName;
      }
    }
    final Outcome outcome = _writes.settle(id, claimantId: claimantId, stars: stars, body: body);
    if (!outcome.succeeded) return SettleAnswer(outcome);
    return SettleAnswer(
      outcome,
      ratingWritten: !removed,
      ratingNote: removed
          ? settleRatingRemovedWords(name ?? 'this student', ratings.between(me.id, claimantId)?.removedReason)
          : null,
    );
  }

  @override
  Future<Outcome> takeDown(String id) async => _writes.takeDown(id);

  @override
  Future<Outcome> renew(String id) async => _writes.renew(id);
}

/// The one [LookingForWrites]: the practice copy's, or in the server build Serverpod's. Screens call
/// `await ref.read(lookingForWritesProvider).post(draft)` and so on.
final Provider<LookingForWrites> lookingForWritesProvider = Provider<LookingForWrites>(
  (Ref ref) => usesServer ? ServerLookingForWrites(ref) : PracticeLookingForWrites(ref),
);
