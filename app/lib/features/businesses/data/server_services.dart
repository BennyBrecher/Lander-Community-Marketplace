// Services in the SERVER build: fetched from Serverpod's Business endpoint, and every write sent to it. The practice
// copy's catalogue and pretend server live in demo_businesses.dart and service_writes.dart; this file is their real
// counterpart, and both feed the same providers (businesses_providers.dart), so the Service Hub, a service's page,
// search, Bookmarks and the service form are the same screens in both builds.
//
// How the pieces fit:
// - [ServerServices] holds the services the app has fetched: the Service Hub's (searchServices with no words, every
//   page up to [servicesMostPages], with the spotlight the server picks on the first page), and every other service
//   the app has seen: a search result, a bookmark, a service opened in full (getService), the student's own. It
//   fetches the hub when a student signs in, after each write, and every [servicesRefreshEvery] while LCM is open.
// - A service's page calls getService ONCE PER OPENING ([serviceOpeningProvider]): that call is what records a view
//   on the server, so it must not run on every redraw.
// - [ServerServiceCategories] holds the server's categories of kind service (listings.listCategories): the chips,
//   the board's label strips and the service form read them instead of the practice copy's seven.
// - [ServerServiceSearch] answers the words typed in Home's search box with searchServices(query).
// - [ServerServiceWrites] sends create, edit and take-down to Serverpod and answers with the same four outcomes.
// - [ServicesApi] is the short list of calls this file makes. serverpod_services.dart fills it in with the generated
//   client; a test fills it in with a fake.
//
// What the server build does NOT do here: approving and turning down (staff use the dashboard), and the practice
// copy's made-up "someone bookmarked your service" notice (the server raises its own).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/backend/backend.dart';
import '../../../core/backend/request_id.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/account.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import 'business.dart';
import 'businesses_providers.dart';
import 'businesses_repository.dart';
import 'my_business.dart';
import 'my_business_providers.dart';
import 'serverpod_services.dart';
import 'service_draft.dart';
import 'service_ratings_providers.dart';
import 'service_writes.dart';

/// How often the Service Hub is fetched again while LCM is open.
const Duration servicesRefreshEvery = Duration(minutes: 1);

/// How many services one page asks for (the most the server gives), and how many pages the hub's fetch makes at
/// most: 200 services, the same cap Home's listings have.
const int servicesPageSize = 50;
const int servicesMostPages = 4;

/// How long the app waits after the last letter typed before it asks the server's search, as the listings' search
/// does: the server allows 60 searches a minute, shared with the listings'.
const Duration serviceSearchWait = Duration(milliseconds: 300);

/// The longest search the server accepts, in characters; anything typed past this is not sent.
const int serviceSearchMostLetters = 100;

/// What the server build says when the practice copy's staff review is asked for.
const String staffReviewOnDashboardWords = 'College staff review services on the staff dashboard.';

/// The slug of the server's catch-all service category: a service filed under a retired category shows under it.
const String otherServiceSlug = 'other-service';

// ─── The shapes ───────────────────────────────────────────────────────────────

/// One service as the server sent it, before its category is looked up: the same parts as a [Business], with the
/// category's id in place of the category, and the service's own rating.
@immutable
class ServiceRecord {
  const ServiceRecord({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.description,
    required this.priceNote,
    required this.hours,
    required this.area,
    required this.ownerId,
    required this.ownerName,
    required this.status,
    required this.createdAt,
    this.rating,
    this.unlistedAt,
    this.reviewNote,
    this.full = false,
  });

  final String id;
  final String name;
  final int categoryId;
  final String description;
  final String priceNote;
  final String hours;
  final String area;
  final String ownerId;

  /// The owner's username: the name every student is shown by in the server build.
  final String ownerName;
  final BusinessStatus status;
  final DateTime createdAt;

  /// The service's own average and count; null while nobody rated it.
  final RatingSummary? rating;

  /// The start of its days in bookmarks, worked back from when the server deletes it (see serverpod_services.dart);
  /// null while it is not unlisted.
  final DateTime? unlistedAt;
  final String? reviewNote;

