// The Riverpod providers for services (businesses): the catalogue, what each kind of person may see of it, the
// corkboard's filters, bookmarked services, the signed-in student's own services, and the admins' views.
//
// Everything here is about businesses only. The listings' bookmarks live in the listings feature; the bookmarked
// business ids live HERE, under their own storage key, so the two never share data (AGENTS.md rule 7).
//
// WHO SEES WHAT (SRS 1.2 tenants, 3.4, 4.1.3, 4.1.4):
//   - a student BROWSES (Service Hub, search) the Available services of their own college;
//   - a student can still OPEN a delisted service of their college for 30 days, through a bookmark;
//   - an owner sees all their own services, whatever the status, on Account;
//   - college staff see their own college's services in the admin dashboard, a developer every college's.
//
// THE TWO BUILDS. The practice copy works all of this out on the phone, from its made-up services. The server build
// asks Serverpod (server_services.dart): the Service Hub is the server's browse, with the server's spotlight; one
// service's page is the server's getService (which also decides who may open it); the student's own services come
// from their business dashboard's answer (getMyBusiness); bookmarks are the server's (server_service_bookmarks.dart).
// The providers below keep their names and shapes in both builds, so the screens are the same.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/server_bookmarks.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/storage/preferences.dart';
import '../../auth/data/account.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../../auth/data/tenants.dart';
import '../../notifications/data/notifications_repository.dart';
import 'business.dart';
import 'businesses_repository.dart';
import 'my_business.dart';
import 'my_business_providers.dart';
import 'server_service_bookmarks.dart';
import 'server_services.dart';
import 'service_ratings_providers.dart';

// ─── The catalogue ────────────────────────────────────────────────────────────

/// When the app was opened, by the wall clock. The demo business owner's services are dated back from it ("unlisted
/// 12 days ago"), so they read the same on any day. Read once: it does not move when the demo clock jumps ahead,
/// which is what lets the jump carry an unlisted service past its 30 days. (The listings keep a launch time of
/// their own; the two worlds never share one.)
final Provider<DateTime> servicesLaunchTimeProvider = Provider<DateTime>((Ref ref) => ref.read(wallClockProvider)());

/// Where businesses come from: the demo data, or in the server build the services fetched from Serverpod
/// (server_services.dart). No made-up service reaches the live app.
final Provider<BusinessesRepository> businessesRepositoryProvider = Provider<BusinessesRepository>(
  (Ref ref) => usesServer
      ? FetchedBusinessesRepository(
          hub: ref.watch(serverHubBusinessesProvider),
          byId: ref.watch(serverBusinessesByIdProvider),
        )
      : DemoBusinessesRepository(launchedAt: ref.watch(servicesLaunchTimeProvider)),
);

/// The kinds of service the chips, the board and the service form offer: the practice copy's seven, or in the server
/// build the server's service categories that are not retired, in the server's order (empty until they come).
final Provider<List<BusinessCategory>> serviceCategoriesProvider = Provider<List<BusinessCategory>>(
  (Ref ref) => usesServer
      ? offeredServiceCategories(ref.watch(serverServiceCategoriesProvider))
      : BusinessCategory.values,
);

/// Services written from this phone since the app started, newest first: the ones created here, and a copy of every
/// service edited, reviewed or delisted here (that copy then wins over the repository's; see allBusinessesProvider).
///
/// IN MEMORY ONLY. There is no backend yet, so this is the pretend server's store: everything in it is gone when the
/// app is closed. Screens never call `add`; they go through ServiceWrites (service_writes.dart), which checks the
/// connection, who is asking and the rules first.
class ServiceStore extends Notifier<List<Business>> {
  @override
  List<Business> build() => const <Business>[];

  /// Puts [business] at the front. A business with the same id replaces the old one.
  void add(Business business) {
    state = List<Business>.unmodifiable(<Business>[
      business,
      ...state.where((Business b) => b.id != business.id),
    ]);
  }

  /// An id no service uses yet: "svc-1", "svc-2", ...
  String nextId() => 'svc-${state.where((Business b) => b.id.startsWith('svc-')).length + 1}';
}

