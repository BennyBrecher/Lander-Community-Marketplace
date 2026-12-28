// The DEMO build's service ratings: the ratings kept in this phone's memory, the made-up ones they start with, and
// the calls of [ServiceRatingsApi] answered from them under the same rules as the server (rules approved
// 2026-12-14; lcm_server/lib/src/ratings/ratings_service.dart).
//
// The made-up ratings: a few demo services carry several each, so the Service Hub shows averages to
// compare (Calc Clinic, 4.9 from 7 students); the demo business owner's Dorm Room Haircuts carries three from the
// students in his made-up chats, one of which he reported; and the demo student wrote one about Late Night Deli Run
// that staff removed, so every state of "Rate this service" can be seen from the demo sign-ins. Every text here is
// invented.
//
// "Chat first" is read from the conversations on this phone (features/messages): the student's own copy of a chat
// about the service with its owner, in which both wrote. The ask to rate a service (rule 9: one day after such a chat
// began, its customer gets one notification asking to rate it) is raised whenever the chats or the demo clock change.
//
// None of this reaches the server build: every reader checks `usesServer` first, so the compiler leaves it out.
import 'dart:async';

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
import '../../messages/data/chat_message.dart';
import '../../messages/data/conversation.dart';
import '../../messages/data/messages_repository.dart';
import '../../notifications/data/app_notification.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/data/rating_notifications.dart';
import 'business.dart';
import 'businesses_providers.dart';
import 'service_ratings.dart';

/// One rating of a service as the demo keeps it: who wrote it, and what staff and the owner did with it.
@immutable
class DemoServiceRating {
  const DemoServiceRating({
    required this.id,
    required this.serviceId,
    required this.raterId,
    required this.stars,
    required this.createdAt,
    required this.updatedAt,
    this.body,
    this.reportedAt,
    this.reportedBy,
    this.removedAt,
    this.removedBy,
    this.removedReason,
  });

  final String id;
  final String serviceId;
  final String raterId;
  final int stars;
  final String? body;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? reportedAt;
  final String? reportedBy;
  final DateTime? removedAt;
  final String? removedBy;
  final String? removedReason;

  bool get removed => removedAt != null;

  /// True while a report waits for staff.
  bool get openReport => reportedAt != null && !removed;

  DemoServiceRating copyWith({
    int? stars,
    String? Function()? body,
    DateTime? updatedAt,
    DateTime? Function()? reportedAt,
    String? Function()? reportedBy,
    DateTime? Function()? removedAt,
    String? Function()? removedBy,
    String? Function()? removedReason,
  }) =>
      DemoServiceRating(
        id: id,
        serviceId: serviceId,
        raterId: raterId,
        stars: stars ?? this.stars,
        body: body == null ? this.body : body(),
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        reportedAt: reportedAt == null ? this.reportedAt : reportedAt(),
        reportedBy: reportedBy == null ? this.reportedBy : reportedBy(),
        removedAt: removedAt == null ? this.removedAt : removedAt(),
        removedBy: removedBy == null ? this.removedBy : removedBy(),
        removedReason: removedReason == null ? this.removedReason : removedReason(),
      );
}

// ─── The made-up ratings ──────────────────────────────────────────────────────────────────────────────────────────

/// The reason staff gave for removing the demo student's rating, which staff's Ratings list shows and the demo student
/// is told (demo_rating_notifications.dart types the same words).
const String demoRemovedReason = 'It calls the owner names, which a rating may not do.';

/// The service, the student who rated it, the stars, the text, how long before the app opened, and whether the owner
/// reported it or staff removed it (by whom).
typedef _Seed = ({
  String service,
  String rater,
  int stars,
  String? body,
  Duration ago,
  String? reportedBy,
  String? removedBy,
});

_Seed _seed(
  String service,
  String rater,
  int stars,
  Duration ago, {
  String? body,
  String? reportedBy,
  String? removedBy,
}) =>
    (service: service, rater: rater, stars: stars, body: body, ago: ago, reportedBy: reportedBy, removedBy: removedBy);