  /// True when this came from getService (the whole page); false for a card (hub, search, bookmark), which has the
  /// same words but no review note.
  final bool full;

  /// The app's [Business], filed under [category], in the college [tenantId].
  Business toBusiness(BusinessCategory category, String tenantId) => Business(
        id: id,
        name: name,
        category: category,
        ownerId: ownerId,
        ownerName: ownerName,
        tenantId: tenantId,
        description: description,
        priceNote: priceNote,
        hours: hours,
        area: area,
        // No screen shows vouches; the server orders the hub by its rating count, so that is what this holds.
        vouchCount: rating?.count ?? 0,
        status: status,
        createdAt: createdAt,
        unlistedAt: unlistedAt,
        reviewNote: reviewNote,
      );

  @override
  bool operator ==(Object other) =>
      other is ServiceRecord &&
      other.id == id &&
      other.name == name &&
      other.categoryId == categoryId &&
      other.description == description &&
      other.priceNote == priceNote &&
      other.hours == hours &&
      other.area == area &&
      other.ownerId == ownerId &&
      other.ownerName == ownerName &&
      other.status == status &&
      other.createdAt == createdAt &&
      other.rating?.average == rating?.average &&
      other.rating?.count == rating?.count &&
      other.unlistedAt == unlistedAt &&
      other.reviewNote == reviewNote &&
      other.full == full;

  @override
  int get hashCode => Object.hash(id, name, categoryId, description, priceNote, hours, area, ownerId, ownerName,
      status, createdAt, rating?.average, rating?.count, unlistedAt, reviewNote, full);

  @override
  String toString() => 'ServiceRecord($id, $name, ${status.name})';
}

/// One of the server's service categories, retired or not. A child category (the server allows one level under a
/// top-level one) is filed under its top-level category: [category] is then the parent's, and it is never offered.
@immutable
class ServiceCategoryRow {
  const ServiceCategoryRow(this.id, this.category, {this.retired = false, this.topLevel = true});

  /// The server's id for this row.
  final int id;
  final BusinessCategory category;

  /// True when it (or its parent) was retired: nothing new is filed under it.
  final bool retired;
  final bool topLevel;

  @override
  bool operator ==(Object other) =>
      other is ServiceCategoryRow &&
      other.id == id &&
      other.category == category &&
      other.retired == retired &&
      other.topLevel == topLevel;

  @override
  int get hashCode => Object.hash(id, category, retired, topLevel);
}

/// One page of services, and where the next one starts; or why it did not come.
@immutable
class ServicesPage {
  const ServicesPage.page(
    List<ServiceRecord> this.services, {
    this.nextCursor,
    this.spotlight,
    this.spotlightMinRatings,
  }) : failure = null;
  const ServicesPage.failed(Failed this.failure)
      : services = null,
        nextCursor = null,
        spotlight = null,
        spotlightMinRatings = null;

  final List<ServiceRecord>? services;
  final String? nextCursor;

  /// The server's spotlight (first page of a browse only), or null.
  final ServiceRecord? spotlight;

  /// The server's rule ratings.spotlight_min_ratings as it stands now, or null when the answer did not say.
  final int? spotlightMinRatings;
  final Failed? failure;
}

/// The answer to "give me this service": it, or the word that it is gone (or not this student's to see), or that the
/// request did not get through.
@immutable
class ServiceAnswer {
  const ServiceAnswer.found(ServiceRecord this.service, {this.spotlightMinRatings}) : failure = null;
  const ServiceAnswer.gone({this.spotlightMinRatings})
      : service = null,
        failure = null;
  const ServiceAnswer.failed(Failed this.failure)
      : service = null,
        spotlightMinRatings = null;

  final ServiceRecord? service;

  /// The server's rule ratings.spotlight_min_ratings as it stands now, or null when the answer did not say.
  final int? spotlightMinRatings;
  final Failed? failure;
}