final NotifierProvider<ServiceStore, List<Business>> serviceStoreProvider =
    NotifierProvider<ServiceStore, List<Business>>(ServiceStore.new);

/// Every business of every college in every status: the ones written on this phone first, then the repository's.
/// A business written here (edited, reviewed, delisted) is kept under its own id, so this copy wins.
///
/// The server build never builds the practice copy's store: nothing is written on the phone there.
final Provider<List<Business>> allBusinessesProvider = Provider<List<Business>>((Ref ref) {
  final List<Business> written = usesServer ? const <Business>[] : ref.watch(serviceStoreProvider);
  final Set<String> writtenIds = <String>{for (final Business b in written) b.id};
  return List<Business>.unmodifiable(<Business>[
    ...written,
    ...ref.watch(businessesRepositoryProvider).all().where((Business b) => !writtenIds.contains(b.id)),
  ]);
});

/// "What time is it now?" for the services side: the demo clock (the real time plus Settings' "Jump ahead 31
/// days"), read from core/demo and never from the listings' clock, so the two worlds stay apart.
///
/// It is worked out again when the clock jumps (which is what moves a delisted service through its 30 days in a
/// demo), after every write (so a service delisted a moment ago never counts from an older "now"), and once a
/// minute. Only the pages that count days (Bookmarks' Services tab, the admin dashboard) watch it.
final Provider<DateTime> servicesNowProvider = Provider<DateTime>((Ref ref) {
  // The practice copy's writes; the server build never builds that store (its writes change no date here).
  if (!usesServer) ref.watch(serviceStoreProvider);
  final DateTime now = ref.watch(demoClockProvider)();
  // invalidateSelf throws this value away, so the next read works it out afresh.
  final Timer tick = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(tick.cancel);
  return now;
});

/// The signed-in student's college. Nobody signed in only happens on the login screen; Lander stands in then.
final Provider<String> serviceTenantIdProvider =
    Provider<String>((Ref ref) => ref.watch(currentAccountProvider)?.tenantId ?? landerCollegeId);

/// The services a student can BROWSE (the Service Hub, search): Available ones of their own college. A service
/// waiting for review, turned down or delisted, and every other college's, never shows (SRS 4.1.3: "an unavailable
/// service shall not appear in the hub at all").
///
/// The server build: the hub's services as the server answered them (it chose them by the same rule).
final Provider<List<Business>> browsableBusinessesProvider = Provider<List<Business>>((Ref ref) {
  if (usesServer) return ref.watch(serverHubBusinessesProvider);
  final String tenant = ref.watch(serviceTenantIdProvider);
  return List<Business>.unmodifiable(
    ref.watch(allBusinessesProvider).where((Business b) => b.tenantId == tenant && b.isAvailable),
  );
});

/// The services a student can still OPEN from a bookmark: Available ones of their college, and delisted ones inside
/// their 30 days (SRS 3.4: "still openable by any users who had the service bookmarked for the next 30 days").
final Provider<List<Business>> openableBusinessesProvider = Provider<List<Business>>((Ref ref) {
  final String tenant = ref.watch(serviceTenantIdProvider);
  final DateTime now = ref.watch(servicesNowProvider);
  return List<Business>.unmodifiable(
    ref.watch(allBusinessesProvider).where(
          (Business b) =>
              b.tenantId == tenant &&
              (b.isAvailable || (b.status == BusinessStatus.unlisted && !b.isPurgedAt(now))),
        ),
  );
});

