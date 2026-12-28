// The Riverpod providers for Looking For posts: the catalogue (the demo posts plus the ones written on this phone),
// what the Bounty Board shows, one post by id, the signed-in student's own posts, and the board's filter.
//
// WHO SEES WHAT (SRS 1.2 tenants, 3.7, 4.1.3, 4.1.4):
//   - a student sees the OPEN posts of their own college on the Bounty Board;
//   - a settled or taken-down post is off the board for good (SRS 3.7: "no longer findable"); its owner still sees
//     it on Account with its status, and anyone who has a chat about it can still open it to see that it is closed;
//   - another college's posts are never shown.
//
// THE TWO BUILDS. The practice copy works all of this out on the phone, from its made-up posts. The server build asks
// Serverpod (server_bounties.dart), which decides who sees what by the same rules: the board is the server's
// searchRequests for the chosen chip, a post's page is the server's getRequest (asked once per opening), and the
// student's own posts are its listMyRequests. The providers below keep their names and shapes in both builds; the
// server build never builds the practice copy's store.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../../auth/data/tenants.dart';
import 'bounties_repository.dart';
import 'bounty.dart';
import 'bounty_category.dart';
import 'demo_bounties.dart';
import 'practice_world.dart';
import 'server_bounties.dart';

/// The moment the app opened, read once, so the demo posts' "3h ago" is measured from one instant. Tests freeze the
/// wall clock, which freezes this too.
final Provider<DateTime> bountiesLaunchTimeProvider = Provider<DateTime>((Ref ref) => ref.read(wallClockProvider)());