/// The answer to a create or an edit: the outcome, and on success the service as the server now has it (an edit's
/// answer carries it; a create's carries only its id).
@immutable
class ServiceWriteAnswer {
  const ServiceWriteAnswer(this.outcome, {this.service});

  final Outcome outcome;
  final ServiceRecord? service;
}

/// The calls services make to Serverpod (SDD table T-api, "Student businesses"), plus the category list.
abstract interface class ServicesApi {
  /// listings.listCategories, the service ones only. Null: the request did not get through.
  Future<List<ServiceCategoryRow>?> categories();

  /// searchServices with no words: one page of the hub, most ratings first, then newest.
  Future<ServicesPage> browse({String? cursor});

  /// searchServices with [words]: one page of matches, best first.
  Future<ServicesPage> search(String words, {String? cursor});

  /// getService: one service in full. Opening a service's page is what records a view.
  Future<ServiceAnswer> detail(String id);

  /// submitService. [requestId] lets a retry after a lost answer find the service it already made (SDD 6.1).
  /// Succeeded carries the new id.
  Future<Outcome> submit(ServiceDraft draft, {required String requestId});

  /// updateMyService.
  Future<ServiceWriteAnswer> update(String id, ServiceDraft draft);

  /// delistMyService.
  Future<Outcome> delist(String id);
}

/// The app's one [ServicesApi]: in the server build the real one, through the app's one Serverpod client. A test
/// hands in a fake by overriding it. The practice copy never reads it.
final Provider<ServicesApi> servicesApiProvider = Provider<ServicesApi>(
  (Ref ref) => ServerpodServicesApi(ref.watch(apiClientProvider).business, ref.watch(apiClientProvider).listings),
);

// ─── The categories ───────────────────────────────────────────────────────────

/// The server's service categories, retired ones included. Fetched when a student signs in, when the app comes back
/// to the front, and with every fetch of the hub; until the first answer the list is empty, and a fetch that fails
/// keeps the list the app has.
class ServerServiceCategories extends Notifier<List<ServiceCategoryRow>> {
  Future<void>? _fetching;

  @override
  List<ServiceCategoryRow> build() {
    final String? student = ref.watch(signedInStudentIdProvider);
    _fetching = null;
    if (student == null) return const <ServiceCategoryRow>[];
    final AppLifecycleListener lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));
    ref.onDispose(lifecycle.dispose);
    unawaited(Future<void>.microtask(refresh));
    return const <ServiceCategoryRow>[];
  }

  /// Fetches the list again. Two reasons at the same moment make one call.
  Future<void> refresh() => _fetching ??= _fetch().whenComplete(() => _fetching = null);

  Future<void> _fetch() async {
    if (!ref.mounted || ref.read(signedInStudentIdProvider) == null) return;
    final List<ServiceCategoryRow>? rows = await ref.read(servicesApiProvider).categories();
    if (!ref.mounted || rows == null) return;
    // An answer with no category to offer would empty the chips and the form's picker: the list held is kept.
    if (!rows.any((ServiceCategoryRow r) => r.topLevel && !r.retired)) return;
    state = List<ServiceCategoryRow>.unmodifiable(rows);
  }
}

final NotifierProvider<ServerServiceCategories, List<ServiceCategoryRow>> serverServiceCategoriesProvider =
    NotifierProvider<ServerServiceCategories, List<ServiceCategoryRow>>(ServerServiceCategories.new);

/// The category a service filed under the server's category [id] shows under, among [rows]: that category; the
/// catch-all when it was retired; and, for an id the app does not know yet (the list has not come), a stand-in
/// named like the catch-all, until the list comes and the service is filed again.
BusinessCategory serviceCategoryFor(int id, List<ServiceCategoryRow> rows) {
  ServiceCategoryRow? found;
  ServiceCategoryRow? other;
  for (final ServiceCategoryRow r in rows) {
    if (r.id == id) found = r;
    if (r.topLevel && r.category.name == otherServiceSlug) other = r;
  }
  if (found != null && (!found.retired || other == null)) return found.category;
  if (other != null) return other.category;
  return BusinessCategory.fromServer(id: id, name: 'service-category-$id', label: 'Other service', order: 1 << 30);
}