/// Oldest first.
final List<_Seed> _seeds = <_Seed>[
  // Calc Clinic: the best-rated service, with enough ratings for its average to show.
  _seed('b20', 's1', 5, const Duration(days: 60), body: 'Explained limits in a way that finally made sense.'),
  _seed('b20', 's2', 5, const Duration(days: 51)),
  _seed('b20', 's3', 5, const Duration(days: 44), body: 'Patient, and the group price is fair.'),
  _seed('b20', 's4', 4, const Duration(days: 33)),
  _seed('b20', 's5', 5, const Duration(days: 25), body: 'Got me through the Calc II final.'),
  _seed('b20', 's6', 5, const Duration(days: 12)),
  _seed('b20', 's7', 5, const Duration(days: 3)),
  // Fade Street.
  _seed('b01', 's2', 5, const Duration(days: 40), body: 'Clean fade, done in twenty minutes.'),
  _seed('b01', 's3', 5, const Duration(days: 31)),
  _seed('b01', 's5', 4, const Duration(days: 22), body: 'Good cut. The basement is hard to find the first time.'),
  _seed('b01', 's8', 5, const Duration(days: 15)),
  _seed('b01', 's10', 4, const Duration(days: 6)),
  // Late Night Deli Run, and the demo student's rating of it that staff removed.
  _seed('b09', 's1', 5, const Duration(days: 35), body: 'Hot pastrami at midnight. Worth every dollar.'),
  _seed('b09', 's4', 4, const Duration(days: 27)),
  _seed('b09', 's6', 5, const Duration(days: 18)),
  _seed('b09', 's12', 4, const Duration(days: 9), body: 'Came in under half an hour.'),
  _seed(
    'b09',
    'me',
    1,
    const Duration(days: 5),
    body: 'Worst sandwich ever and the guy is a total clown.',
    removedBy: 'lander.staff',
  ),
  // Cholent Co-op and Hem & Haw Alterations.
  _seed('b10', 's7', 5, const Duration(days: 29), body: 'Tastes like home on a Thursday night.'),
  _seed('b10', 's9', 4, const Duration(days: 20)),
  _seed('b10', 's11', 5, const Duration(days: 8)),
  _seed('b05', 's3', 4, const Duration(days: 42)),
  _seed('b05', 's8', 4, const Duration(days: 26), body: 'Sleeves came back the right length.'),
  _seed('b05', 's12', 5, const Duration(days: 11)),
  // Screen Doctor: only two, so its average waits below the rule's three until the Rules page asks for fewer.
  _seed('b13', 's5', 5, const Duration(days: 17), body: 'New screen in an hour, and he quoted the part first.'),
  _seed('b13', 's10', 5, const Duration(days: 4)),
  // The demo business owner's Finals Week Coffee Runs (now unlisted), from the student in his made-up chat about it.
  _seed(
    'p04',
    's11',
    5,
    const Duration(days: 19),
    body: 'Two iced coffees, still cold when they reached the library.',
  ),
  // His Dorm Room Haircuts, from the students in his made-up chats; the newest one he reported.
  _seed('p01', 's2', 5, const Duration(days: 8), body: 'Quick and tidy, right on time.'),
  _seed('p01', 's4', 4, const Duration(days: 4)),
  _seed(
    'p01',
    's9',
    2,
    const Duration(days: 1),
    body: 'Made me wait and then rushed the cut.',
    reportedBy: 'demo-owner',
  ),
  // Sample College, so a developer sees a second college's ratings and its staff do not.
  _seed('s01', 'x1', 4, const Duration(days: 14), body: 'A made-up trim at the made-up Sample College.'),
];

/// The made-up ratings as the store keeps them, dated back from [launchedAt] (when the app was opened). A reported
/// one was reported an hour after it was given; the removed one two days after.
List<DemoServiceRating> demoServiceRatingSeeds(DateTime launchedAt) => <DemoServiceRating>[
      for (int i = 0; i < _seeds.length; i++)
        DemoServiceRating(
          id: 'rating-${i + 1}',
          serviceId: _seeds[i].service,
          raterId: _seeds[i].rater,
          stars: _seeds[i].stars,
          body: _seeds[i].body,
          createdAt: launchedAt.subtract(_seeds[i].ago),
          updatedAt: launchedAt.subtract(_seeds[i].ago),
          reportedAt:
              _seeds[i].reportedBy == null ? null : launchedAt.subtract(_seeds[i].ago - const Duration(hours: 1)),
          reportedBy: _seeds[i].reportedBy,
          removedAt:
              _seeds[i].removedBy == null ? null : launchedAt.subtract(_seeds[i].ago - const Duration(days: 2)),
          removedBy: _seeds[i].removedBy,
          removedReason: _seeds[i].removedBy == null ? null : demoRemovedReason,
        ),
    ];

