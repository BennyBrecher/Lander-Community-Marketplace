// The Riverpod providers for Looking For posts: the catalogue (the demo posts plus the ones written on this phone),
// what the Bounty Board shows, one post by id, the signed-in student's own posts, and the board's filter.
//
// WHO SEES WHAT (SRS 1.2 tenants, 3.7, 4.1.3, 4.1.4):
//   - a student sees the OPEN posts of their own college on the Bounty Board;
//   - a settled or taken-down post is off the board for good (SRS 3.7: "no longer findable"); its owner still sees
//     it on Account with its status, and anyone who has a chat about it can still open it to see that it is closed;
//   - another college's posts are never shown.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../../auth/data/tenants.dart';
import 'bounties_repository.dart';
import 'bounty.dart';
import 'demo_bounties.dart';

/// The moment the app opened, read once, so the demo posts' "3h ago" is measured from one instant. Tests freeze the
/// wall clock, which freezes this too.
final Provider<DateTime> bountiesLaunchTimeProvider = Provider<DateTime>((Ref ref) => ref.read(wallClockProvider)());

/// Where the posts come from: the demo posts, or in the server build none yet (Looking For has no server half), so no
/// made-up post reaches the live app. Later the AWS-backed repository replaces the server side.
final Provider<BountiesRepository> bountiesRepositoryProvider = Provider<BountiesRepository>(
  (Ref ref) => usesServer
      ? const NotConnectedBountiesRepository()
      : DemoBountiesRepository(launchedAt: ref.watch(bountiesLaunchTimeProvider)),
);

/// Posts written on this phone since the app opened, newest first: the ones posted here, and a copy of every post
/// claimed, edited, settled or taken down here (that copy wins over the demo one; see [allBountiesProvider]).
///
/// IN MEMORY ONLY, like posted listings: there is no backend yet, so this is the pretend server's store, and it is
/// gone when LCM closes (signing out keeps it, so you can sign in as another student and claim your own post). Screens
/// never call [put]; they go through BountyWrites (bounty_writes.dart), which checks the connection, who is asking
/// and the rules first.
class BountyStore extends Notifier<List<Bounty>> {
  int _made = 0;

  @override
  List<Bounty> build() => const <Bounty>[];

  /// Puts [bounty] at the front. A post with the same id replaces the old one.
  void put(Bounty bounty) {
    state = List<Bounty>.unmodifiable(<Bounty>[bounty, ...state.where((Bounty b) => b.id != bounty.id)]);
  }

  /// An id no post uses yet: "lf-new-1", "lf-new-2", ...
  String nextId() {
    _made += 1;
    return 'lf-new-$_made';
  }
}

final NotifierProvider<BountyStore, List<Bounty>> bountyStoreProvider = NotifierProvider<BountyStore, List<Bounty>>(
  BountyStore.new,
);

/// Every post of every college in every status: the ones written here first, then the demo ones not written here.
final Provider<List<Bounty>> allBountiesProvider = Provider<List<Bounty>>((Ref ref) {
  final List<Bounty> written = ref.watch(bountyStoreProvider);
  final Set<String> writtenIds = <String>{for (final Bounty b in written) b.id};
  return List<Bounty>.unmodifiable(<Bounty>[
    ...written,
    ...ref.watch(bountiesRepositoryProvider).all().where((Bounty b) => !writtenIds.contains(b.id)),
  ]);
});

/// The signed-in student's college. Nobody signed in only happens on the login screen; Lander stands in then.
final Provider<String> bountyTenantIdProvider = Provider<String>(
  (Ref ref) => ref.watch(currentAccountProvider)?.tenantId ?? landerCollegeId,
);