/// The categories the server build offers (chips, the form's picker): the top-level ones not retired, in their order.
List<BusinessCategory> offeredServiceCategories(List<ServiceCategoryRow> rows) => categoriesInOrder(<BusinessCategory>[
      for (final ServiceCategoryRow r in rows)
        if (r.topLevel && !r.retired) r.category,
    ]);

// ─── The services held ────────────────────────────────────────────────────────

/// What the app has fetched.
@immutable
class ServerServicesState {
  const ServerServicesState({
    this.hubIds = const <String>[],
    this.records = const <String, ServiceRecord>{},
    this.spotlightId,
    this.loading = false,
    this.failure,
    this.reachedLimit = false,
  });

  /// The hub's services, in the server's order.
  final List<String> hubIds;

  /// Every service held, by id: the hub's and every other one seen. A full copy wins over a card.
  final Map<String, ServiceRecord> records;

  /// The spotlight the server picked on the hub's first page, or null when no service has enough ratings.
  final String? spotlightId;

  /// True until the first fetch of the hub has answered.
  final bool loading;

  /// Why the last fetch of the hub did not get through, or null.
  final Failed? failure;

  /// True when the hub's fetch stopped at [servicesMostPages] pages: the college may have more services up.
  final bool reachedLimit;

  @override
  bool operator ==(Object other) =>
      other is ServerServicesState &&
      listEquals(other.hubIds, hubIds) &&
      mapEquals(other.records, records) &&
      other.spotlightId == spotlightId &&
      other.loading == loading &&
      other.failure == failure &&
      other.reachedLimit == reachedLimit;

  @override
  int get hashCode => Object.hash(
        Object.hashAll(hubIds),
        Object.hashAllUnordered(records.values),
        spotlightId,
        loading,
        failure,
        reachedLimit,
      );
}

class ServerServices extends Notifier<ServerServicesState> {
  Timer? _poll;

  /// The student's own services whose page was already asked for, so a new answer of the dashboard asks only for
  /// the ones still missing.
  final Set<String> _askedMine = <String>{};

  /// Raised each time this is built afresh (another student signed in, or nobody): an answer to a request made
  /// before that is the earlier student's, and is dropped. (A Notifier stays "mounted" when it is built again.)
  int _round = 0;

  @override
  ServerServicesState build() {
    _round += 1;
    ref.onDispose(() => _poll?.cancel());
    _poll?.cancel();
    _askedMine.clear();
    // The services belong to whoever is signed in (their college's): a different student starts from nothing, and
    // so does a developer who starts or stops browsing another college.
    final String? student = ref.watch(signedInStudentIdProvider);
    ref.watch(browsingCollegeNameProvider);
    if (student == null) return const ServerServicesState();
    // The student's own services: the edit form opens with every box filled in, so each one's whole page is fetched
    // once (the owner's own look is not a view). Their status comes from the dashboard's answer. fireImmediately: an
    // answer that arrived before this was built (Account read the dashboard first) counts too. The fetches start just
    // after, because a provider may not read its own state while it is being built.
    ref.listen<MyBusinessAnswer?>(
      myBusinessProvider,
      (_, MyBusinessAnswer? answer) => unawaited(Future<void>.microtask(() => _fetchMine(answer))),
      fireImmediately: true,
    );
    unawaited(Future<void>.microtask(refresh));
    _poll = Timer.periodic(servicesRefreshEvery, (_) => unawaited(refresh()));
    return const ServerServicesState(loading: true);
  }

  ServicesApi get _api => ref.read(servicesApiProvider);

  /// Fetches the whole page of each of the student's own services in [answer] not yet held in full, once each.
  void _fetchMine(MyBusinessAnswer? answer) {
    final MyBusiness? mine = answer?.businessOrNull;
    if (!ref.mounted || mine == null) return;
    for (final MyService s in mine.services) {
      if (s.status == BusinessStatus.unlisted || (state.records[s.id]?.full ?? false) || !_askedMine.add(s.id)) {
        continue;
      }
      unawaited(load(s.id));
    }
  }