/// Where the posts come from: the demo posts, or in the server build the posts fetched from Serverpod
/// (server_bounties.dart), so no made-up post reaches the live app.
final Provider<BountiesRepository> bountiesRepositoryProvider = Provider<BountiesRepository>(
  (Ref ref) => usesServer
      ? FetchedBountiesRepository(ref.watch(serverBountiesByIdProvider).values)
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

  /// Takes the post [id] out for good (the practice dashboard's "Delete for good").
  void remove(String id) => state = List<Bounty>.unmodifiable(state.where((Bounty b) => b.id != id));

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
/// One written here whose 30 days are over reads closed, though the store still has it open: the clock decides, and
/// the practice clock can be set back (practice_expiry.dart).
/// The server build: every post fetched (nothing is written on the phone there).
final Provider<List<Bounty>> allBountiesProvider = Provider<List<Bounty>>((Ref ref) {
  final List<Bounty> stored = usesServer ? const <Bounty>[] : ref.watch(bountyStoreProvider);
  // Looked at each minute, but only a post that ran out since changes the list. Not at all while none can.
  final String ranOut = stored.any((Bounty b) => b.isOpen && b.expiresAt != null)
      ? ref.watch(
          bountiesNowProvider.select(
            (DateTime now) => <String>[
              for (final Bounty b in stored)
                if (b.ranOutAt(now)) b.id,
            ].join(' '),
          ),
        )
      : '';
  final Set<String> over = ranOut.split(' ').toSet();
  final List<Bounty> written = <Bounty>[
    for (final Bounty b in stored)
      over.contains(b.id) ? b.copyWith(status: BountyStatus.takenDown, closedAt: b.expiresAt) : b,
  ];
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
///
/// The server build: the board as the server answered it for the chosen chip, in its order (newest first), open ones.
final Provider<List<Bounty>> openBountiesProvider = Provider<List<Bounty>>((Ref ref) {
  if (usesServer) {
    final List<String> ids = ref.watch(serverBountyBoardProvider.select((BountyListState s) => s.ids));
    final Map<String, Bounty> byId = ref.watch(serverBountiesByIdProvider);
    return List<Bounty>.unmodifiable(<Bounty>[
      for (final String id in ids)
        if (byId[id] case final Bounty b? when b.isOpen) b,
    ]);
  }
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
  services('Services'),

  /// The meals' notes only: asks and trades (2026-12-20). They are not requests, so no request is ever in it.
  meals('Meals');

  const BountyFilter(this.label);

  final String label;

  bool lets(Bounty b) => switch (this) {
    BountyFilter.all => true,
    BountyFilter.items => !b.isMealNote && b.kind == BountyKind.item,
    BountyFilter.services => !b.isMealNote && b.kind == BountyKind.service,
    BountyFilter.meals => b.isMealNote,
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
///
/// The server build: the post as the app holds it (a card first, then its whole page), and watching it OPENS the
/// post: getRequest is asked once while something watches (bountyOpeningProvider, which also says whether it is still
/// loading, gone or did not come), and it is the server that decides who may see what. It is "autoDispose": once
/// nothing watches it (the page was closed) it is thrown away, so the next opening asks again, and a redraw of an open
/// page never does.
final bountyByIdProvider = Provider.autoDispose.family<Bounty?, String>((Ref ref, String id) {
  if (usesServer) {
    if (ref.watch(signedInStudentIdProvider) == null) return null;
    ref.watch(bountyOpeningProvider(id));
    return ref.watch(serverBountiesByIdProvider.select((Map<String, Bounty> all) => all[id]));
  }
  final Account? me = ref.watch(currentAccountProvider);
  if (me == null || me.role.usesDashboardOnly) return null;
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
///
/// The server build: the server's list of the student's posts (listMyRequests), every state, in the same order.
final Provider<List<Bounty>> myBountiesProvider = Provider<List<Bounty>>((Ref ref) {
  final Account? me = ref.watch(currentAccountProvider);
  if (me == null) return const <Bounty>[];
  final List<Bounty> mine =
      (usesServer ? _serverMine(ref) : <Bounty>[
        for (final Bounty b in ref.watch(allBountiesProvider))
          if (b.ownerId == me.id && b.tenantId == me.tenantId) b,
      ])..sort((Bounty a, Bounty b) {
        if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
        return b.postedAt.compareTo(a.postedAt);
      });
  return List<Bounty>.unmodifiable(mine);
});

/// The server build's list of the student's own posts, in the server's order.
List<Bounty> _serverMine(Ref ref) {
  final List<String> ids = ref.watch(serverMyBountiesProvider.select((BountyListState s) => s.ids));
  final Map<String, Bounty> byId = ref.watch(serverBountiesByIdProvider);
  return <Bounty>[for (final String id in ids) ?byId[id]];
}

/// "Now" for the posts' "3h ago": read again after every write and once a minute (like the chats' clock).
final Provider<DateTime> bountiesNowProvider = Provider<DateTime>((Ref ref) {
  // The practice copy's writes; the server build never builds that store (its writes change no date here).
  if (!usesServer) ref.watch(bountyStoreProvider);
  final DateTime now = ref.watch(demoClockProvider)();
  // invalidateSelf throws this value away, so the next read works it out afresh.
  final Timer tick = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(tick.cancel);
  return now;
});

/// Every category a post may be filed under, retired ones too, so an old post keeps its name (empty in the server build
/// until the list comes).
final Provider<List<BountyCategory>> allBountyCategoriesProvider = Provider<List<BountyCategory>>(
  (Ref ref) => usesServer
      ? ref.watch(serverBountyCategoriesProvider)
      : ref.watch(practiceWorldProvider).categories?.call(ref) ?? const <BountyCategory>[],
);

/// The categories the post form offers: every open category of every board, grouped by board, each top-level one
/// followed by those under it.
final Provider<List<BountyCategory>> bountyCategoriesProvider = Provider<List<BountyCategory>>(
  (Ref ref) => offeredBountyCategories(ref.watch(allBountyCategoriesProvider)),
);

/// The name of the category [id] (retired ones too, so an old post keeps its name), or null when the app does not
/// know it.
final bountyCategoryLabelProvider = Provider.family<String?, String?>(
  (Ref ref, String? id) => bountyCategoryById(ref.watch(allBountyCategoriesProvider), id)?.label,
);

/// The post [id] for its edit form (and the settle page), which reads it once when it opens: the practice copy's at
/// once; in the server build the whole page, fetched first when the app does not hold it whole (an edit address
/// pasted at app start, or a post of the student's whose page was never opened). The form waits for it.
final bountyToEditProvider = FutureProvider.autoDispose.family<Bounty?, String>((Ref ref, String id) async {
  if (!usesServer) return ref.read(bountyByIdProvider(id));
  return ref.read(serverBountiesProvider.notifier).whole(id);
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