/// One service by id, for its flyer, or null when the signed-in person may not see it: what a student can open
/// (above), plus their OWN services whatever the status (so an owner can look at one waiting for review), and, for
/// an admin, any service of a college they administer. A service delisted more than 30 days ago is gone for all.
///
/// The server build: the service as the app holds it (a card first, then its whole page), and watching it OPENS the
/// service: getService is asked once while something watches (serviceOpeningProvider), and it is the server that
/// decides who may see what. It is "autoDispose": once nothing watches it (the page was closed) it is thrown away, so
/// the next opening asks again, and a redraw of an open page never does.
final businessByIdProvider = Provider.autoDispose.family<Business?, String>((Ref ref, String id) {
  if (usesServer) {
    ref.watch(serviceOpeningProvider(id));
    final Business? held = ref.watch(serverBusinessesByIdProvider.select((Map<String, Business> all) => all[id]));
    return held == null || held.isPurgedAt(ref.watch(servicesNowProvider)) ? null : held;
  }
  Business? found;
  for (final Business b in ref.watch(allBusinessesProvider)) {
    if (b.id == id) {
      found = b;
      break;
    }
  }
  if (found == null || found.isPurgedAt(ref.watch(servicesNowProvider))) return null;
  final Account? me = ref.watch(currentAccountProvider);
  // Staff and developers see every service of the colleges they manage, waiting and turned-down ones too (a preview
  // from the review queue). A developer's own college's services are among those.
  if (me != null && me.role.mayOpenDashboard) return me.administers(found.tenantId) ? found : null;
  if (found.tenantId != ref.watch(serviceTenantIdProvider)) return null;
  if (found.isAvailable || found.status == BusinessStatus.unlisted) return found;
  return me != null && found.ownerId == me.id ? found : null;
});

// ─── The corkboard's filters ──────────────────────────────────────────────────

/// The category the corkboard is showing, or null for "all categories".
class BusinessCategoryFilter extends Notifier<BusinessCategory?> {
  @override
  BusinessCategory? build() => null;

  /// Shows only [category]; picking the category already shown goes back to "all".
  void select(BusinessCategory category) => state = state == category ? null : category;

  void showAll() => state = null;
}

final NotifierProvider<BusinessCategoryFilter, BusinessCategory?> businessCategoryFilterProvider =
    NotifierProvider<BusinessCategoryFilter, BusinessCategory?>(BusinessCategoryFilter.new);

/// The businesses the corkboard shows under the current category filter, most-vouched first. The server build keeps
/// the server's own order (most ratings first, then newest).
final Provider<List<Business>> visibleBusinessesProvider = Provider<List<Business>>((Ref ref) {
  final BusinessCategory? category = ref.watch(businessCategoryFilterProvider);
  final List<Business> shown = ref
      .watch(browsableBusinessesProvider)
      .where((Business b) => category == null || b.category == category)
      .toList();
  if (!usesServer) shown.sort((Business a, Business b) => b.vouchCount.compareTo(a.vouchCount));
  return shown;
});

/// Whether the corkboard shows only the businesses the student bookmarked. Off by default, and off again whenever
/// the signed-in student changes: the bookmarks are one student's, so the next student to sign in on the same phone
/// or browser must not open the hub on a board cut down to bookmarks they do not have.
///
/// It is a separate switch from the category filter: "Bookmarked" is a chip on the same strip as the categories,
/// so choosing a category turns this off, and choosing Bookmarked clears the category (services_screen.dart does
/// both taps in one place).
class BookmarkedOnlyFilter extends Notifier<bool> {
  @override
  bool build() {
    // Watched only so that a change of student builds this again, back to off.
    ref.watch(signedInStudentIdProvider);
    return false;
  }

  void set({required bool bookmarkedOnly}) => state = bookmarkedOnly;
}

final NotifierProvider<BookmarkedOnlyFilter, bool> bookmarkedOnlyProvider =
    NotifierProvider<BookmarkedOnlyFilter, bool>(BookmarkedOnlyFilter.new);

/// What the corkboard pins up: the visible businesses (category filter applied), cut down to the bookmarked ones
/// when the Bookmarked chip is on.
final Provider<List<Business>> boardBusinessesProvider = Provider<List<Business>>((Ref ref) {
  final List<Business> visible = ref.watch(visibleBusinessesProvider);
  if (!ref.watch(bookmarkedOnlyProvider)) return visible;
  final Set<String> bookmarked = ref.watch(bookmarkedBusinessIdsProvider);
  return visible.where((Business b) => bookmarked.contains(b.id)).toList();
});