// ─── The store ────────────────────────────────────────────────────────────────────────────────────────────────────

/// Every rating of every service, kept in memory: the made-up ones, then the ones given on this phone. Screens never
/// change it: they go through [DemoServiceRatingsApi], and staff through the dashboard's port (the router's).
class DemoServiceRatingsStore extends Notifier<List<DemoServiceRating>> {
  int _made = 0;

  @override
  List<DemoServiceRating> build() {
    if (usesServer) return const <DemoServiceRating>[];
    // The ask (rule 9) is looked for whenever the chats change, the demo clock jumps, or someone signs in.
    void look() => unawaited(Future<void>.microtask(askWhenDue));
    ref.listen<List<Conversation>>(messagesStoreProvider, (_, _) => look());
    ref.listen<Duration>(demoClockOffsetProvider, (_, _) => look());
    ref.listen<String?>(signedInStudentIdProvider, (_, _) => look());
    return List<DemoServiceRating>.unmodifiable(demoServiceRatingSeeds(ref.read(wallClockProvider)()));
  }

  DateTime get _now => ref.read(demoClockProvider)();

  DemoServiceRating? byId(String id) {
    for (final DemoServiceRating r in state) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// [raterId]'s rating of the service [serviceId], removed or not, or null.
  DemoServiceRating? between(String raterId, String serviceId) {
    for (final DemoServiceRating r in state) {
      if (r.raterId == raterId && r.serviceId == serviceId) return r;
    }
    return null;
  }

  /// Adds [raterId]'s rating of [serviceId], or (one voice) replaces the stars and text of their earlier one.
  DemoServiceRating rate({required String serviceId, required String raterId, required int stars, String? body}) {
    final DateTime now = _now;
    final DemoServiceRating? earlier = between(raterId, serviceId);
    if (earlier != null) {
      final DemoServiceRating changed = earlier.copyWith(stars: stars, body: () => body, updatedAt: now);
      _put(changed);
      return changed;
    }
    _made += 1;
    final DemoServiceRating made = DemoServiceRating(
      id: 'rating-new-$_made',
      serviceId: serviceId,
      raterId: raterId,
      stars: stars,
      body: body,
      createdAt: now,
      updatedAt: now,
    );
    state = List<DemoServiceRating>.unmodifiable(<DemoServiceRating>[...state, made]);
    return made;
  }

  void report(String id, {required String by}) {
    final DemoServiceRating? r = byId(id);
    if (r == null || r.removed || r.reportedAt != null) return;
    _put(r.copyWith(reportedAt: () => _now, reportedBy: () => by));
  }

  void remove(String id, {required String reason, required String by}) {
    final DemoServiceRating? r = byId(id);
    if (r == null || r.removed) return;
    _put(r.copyWith(removedAt: () => _now, removedBy: () => by, removedReason: () => reason));
  }

  /// Its report is decided with that, so it is cleared.
  void restore(String id) {
    final DemoServiceRating? r = byId(id);
    if (r == null || !r.removed) return;
    _put(
      r.copyWith(
        removedAt: () => null,
        removedBy: () => null,
        removedReason: () => null,
        reportedAt: () => null,
        reportedBy: () => null,
      ),
    );
  }

  void keep(String id) {
    final DemoServiceRating? r = byId(id);
    if (r == null || !r.openReport) return;
    _put(r.copyWith(reportedAt: () => null, reportedBy: () => null));
  }

  /// Staff deleted the service [serviceId] for good: its ratings go with it, removed ones too, as on the server.
  void dropService(String serviceId) => state = List<DemoServiceRating>.unmodifiable(
        state.where((DemoServiceRating r) => r.serviceId != serviceId),
      );

  void _put(DemoServiceRating rating) => state = List<DemoServiceRating>.unmodifiable(<DemoServiceRating>[
        for (final DemoServiceRating r in state) r.id == rating.id ? rating : r,
      ]);

  /// Rule 9: a day after a chat about a service began in which the signed-in student and its owner both wrote, the
  /// student is asked once to rate it, unless they rated it already (a removed rating counts). Only chats begun in
  /// the last 30 days count, as on the server.
  void askWhenDue() {
    if (!ref.mounted) return;
    final Account? me = ref.read(currentAccountProvider);
    if (me == null || me.role.usesDashboardOnly) return;
    final DateTime now = _now;
    final List<AppNotification> notes = ref.read(notificationsStoreProvider);
    for (final Conversation c in ref.read(messagesStoreProvider)) {
      if (c.ownerId != me.id || c.subject.kind != ChatSubjectKind.service) continue;
      if (c.startedAt.isAfter(now.subtract(askAfter)) || c.startedAt.isBefore(now.subtract(askLookback))) continue;
      final Business? service = _service(c.subject.id);
      if (service == null || service.ownerId == me.id || service.tenantId != me.tenantId) continue;
      if (service.status != BusinessStatus.available && service.status != BusinessStatus.unlisted) continue;
      if (c.peerId != service.ownerId || !bothWrote(c, me.id, service.ownerId)) continue;
      if (between(me.id, service.id) != null) continue;
      final String route = RoutePaths.rateService(service.id);
      if (notes.any((AppNotification n) => n.recipientId == me.id && isRatingAsk(n, route))) continue;
      ref
          .read(notificationsStoreProvider.notifier)
          .ratingAsk(studentId: me.id, serviceId: service.id, serviceName: service.name);
    }
  }

  Business? _service(String id) {
    for (final Business b in ref.read(allBusinessesProvider)) {
      if (b.id == id) return b;
    }
    return null;
  }
}

final NotifierProvider<DemoServiceRatingsStore, List<DemoServiceRating>> demoServiceRatingsProvider =
    NotifierProvider<DemoServiceRatingsStore, List<DemoServiceRating>>(DemoServiceRatingsStore.new);

/// How long after a chat about a service began its customer is asked to rate it, and how far back the ask looks
/// (the server's own two numbers).
const Duration askAfter = Duration(days: 1);
const Duration askLookback = Duration(days: 30);

/// True when [a] and [b] have each written at least one message in [c].
bool bothWrote(Conversation c, String a, String b) =>
    c.messages.any((ChatMessage m) => m.senderId == a) && c.messages.any((ChatMessage m) => m.senderId == b);

// ─── The calls ────────────────────────────────────────────────────────────────────────────────────────────────────

/// What the demo says to someone who is not signed in, and to an admin account (which rates nothing).
const String demoRatingsSignedOutWords = 'Sign in to rate services.';
const String demoStaffRateNothingWords = 'College staff accounts review LCM; they do not rate services.';

class DemoServiceRatingsApi implements ServiceRatingsApi {
  DemoServiceRatingsApi(this._ref);