/// The posts on the Bounty Board: the OPEN ones of the student's college, newest first (SRS 3.7, Post A Bounty: "All
/// Users who view the Bounty Board can now find your LFL posted").
final Provider<List<Bounty>> openBountiesProvider = Provider<List<Bounty>>((Ref ref) {
  final String tenant = ref.watch(bountyTenantIdProvider);
  final List<Bounty> open = <Bounty>[
    for (final Bounty b in ref.watch(allBountiesProvider))
      if (b.tenantId == tenant && b.isOpen) b,
  ]..sort((Bounty a, Bounty b) => b.postedAt.compareTo(a.postedAt));
  return List<Bounty>.unmodifiable(open);
});

/// What the board's chips choose: every post, items only, or services only.
enum BountyFilter {
  all('All'),
  items('Items'),
  services('Services');

  const BountyFilter(this.label);

  final String label;

  bool lets(Bounty b) => switch (this) {
    BountyFilter.all => true,
    BountyFilter.items => b.kind == BountyKind.item,
    BountyFilter.services => b.kind == BountyKind.service,
  };
}

class BountyFilterChoice extends Notifier<BountyFilter> {
  @override
  BountyFilter build() => BountyFilter.all;

  void choose(BountyFilter filter) => state = filter;
}

final NotifierProvider<BountyFilterChoice, BountyFilter> bountyFilterProvider =
    NotifierProvider<BountyFilterChoice, BountyFilter>(BountyFilterChoice.new);

/// The notes the board pins up: the open posts the chosen chip lets through.
final Provider<List<Bounty>> boardBountiesProvider = Provider<List<Bounty>>((Ref ref) {
  final BountyFilter filter = ref.watch(bountyFilterProvider);
  return List<Bounty>.unmodifiable(<Bounty>[
    for (final Bounty b in ref.watch(openBountiesProvider))
      if (filter.lets(b)) b,
  ]);
});

/// One post by id, for its full-screen page, or null when the signed-in student may not see it: posts of another
/// college, and closed posts of someone else that the student never claimed, are not theirs to open.
final bountyByIdProvider = Provider.family<Bounty?, String>((Ref ref, String id) {
  final Account? me = ref.watch(currentAccountProvider);
  if (me == null || me.role.isAdmin) return null;
  for (final Bounty b in ref.watch(allBountiesProvider)) {
    if (b.id != id) continue;
    if (b.tenantId != me.tenantId) return null;
    if (b.isOpen || b.ownerId == me.id || b.claimedBy(me.id)) return b;
    return null;
  }
  return null;
});

/// The signed-in student's own posts, open ones first, each group newest first (SRS 4.1.4, owner management: "the
/// Looking For requests they own, along with each entry's current status").
final Provider<List<Bounty>> myBountiesProvider = Provider<List<Bounty>>((Ref ref) {
  final Account? me = ref.watch(currentAccountProvider);
  if (me == null) return const <Bounty>[];
  final List<Bounty> mine =
      <Bounty>[
        for (final Bounty b in ref.watch(allBountiesProvider))
          if (b.ownerId == me.id && b.tenantId == me.tenantId) b,
      ]..sort((Bounty a, Bounty b) {
        if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
        return b.postedAt.compareTo(a.postedAt);
      });
  return List<Bounty>.unmodifiable(mine);
});

/// "Now" for the posts' "3h ago": read again after every write and once a minute (like the chats' clock).
final Provider<DateTime> bountiesNowProvider = Provider<DateTime>((Ref ref) {
  ref.watch(bountyStoreProvider);
  final DateTime now = ref.watch(demoClockProvider)();
  // invalidateSelf throws this value away, so the next read works it out afresh.
  final Timer tick = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(tick.cancel);
  return now;
});

/// How long ago [at] was, short enough for a note's last lines: "just now", "40m ago", "3h ago", "2d ago" (the
/// first build wrote "40 min ago", which was cut on a note beside a long name).
String postedAgo(DateTime at, DateTime now) {
  final Duration ago = now.difference(at);
  if (ago.inMinutes < 1) return 'just now';
  if (ago.inHours < 1) return '${ago.inMinutes}m ago';
  if (ago.inDays < 1) return '${ago.inHours}h ago';
  return '${ago.inDays}d ago';
}