/// True when the service [a] (rated [ra]) belongs higher in the spotlight than [b] (rated [rb]), both of which have
/// enough ratings: the higher average; then more ratings (rule 8, approved 2026-12-14); then the older service, as
/// the server decides (lcm_server/lib/src/ratings/ratings_service.dart, spotlight). A demo service has no date (it was
/// "always" there), so it counts as older than one sent from this phone; between two with the same date (or none)
/// neither ranks above, and the one found first keeps its place.
bool ranksAboveForSpotlight(Business a, RatingSummary ra, Business b, RatingSummary rb) {
  if (ra.average != rb.average) return ra.average > rb.average;
  if (ra.count != rb.count) return ra.count > rb.count;
  final DateTime? since = a.createdAt;
  final DateTime? otherSince = b.createdAt;
  if (since == otherSince) return false;
  if (since == null) return true;
  if (otherSince == null) return false;
  return since.isBefore(otherSince);
}

/// The one business the board features at the top, or null when there is none to show.
///
/// THE SPOTLIGHT (SRS 1.2: "we'll also shine a spotlight on the highest rated services"; rule 8, approved
/// 2026-12-14): the service with the highest average of ITS OWN ratings among the services with at least the Rules
/// page's "Ratings for the spotlight" ratings (3 unless changed). Ties go to more ratings, then to the older service
/// ([ranksAboveForSpotlight]). When no service has enough ratings, there is no spotlight. Its owner's own rating plays
/// no part: a person's rating and a service's never mix.
///
/// A filter applies to the featured card too: with "Barbers" chosen, a sandwich business must not sit at the
/// top of the board. So while a category (or Bookmarked) is on, the featured business shows only if the filter
/// lets it through.
///
/// The server build shows the server's own spotlight (the first page of its browse carries it), chosen by the same
/// rule with the server's copy of the Rules page; the filter applies to it the same way.
final Provider<Business?> featuredBusinessProvider = Provider<Business?>((Ref ref) {
  if (usesServer) {
    final String? id = ref.watch(serverServicesProvider.select((ServerServicesState s) => s.spotlightId));
    final Business? spotlight = id == null ? null : ref.watch(serverBusinessesByIdProvider)[id];
    if (spotlight == null || !spotlight.isAvailable) return null;
    final bool filtered = ref.watch(businessCategoryFilterProvider) != null || ref.watch(bookmarkedOnlyProvider);
    return filtered && !ref.watch(boardBusinessesProvider).contains(spotlight) ? null : spotlight;
  }
  final int least = ref.watch(spotlightMinRatingsProvider);
  Business? best;
  RatingSummary? bestRating;
  for (final Business b in ref.watch(browsableBusinessesProvider)) {
    final RatingSummary? rating = ref.watch(serviceRatingSummaryProvider(b.id));
    if (rating == null || rating.count < least) continue;
    if (best == null || bestRating == null || ranksAboveForSpotlight(b, rating, best, bestRating)) {
      best = b;
      bestRating = rating;
    }
  }
  if (best == null) return null;
  final bool filtered = ref.watch(businessCategoryFilterProvider) != null || ref.watch(bookmarkedOnlyProvider);
  if (filtered && !ref.watch(boardBusinessesProvider).contains(best)) return null;
  return best;
});

// ─── Bookmarked services (the Services tab of Bookmarks) ──────────────────────

/// Where slice 3 kept ONE list of bookmarked services for the whole phone, so a second student signing in on the same
/// phone saw the first one's bookmarks. It moves to the student's own key in slice 5 (takePerPhoneList).
const String perPhoneBookmarkedBusinessIdsKey = 'lcm.businesses.bookmarked_ids';

/// The storage key the student [accountId]'s bookmarked services live under. Only this file reads or writes it.
String bookmarkedBusinessIdsKeyFor(String accountId) => '$perPhoneBookmarkedBusinessIdsKey.$accountId';

/// Where the same ids were kept while a bookmark was still called a "pin" (before slice 3). They move to the
/// student's own list the same way, so nothing a student kept is lost.
const String retiredPinnedBusinessIdsKey = 'lcm.businesses.pinned_ids';

