// "N students are looking for this": the open Looking For requests of OTHER students that a listing (or a service)
// of the signed-in student's may answer. The seller is shown them right after posting, and again from a quiet line
// on their own listing's page, with one tap to message each student (features/bounties/presentation/
// looking_for_this.dart). It is the "Already on LCM?" check in the other direction: there a request looks for things
// that may answer it, here a thing looks for the requests it may answer.
//
// The thing is handed in as PLAIN VALUES ([AnswerableThing]: which kind, its id, its title), so the Bounty Board
// never holds a listing or a service (AGENTS.md rule 7): the router hands the listing's page the line, and the page
// tells it only those three things.
//
// THE TWO BUILDS. The server build asks Serverpod (lookingFor.findRequestsFor), which compares meaning and answers
// best first, at most five. The practice copy works it out on the phone from its made-up requests with the strict
// word rule (match_words.dart): a request is listed when the thing's title holds most of the request title's
// meaningful words. One shared word is not enough. When it was built with an embedder's address it compares meaning as
// the server does (practice_meaning.dart, at the seller's bar), and the word rule answers only when that cannot.
//
// A FETCH THAT FAILS SHOWS NOTHING. The answer is then an empty list, the same as "nobody is looking": the prompt and
// the line are extras, and posting never waits for them.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_network.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import 'bounties_providers.dart';
import 'bounty.dart';
import 'bounty_category.dart';
import 'match_words.dart';
import 'practice_meaning.dart';
import 'practice_world.dart';
import 'server_bounties.dart';

/// A listing or a service of the signed-in student's, as the Bounty Board is told of it: whether it is an item or a
/// service, its id, its title (a listing's title; a service's name), and its description.
typedef AnswerableThing = ({BountyKind kind, String id, String title, String details});

/// The most requests listed for one thing (the server's limit too).
const int maxRequestMatches = 5;

/// One open request the thing may answer: the request as the Bounty Board shows it, how well it matched (higher is
/// better), and whether the signed-in student already answered it.
@immutable
class RequestMatch {
  const RequestMatch({required this.request, required this.score, this.claimedByMe = false});

  final Bounty request;
  final int score;

  /// True when the signed-in student already claimed this request (their message is in their Chat Archives).
  final bool claimedByMe;

  @override
  bool operator ==(Object other) =>
      other is RequestMatch && other.request == request && other.score == score && other.claimedByMe == claimedByMe;

  @override
  int get hashCode => Object.hash(request, score, claimedByMe);
}

/// The practice copy's answer: the open requests among [all] at the college [tenantId], not [ownerId]'s own, that a
/// thing titled [thingTitle] may answer by the strict word rule. The highest share of the request's words first, then
/// the newest; at most [maxRequestMatches].
List<RequestMatch> practiceRequestMatches(
  Iterable<Bounty> all, {
  required String thingTitle,
  required String ownerId,
  required String tenantId,
}) {
  final List<RequestMatch> found = <RequestMatch>[
    for (final Bounty b in all)
      if (b.tenantId == tenantId && b.isOpen && b.ownerId != ownerId)
        if (wordRuleScore(b.title, thingTitle) case final int score when score > 0)
          RequestMatch(request: b, score: score, claimedByMe: b.claimedBy(ownerId)),
  ]..sort((RequestMatch a, RequestMatch b) {
      final int byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : b.request.postedAt.compareTo(a.request.postedAt);
    });
  return List<RequestMatch>.unmodifiable(found.take(maxRequestMatches));
}

/// Those of [all] a thing of [ownerId]'s could answer at the college [tenantId]: open, and another student's.
List<Bounty> requestsOpenTo(Iterable<Bounty> all, {required String ownerId, required String tenantId}) => <Bounty>[
      for (final Bounty b in all)
        if (b.tenantId == tenantId && b.isOpen && b.ownerId != ownerId) b,
    ];

/// The requests [thing] may answer, best first, at most five; empty when there are none and when the fetch failed.
/// A page watches it while it is open, so it is asked for once per opening (the server counts each ask as a search);
/// `ref.invalidate` asks again, as the list does after a message was sent.
///
/// The practice copy answers from the requests it holds and follows them (a request claimed, settled or taken down
/// changes the answer at once). Its pretend connection, switched off in Settings, makes this fetch fail too.
final requestMatchesProvider =
    FutureProvider.autoDispose.family<List<RequestMatch>, AnswerableThing>((Ref ref, AnswerableThing thing) async {
  if (usesServer) {
    if (ref.watch(signedInStudentIdProvider) == null) return const <RequestMatch>[];
    final List<RequestMatch>? found = await ref.read(lookingForApiProvider).requestsFor(thing);
    return found ?? const <RequestMatch>[];
  }
  final Account? me = ref.watch(currentAccountProvider);
  if (me == null || me.role.usesDashboardOnly) return const <RequestMatch>[];
  if (demoNetworkFailure(ref.watch(demoConnectionProvider)) != null) return const <RequestMatch>[];
  final List<Bounty> all = ref.watch(allBountiesProvider);
  final PracticeThing? known = ref.watch(practiceWorldProvider).thing?.call(thing.kind, thing.id);
  final List<BountyCategory> categories = ref.watch(allBountyCategoriesProvider);
  final List<ScoredRequest>? byMeaning = await ref.watch(practiceMeaningProvider).requestsFor(
        kind: thing.kind,
        textParts: known?.textParts ?? <String>[thing.title, thing.details],
        wordsTitle: known?.wordsTitle ?? thing.title,
        category: known?.category,
        categoryOf: (Bounty b) => topBountyCategoryId(categories, b.categoryId),
        requests: requestsOpenTo(all, ownerId: me.id, tenantId: me.tenantId),
        bar: sellerBar,
      );
  if (byMeaning != null) {
    return <RequestMatch>[
      for (final ScoredRequest hit in byMeaning)
        RequestMatch(request: hit.request, score: (hit.score * 100).round(), claimedByMe: hit.request.claimedBy(me.id)),
    ];
  }
  return practiceRequestMatches(
    all,
    thingTitle: known?.wordsTitle ?? thing.title,
    ownerId: me.id,
    tenantId: me.tenantId,
  );
});