  /// Makes sure the service [id] is held in full: at once when it is, otherwise once getService has answered.
  Future<void> holdWhole(String id) async {
    if (!(state.records[id]?.full ?? false)) await load(id);
  }

  /// Fetches the hub again (every page, up to the cap), and the category list with it.
  Future<void> refresh() async {
    if (!ref.mounted) return;
    unawaited(ref.read(serverServiceCategoriesProvider.notifier).refresh());
    final List<ServiceRecord> found = <ServiceRecord>[];
    ServiceRecord? spotlight;
    String? cursor;
    bool more = false;
    final int round = _round;
    for (int page = 0; page < servicesMostPages; page += 1) {
      final ServicesPage answer = await _api.browse(cursor: cursor);
      if (!ref.mounted || round != _round) return;
      final List<ServiceRecord>? services = answer.services;
      if (services == null) {
        if (page == 0) {
          state = ServerServicesState(
            hubIds: state.hubIds,
            records: state.records,
            spotlightId: state.spotlightId,
            failure: answer.failure ?? const Failed(FailureReason.serviceDown),
            reachedLimit: state.reachedLimit,
          );
          return;
        }
        break;
      }
      if (page == 0) spotlight = answer.spotlight;
      takeSpotlightMinRatings(ref, answer.spotlightMinRatings);
      found.addAll(services);
      cursor = answer.nextCursor;
      more = cursor != null;
      if (!more) break;
    }
    final Map<String, ServiceRecord> records = Map<String, ServiceRecord>.of(state.records);
    for (final ServiceRecord r in <ServiceRecord>[...found, ?spotlight]) {
      records[r.id] = _merged(records[r.id], r);
    }
    // The server's page marker is a place in its list, so a service added between two pages can come twice.
    final Set<String> seen = <String>{};
    state = ServerServicesState(
      hubIds: List<String>.unmodifiable(<String>[
        for (final ServiceRecord r in found)
          if (seen.add(r.id)) r.id,
      ]),
      records: Map<String, ServiceRecord>.unmodifiable(records),
      spotlightId: spotlight?.id,
      reachedLimit: more,
    );
  }

  /// Fetches the service [id] in full (getService). A service the server no longer shows this student leaves the
  /// app's copy too, hub included.
  Future<ServiceAnswer> load(String id) async {
    final int round = _round;
    final ServiceAnswer answer = await _api.detail(id);
    if (!ref.mounted || round != _round) return answer;
    takeSpotlightMinRatings(ref, answer.spotlightMinRatings);
    final ServiceRecord? service = answer.service;
    if (service != null) {
      put(service);
    } else if (answer.failure == null) {
      forget(id);
    }
    return answer;
  }

  /// Keeps [service] (a full copy, or a card from a search or a bookmark). A card never replaces a full copy's
  /// words; its rating and status are newer, so those are taken.
  void put(ServiceRecord service) => hold(<ServiceRecord>[service]);

  /// Keeps every one of [services], as [put] does.
  void hold(Iterable<ServiceRecord> services) {
    if (!ref.mounted) return;
    final Map<String, ServiceRecord> records = Map<String, ServiceRecord>.of(state.records);
    bool changed = false;
    for (final ServiceRecord r in services) {
      final ServiceRecord next = _merged(records[r.id], r);
      if (records[r.id] == next) continue;
      records[r.id] = next;
      changed = true;
    }
    if (!changed) return;
    state = ServerServicesState(
      hubIds: state.hubIds,
      records: Map<String, ServiceRecord>.unmodifiable(records),
      spotlightId: state.spotlightId,
      loading: state.loading,
      failure: state.failure,
      reachedLimit: state.reachedLimit,
    );
  }