  final Ref _ref;

  Failed? get _down => demoNetworkFailure(_ref.read(demoConnectionProvider));

  DemoServiceRatingsStore get _store => _ref.read(demoServiceRatingsProvider.notifier);

  /// The service [id] as the signed-in person may see it (its flyer's rule), or null.
  Business? _visible(String id) => _ref.read(businessByIdProvider(id));

  static ServiceRating _view(DemoServiceRating r, {required bool owner}) => ServiceRating(
        id: r.id,
        stars: r.stars,
        body: r.body,
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
        reported: owner && r.reportedAt != null,
      );

  /// True when [me] and the owner of [service] both wrote in [me]'s copy of a chat about it.
  bool _chatted(Account me, Business service) => _ref.read(messagesStoreProvider).any(
        (Conversation c) =>
            c.ownerId == me.id &&
            c.subject.kind == ChatSubjectKind.service &&
            c.subject.id == service.id &&
            c.peerId == service.ownerId &&
            bothWrote(c, me.id, service.ownerId),
      );

  /// Why [me] may not rate [service] now, or null when they may. The server asks in the same order.
  RateRefusal? _refusal(Account me, Business service) {
    if (service.ownerId == me.id) return RateRefusal.ownService;
    if (service.status != BusinessStatus.available && service.status != BusinessStatus.unlisted) {
      return RateRefusal.notFound;
    }
    if (_store.between(me.id, service.id)?.removed ?? false) return RateRefusal.removed;
    if (!_chatted(me, service)) return RateRefusal.chatFirst;
    return null;
  }