/// The services the signed-in student bookmarked (SRS 3.3 "Bookmarking An Item Listing Or A Service": kept in "the
/// user's archive collection"), in the order they were bookmarked, remembered on the phone across restarts, one list
/// per student. Empty while nobody (or an admin) is signed in.
///
/// The server build keeps them on the server instead (server_service_bookmarks.dart): they are fetched when the
/// student signs in, and a tap shows at once, then goes back with a message if the server refuses it or cannot be
/// reached (serviceBookmarkTroubleProvider). The server tells the owner itself.
class BookmarkedBusinessIds extends Notifier<Set<String>> {
  /// The server build's half: the fetch and the sends (core/backend/server_bookmarks.dart).
  final BookmarkSync _sync = BookmarkSync(BookmarkKind.service);

  @override
  Set<String> build() {
    if (usesServer) {
      final String? student = ref.watch(signedInStudentIdProvider);
      return _sync.start(ref, student, onIds: (Set<String> ids) => state = ids);
    }
    final SharedPreferences prefs = ref.watch(sharedPreferencesProvider);
    final String? student = ref.watch(signedInStudentIdProvider);
    if (student == null) return const <String>{};
    final String key = bookmarkedBusinessIdsKeyFor(student);
    takePerPhoneList(prefs, perPhoneKey: retiredPinnedBusinessIdsKey, accountKey: key);
    final List<String> stored = takePerPhoneList(prefs, perPhoneKey: perPhoneBookmarkedBusinessIdsKey, accountKey: key);
    // A service created on this phone lives in memory only, so after a restart its bookmark would point at
    // nothing, and the next service created would be handed the same id ("svc-1") already bookmarked. So a
    // bookmark whose service is not in the catalogue when the app opens is dropped (a gone service leaves no trace).
    final BusinessesRepository catalogue = ref.read(businessesRepositoryProvider);
    final List<String> kept = <String>[for (final String id in stored) if (catalogue.byId(id) != null) id];
    if (kept.length != stored.length) unawaited(prefs.setStringList(key, kept));
    return Set<String>.unmodifiable(kept);
  }

  bool isBookmarked(String businessId) => state.contains(businessId);

  /// Bookmarks the service if it is not bookmarked, removes the bookmark if it is (SRS 3.6, Unbookmarking: the same
  /// button does both). Bookmarking tells the service's owner (SRS 3.3: "The Owner of the post you bookmarked is also
  /// simultaneously notified"). Nothing happens while no student is signed in.
  void toggle(String businessId) {
    final String? student = ref.read(signedInStudentIdProvider);
    if (student == null) return;
    final bool adding = !state.contains(businessId);
    final Set<String> next = adding ? <String>{...state, businessId} : (Set<String>.of(state)..remove(businessId));
    state = Set<String>.unmodifiable(next);
    if (usesServer) {
      _sync.send(
        ref,
        businessId,
        on: adding,
        read: () => state,
        write: (Set<String> ids) => state = ids,
        onTrouble: ref.read(serviceBookmarkTroubleProvider.notifier).report,
      );
      return;
    }
    unawaited(ref.read(sharedPreferencesProvider).setStringList(bookmarkedBusinessIdsKeyFor(student), next.toList()));
    final Account? me = ref.read(currentAccountProvider);
    final Business? service = ref.read(businessByIdProvider(businessId));
    if (adding && me != null && service != null) {
      ref.read(notificationsStoreProvider.notifier).bookmarked(
            ownerId: service.ownerId,
            actorId: me.id,
            actorName: me.displayName,
            what: 'service',
            title: service.name,
            route: RoutePaths.service(service.id),
          );
    }
  }
}

final NotifierProvider<BookmarkedBusinessIds, Set<String>> bookmarkedBusinessIdsProvider =
    NotifierProvider<BookmarkedBusinessIds, Set<String>>(BookmarkedBusinessIds.new);