  /// Takes [rating] as the service [id]'s own rating, from a fresh page of its ratings (the one read after the
  /// student saved theirs), so its card on the Service Hub shows the new count and average at once instead of at the
  /// next fetch of the hub. A service not held is left alone; nothing is asked of the server.
  void takeRating(String id, RatingSummary? rating) {
    final ServiceRecord? held = state.records[id];
    if (!ref.mounted || held == null || held.rating == rating) return;
    put(
      ServiceRecord(
        id: held.id,
        name: held.name,
        categoryId: held.categoryId,
        description: held.description,
        priceNote: held.priceNote,
        hours: held.hours,
        area: held.area,
        ownerId: held.ownerId,
        ownerName: held.ownerName,
        status: held.status,
        createdAt: held.createdAt,
        rating: rating,
        unlistedAt: held.unlistedAt,
        reviewNote: held.reviewNote,
        full: held.full,
      ),
    );
  }

  /// Drops the service [id] from everything held.
  void forget(String id) {
    if (!ref.mounted || (!state.records.containsKey(id) && !state.hubIds.contains(id))) return;
    state = ServerServicesState(
      hubIds: List<String>.unmodifiable(<String>[
        for (final String h in state.hubIds)
          if (h != id) h,
      ]),
      records: Map<String, ServiceRecord>.unmodifiable(<String, ServiceRecord>{...state.records}..remove(id)),
      spotlightId: state.spotlightId == id ? null : state.spotlightId,
      loading: state.loading,
      failure: state.failure,
      reachedLimit: state.reachedLimit,
    );
  }

  /// [incoming] laid over what is held. A full copy is never replaced by a card's words; the card's rating and status
  /// are kept, being the newer.
  static ServiceRecord _merged(ServiceRecord? held, ServiceRecord incoming) {
    if (held == null || incoming.full || !held.full) return incoming;
    return ServiceRecord(
      id: held.id,
      name: held.name,
      categoryId: held.categoryId,
      description: held.description,
      priceNote: held.priceNote,
      hours: held.hours,
      area: held.area,
      ownerId: held.ownerId,
      ownerName: held.ownerName,
      status: incoming.status,
      createdAt: held.createdAt,
      rating: incoming.rating,
      unlistedAt: incoming.status == BusinessStatus.unlisted ? (incoming.unlistedAt ?? held.unlistedAt) : null,
      reviewNote: held.reviewNote,
      full: true,
    );
  }
}

final NotifierProvider<ServerServices, ServerServicesState> serverServicesProvider =
    NotifierProvider<ServerServices, ServerServicesState>(ServerServices.new);

/// Every service held, as the app's [Business], by id, filed under the server's categories.
final Provider<Map<String, Business>> serverBusinessesByIdProvider = Provider<Map<String, Business>>((Ref ref) {
  final Map<String, ServiceRecord> records =
      ref.watch(serverServicesProvider.select((ServerServicesState s) => s.records));
  final List<ServiceCategoryRow> rows = ref.watch(serverServiceCategoriesProvider);
  final String tenant = ref.watch(serviceTenantIdProvider);
  return Map<String, Business>.unmodifiable(<String, Business>{
    for (final ServiceRecord r in records.values) r.id: r.toBusiness(serviceCategoryFor(r.categoryId, rows), tenant),
  });
});

/// The hub's services, in the server's order.
final Provider<List<Business>> serverHubBusinessesProvider = Provider<List<Business>>((Ref ref) {
  final List<String> ids = ref.watch(serverServicesProvider.select((ServerServicesState s) => s.hubIds));
  final Map<String, Business> byId = ref.watch(serverBusinessesByIdProvider);
  return List<Business>.unmodifiable(<Business>[for (final String id in ids) ?byId[id]]);
});

/// Opens the service [id]: asks the server for its whole page, once. A service's page watches it (through
/// businessByIdProvider), so it lives as long as the page is open: a redraw asks nothing, and opening the page again
/// later asks again (and the server counts that as a view, once a day per student).
final serviceOpeningProvider = Provider.autoDispose.family<void, String>((Ref ref, String id) {
  final ServerServices store = ref.read(serverServicesProvider.notifier);
  // Asking talks to the server, which a provider may not wait for while it is being built: so just after.
  unawaited(Future<void>.microtask(() => store.load(id)));
});