  @override
  Future<ServiceRatingsAnswer> load(String serviceId, {String? cursor}) async {
    final Failed? down = _down;
    if (down != null) return ServiceRatingsNotLoaded(RatingsProblem(down.plainSentence, canRetry: true));
    final Account? me = _ref.read(currentAccountProvider);
    if (me == null) return const ServiceRatingsNotLoaded(RatingsProblem(demoRatingsSignedOutWords));
    final Business? service = _visible(serviceId);
    if (service == null) return ServiceRatingsNotLoaded(RatingsProblem(rateRefusalWords(RateRefusal.notFound)));
    final bool owner = service.ownerId == me.id;
    final List<DemoServiceRating> all = _ref.read(demoServiceRatingsProvider);
    final List<DemoServiceRating> shown = <DemoServiceRating>[
      for (final DemoServiceRating r in all)
        if (r.serviceId == serviceId && !r.removed) r,
    ]..sort((DemoServiceRating a, DemoServiceRating b) => b.createdAt.compareTo(a.createdAt));
    final int start = int.tryParse(cursor ?? '') ?? 0;
    final List<DemoServiceRating> page = shown.skip(start).take(serviceRatingsPageSize).toList();
    final int next = start + page.length;
    final DemoServiceRating? mine = _store.between(me.id, serviceId);
    final RateRefusal? refusal = me.role.usesDashboardOnly ? null : _refusal(me, service);
    return ServiceRatingsLoaded(
      ServiceRatingsPage(
        serviceId: serviceId,
        summary: RatingSummary.of(<int>[for (final DemoServiceRating r in shown) r.stars]),
        ratings: <ServiceRating>[for (final DemoServiceRating r in page) _view(r, owner: owner)],
        nextCursor: next < shown.length ? '$next' : null,
        mine: mine == null || mine.removed ? null : _view(mine, owner: false),
        mayRate: !me.role.usesDashboardOnly && refusal == null,
        refusal: refusal,
        mayReport: owner,
        removedReason: mine != null && mine.removed ? mine.removedReason : null,
      ),
    );
  }

  @override
  Future<Outcome> rate(String serviceId, {required int stars, String? body}) async {
    final Failed? down = _down;
    if (down != null) return down;
    final Account? me = _ref.read(currentAccountProvider);
    if (me == null) return const NotAllowed(demoRatingsSignedOutWords);
    if (me.role.usesDashboardOnly) return const NotAllowed(demoStaffRateNothingWords);
    // The entries first, as the server checks them first.
    if (stars < lowestStars || stars > highestStars) {
      return const Invalid(<String, String>{ratingStarsField: chooseStarsWords});
    }
    final String? text = tidyRatingText(body);
    if (text != null && ratingTextLength(text) > ratingTextMax) {
      return const Invalid(<String, String>{ratingBodyField: ratingTextTooLongWords});
    }
    final Business? service = _visible(serviceId);
    if (service == null) return NotAllowed(rateRefusalWords(RateRefusal.notFound));
    final RateRefusal? refusal = _refusal(me, service);
    if (refusal != null) return NotAllowed(rateRefusalWords(refusal));
    _store.rate(serviceId: serviceId, raterId: me.id, stars: stars, body: text);
    final NotificationsStore notes = _ref.read(notificationsStoreProvider.notifier)
      ..serviceRated(ownerId: service.ownerId, serviceId: service.id, serviceName: service.name, stars: stars);
    // The ask to rate it is answered, so it leaves the student's list (the server deletes it in the same step).
    notes.dropRatingAsk(studentId: me.id, rateRoute: RoutePaths.rateService(service.id));
    return const Succeeded();
  }

  @override
  Future<Outcome> report(String ratingId) async {
    final Failed? down = _down;
    if (down != null) return down;
    final Account? me = _ref.read(currentAccountProvider);
    final DemoServiceRating? rating = _store.byId(ratingId);
    final Business? service = rating == null ? null : _visible(rating.serviceId);
    if (me == null || rating == null || rating.removed || service == null || service.ownerId != me.id) {
      return const NotAllowed(noSuchServiceRatingWords);
    }
    _store.report(ratingId, by: me.id);
    return const Succeeded();
  }
}