/// The bookmarked services that can still be opened, oldest bookmark first. A delisted one stays for its 30 days
/// (covered, "Service No Longer Available"); after that, or when it belongs to no service of the student's college,
/// it is skipped without a trace.
///
/// The server build: the server's list of the student's bookmarked services (listMyBookmarks), a delisted one inside
/// its days included, cut to the bookmarks the student has now, so a removal shows at once.
final Provider<List<Business>> bookmarkedBusinessesProvider = Provider<List<Business>>((Ref ref) {
  if (usesServer) return ref.watch(serverBookmarkedBusinessesProvider);
  final Map<String, Business> byId = <String, Business>{
    for (final Business b in ref.watch(openableBusinessesProvider)) b.id: b,
  };
  return List<Business>.unmodifiable(<Business>[
    for (final String id in ref.watch(bookmarkedBusinessIdsProvider)) ?byId[id],
  ]);
});

// ─── The signed-in student's own services (Account) ───────────────────────────

/// The signed-in student's services that have not been delisted, newest first (SRS 4.1.4, owner management: each
/// with its status). A delisted one leaves this list at once; other students' bookmarks keep it for 30 days.
///
/// The server build: the services of the student's business dashboard answer (getMyBusiness), which lists every one
/// of theirs with its status, in the server's order (newest first).
final Provider<List<Business>> myServicesProvider = Provider<List<Business>>((Ref ref) {
  final Account? me = ref.watch(currentAccountProvider);
  if (me == null) return const <Business>[];
  if (usesServer) {
    final MyBusiness? mine = ref.watch(myBusinessProvider)?.businessOrNull;
    if (mine == null) return const <Business>[];
    return myServerServices(
      mine: mine,
      held: ref.watch(serverBusinessesByIdProvider),
      categories: ref.watch(serverServiceCategoriesProvider),
      me: me,
    );
  }
  final List<Business> mine = ref
      .watch(allBusinessesProvider)
      .where((Business b) => b.ownerId == me.id && b.tenantId == me.tenantId && b.status != BusinessStatus.unlisted)
      .toList()
    // Newest first; the demo's own services have no creation time and go last.
    ..sort((Business a, Business b) {
      final DateTime? x = a.createdAt;
      final DateTime? y = b.createdAt;
      if (x == null || y == null) return x == null ? (y == null ? 0 : 1) : -1;
      return y.compareTo(x);
    });
  return List<Business>.unmodifiable(mine);
});

/// True once the signed-in student owns at least one approved service: SRS 3.4, "this user is now recognized as a
/// Business Owner". It is worked out from the services, so delisting the last one takes the title away again.
final Provider<bool> isBusinessOwnerProvider =
    Provider<bool>((Ref ref) => ref.watch(myServicesProvider).any((Business b) => b.isAvailable));

// ─── The admins' views (the admin dashboard) ──────────────────────────────────

/// The services an admin may see, narrowed to the college [tenantFilter] (null = every college they may see):
/// college staff only ever get their own college's, a developer any college's (SRS 2.3 C; 4.1.4, administrative
/// context). Empty for a student. Services delisted more than 30 days ago are gone for admins too.
final adminServicesProvider = Provider.family<List<Business>, String?>((Ref ref, String? tenantFilter) {
  final Account? me = ref.watch(currentAccountProvider);
  if (me == null || !me.role.mayOpenDashboard) return const <Business>[];
  final DateTime now = ref.watch(servicesNowProvider);
  return List<Business>.unmodifiable(
    ref.watch(allBusinessesProvider).where(
          (Business b) =>
              me.administers(b.tenantId) &&
              (tenantFilter == null || b.tenantId == tenantFilter) &&
              !b.isPurgedAt(now),
        ),
  );
});

/// The review queue: services waiting for review that the admin may approve, oldest first ("the global service
/// queue", SRS 3.4). The demo's own waiting services have no creation time and count as the oldest.
final reviewQueueProvider = Provider.family<List<Business>, String?>((Ref ref, String? tenantFilter) {
  final List<Business> waiting = ref
      .watch(adminServicesProvider(tenantFilter))
      .where((Business b) => b.status == BusinessStatus.waiting)
      .toList()
    ..sort((Business a, Business b) {
      final DateTime? x = a.createdAt;
      final DateTime? y = b.createdAt;
      if (x == null || y == null) return x == null ? (y == null ? 0 : -1) : 1;
      return x.compareTo(y);
    });
  return List<Business>.unmodifiable(waiting);
});