/// The service [id] for its edit form, which reads it once when it opens: the practice copy's at once; in the server
/// build the whole page, fetched first when the app does not hold it in full (an edit address pasted at app start, or
/// a service of the student's that is not on the hub and whose page was never opened). The form waits for it.
final serviceToEditProvider = FutureProvider.autoDispose.family<Business?, String>((Ref ref, String id) async {
  if (!usesServer) return ref.read(businessByIdProvider(id));
  await ref.read(serverServicesProvider.notifier).holdWhole(id);
  // Null when the server does not show it to this student (or nothing came and nothing is held).
  return ref.mounted ? ref.read(serverBusinessesByIdProvider)[id] : null;
});

/// The services held behind the interface every screen already reads services through: the hub's first, in the
/// server's order, then every other one held.
class FetchedBusinessesRepository implements BusinessesRepository {
  FetchedBusinessesRepository({required List<Business> hub, required Map<String, Business> byId})
      : _all = List<Business>.unmodifiable(<Business>[
          ...hub,
          for (final Business b in byId.values)
            if (!hub.any((Business h) => h.id == b.id)) b,
        ]),
        _byId = byId;

  final List<Business> _all;
  final Map<String, Business> _byId;

  @override
  List<Business> all() => _all;

  @override
  Business? byId(String id) => _byId[id];
}

/// The student's own services from the dashboard's answer (getMyBusiness), not delisted ones, newest first: each one
/// as its whole page has it when the app holds that, with the dashboard's status (the newer); otherwise made from the
/// dashboard's row, with no description until its page comes.
List<Business> myServerServices({
  required MyBusiness mine,
  required Map<String, Business> held,
  required List<ServiceCategoryRow> categories,
  required Account me,
}) =>
    List<Business>.unmodifiable(<Business>[
      for (final MyService s in mine.services)
        if (s.status != BusinessStatus.unlisted)
          switch (held[s.id]) {
            final Business b? => b.copyWith(
                status: s.status,
                reviewNote: s.reviewNote,
                clearReviewNote: s.reviewNote == null,
              ),
            null => Business(
                id: s.id,
                name: s.name,
                category: serviceCategoryFor(int.tryParse(s.categoryId ?? '') ?? -1, categories),
                ownerId: me.id,
                ownerName: me.username,
                tenantId: me.tenantId,
                description: '',
                priceNote: s.priceNote ?? '',
                hours: s.hours ?? '',
                area: s.area ?? '',
                vouchCount: s.rating?.count ?? 0,
                status: s.status,
                createdAt: s.createdAt,
                reviewNote: s.reviewNote,
              ),
          },
    ]);

// ─── Search ───────────────────────────────────────────────────────────────────

/// What the server's search answered for one question.
@immutable
class ServiceSearchState {
  const ServiceSearchState({this.ids = const <String>[], this.loading = false, this.failure});

  /// The matches, best first.
  final List<String> ids;
  final bool loading;
  final Failed? failure;

  @override
  bool operator ==(Object other) =>
      other is ServiceSearchState && listEquals(other.ids, ids) && other.loading == loading && other.failure == failure;

  @override
  int get hashCode => Object.hash(Object.hashAll(ids), loading, failure);
}

/// The words of a question as the server is asked them: small letters, single spaces, at most
/// [serviceSearchMostLetters].
String serviceSearchWords(String query) {
  final String words = query.trim().toLowerCase().split(RegExp(r'\s+')).where((String w) => w.isNotEmpty).join(' ');
  return words.length > serviceSearchMostLetters ? words.substring(0, serviceSearchMostLetters) : words;
}

/// One question to the server's search (the words typed in Home's search box). It waits [serviceSearchWait] before
/// asking, so a word typed letter by letter is one request: a question no screen watches any more is thrown away
/// (autoDispose) before its wait is over, and asks nothing. One page of matches (up to [servicesPageSize]), which the
/// app also keeps, so a match's page opens at once.
class ServerServiceSearch extends Notifier<ServiceSearchState> {
  ServerServiceSearch(this.query);

  final String query;

  @override
  ServiceSearchState build() {
    final String words = serviceSearchWords(query);
    final String? student = ref.watch(signedInStudentIdProvider);
    ref.watch(browsingCollegeNameProvider);
    if (student == null || words.isEmpty) return const ServiceSearchState();
    final Timer wait = Timer(serviceSearchWait, () => unawaited(_ask(words)));
    ref.onDispose(wait.cancel);
    return const ServiceSearchState(loading: true);
  }

  Future<void> _ask(String words) async {
    final ServicesPage answer = await ref.read(servicesApiProvider).search(words);
    if (!ref.mounted) return;
    takeSpotlightMinRatings(ref, answer.spotlightMinRatings);
    final List<ServiceRecord>? found = answer.services;
    if (found == null) {
      state = ServiceSearchState(failure: answer.failure ?? const Failed(FailureReason.serviceDown));
      return;
    }
    ref.read(serverServicesProvider.notifier).hold(found);
    final Set<String> seen = <String>{};
    state = ServiceSearchState(ids: <String>[
      for (final ServiceRecord r in found)
        if (seen.add(r.id)) r.id,
    ]);
  }
}

final serverServiceSearchProvider =
    NotifierProvider.autoDispose.family<ServerServiceSearch, ServiceSearchState, String>(ServerServiceSearch.new);

// ─── Writes ───────────────────────────────────────────────────────────────────

/// The server build's writes.
class ServerServiceWrites implements ServiceWrites {
  ServerServiceWrites(this._ref);

  final Ref _ref;

  /// The draft last sent to submitService and the request id it went with. Pressing Send again on the SAME entries
  /// after "did not get through" sends the same id, so a service whose answer was lost is not made twice.
  ServiceDraft? _lastDraft;
  String? _lastRequestId;

  ServicesApi get _api => _ref.read(servicesApiProvider);

  ServerServices get _store => _ref.read(serverServicesProvider.notifier);

  /// The dashboard and Account's list read again (the student's services and their statuses).
  void _mineChanged() => unawaited(_ref.read(myBusinessProvider.notifier).load());

  @override
  Future<Outcome> create(ServiceDraft draft) async {
    // The form's own rules first, so a mistake is answered at once; Serverpod checks its rules again.
    final Map<ServiceField, String> problems = draft.problems();
    if (problems.isNotEmpty) return invalidServiceOutcome(problems);
    final String requestId = draft == _lastDraft && _lastRequestId != null ? _lastRequestId! : newRequestId();
    _lastDraft = draft;
    _lastRequestId = requestId;
    final Outcome outcome = await _api.submit(draft, requestId: requestId);
    if (outcome is! Failed) {
      _lastDraft = null;
      _lastRequestId = null;
    }
    if (outcome case Succeeded(:final String id?)) {
      // Fetched in full now (the owner's own look is not a view), so Account and its page have it at once.
      await _store.load(id);
      _mineChanged();
    }
    return outcome;
  }

  @override
  Future<Outcome> saveEdit(String id, ServiceDraft draft) async {
    final Map<ServiceField, String> problems = draft.problems();
    if (problems.isNotEmpty) return invalidServiceOutcome(problems);
    final ServiceWriteAnswer answer = await _api.update(id, draft);
    if (!answer.outcome.succeeded) return answer.outcome;
    final ServiceRecord? service = answer.service;
    if (service != null) _store.put(service);
    _mineChanged();
    unawaited(_store.refresh());
    return Succeeded(id: id);
  }

  @override
  Future<Outcome> delist(String id) async {
    final Outcome outcome = await _api.delist(id);
    if (outcome.succeeded) {
      // Read again: it is Unlisted now, and off the hub.
      await _store.load(id);
      _mineChanged();
      unawaited(_store.refresh());
    }
    return outcome;
  }

  @override
  Outcome approve(String id) => const NotAllowed(staffReviewOnDashboardWords);

  @override
  Outcome reject(String id, String reason) => const NotAllowed(staffReviewOnDashboardWords);
}
