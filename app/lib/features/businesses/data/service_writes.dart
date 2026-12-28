// Every change to a service goes through here: creating, editing, delisting (the owner's three, SRS 3.4) and
// approving or turning down (the admins', SRS 2.3 C). Each one answers with an Outcome (SRS 4.4, "Request
// outcomes"): Succeeded, Invalid (a sentence per field), NotAllowed, or Failed.
//
// [ServiceWrites] is the interface the screens know; each method that travels answers LATER (a Future), because a real
// request goes to a server and back. Two classes fill it in: [DemoServiceWrites] here, the practice copy's pretend
// server, and ServerServiceWrites (server_services.dart), which sends each one to Serverpod. Approving and turning down
// are the practice copy's own: in the server build staff review on the dashboard, and those two refuse.
//
// The practice copy plays the part of the server, in the order a server would work:
//   1. the request has to get through: the demo connection (Settings → Demo controls) can stop it;
//   2. the person asking has to be allowed (SRS 5.2): only the owner changes a service, only a student creates one,
//      only an admin of that college reviews one;
//   3. the service has to exist and be in a state where the change makes sense;
//   4. what was typed must pass the same rules the form checks (service_draft.dart);
//   5. only then does the store change.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_network.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/util/words.dart' show asSentence;
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../../notifications/data/app_notification.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/data/simulated_interest.dart';
import '../../settings/data/notification_settings.dart';
import 'business.dart';
import 'businesses_providers.dart';
import 'server_services.dart';
import 'service_draft.dart';

/// The field name the reject outcome uses for its one sentence ("Say why ...").
const String reviewReasonField = 'reason';

/// [problems] (from the form's own rules) as the Invalid outcome the form reads: one sentence per field, under the
/// field's name.
Invalid invalidServiceOutcome(Map<ServiceField, String> problems) =>
    Invalid(<String, String>{for (final MapEntry<ServiceField, String> p in problems.entries) p.key.name: p.value});

abstract interface class ServiceWrites {
  /// Sends [draft] as a new service by the signed-in student, in their college. It waits for review before it goes
  /// on the Service Hub (SRS 3.4). Succeeded carries the new id.
  Future<Outcome> create(ServiceDraft draft);

  /// Saves [draft] over the service [id] (SRS 3.4, Editing A Service). Only its owner may.
  Future<Outcome> saveEdit(String id, ServiceDraft draft);

  /// Delists the service [id]: Unlisted, off the hub at once, openable from bookmarks for its days. Only its owner may.
  Future<Outcome> delist(String id);

  /// Approves the waiting service [id] (college staff of its college, or a developer). Practice copy only.
  Outcome approve(String id);

  /// Turns down the waiting service [id] with [reason]. Practice copy only.
  Outcome reject(String id, String reason);
}

class DemoServiceWrites implements ServiceWrites {
  DemoServiceWrites(this._ref);

  final Ref _ref;

  DateTime get _now => _ref.read(demoClockProvider)();

  Failed? get _networkFailure => demoNetworkFailure(_ref.read(demoConnectionProvider));

  Account? get _me => _ref.read(currentAccountProvider);

  ServiceStore get _store => _ref.read(serviceStoreProvider.notifier);

  /// The service [id] as the store holds it now, of any college, or null.
  Business? _find(String id) {
    for (final Business b in _ref.read(allBusinessesProvider)) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// [id], but only when it belongs to the signed-in student's college (a student never reaches another college's).
  Business? _findInMyCollege(String id) {
    final Business? b = _find(id);
    return b != null && b.tenantId == _me?.tenantId ? b : null;
  }

  static Invalid _invalid(Map<ServiceField, String> problems) => invalidServiceOutcome(problems);

  /// Sends [draft] as a new service by the signed-in student, in their college. It does not go on the Service Hub
  /// yet: it waits in the review queue until college staff (or a developer) approve it (SRS 3.4). Succeeded carries
  /// the new id. Everything happens at once, in memory; the answer is already there when the method returns (the
  /// `async` word only wraps it in the Future the interface asks for).
  @override
  Future<Outcome> create(ServiceDraft draft) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Account? me = _me;
    if (me == null || me.role.usesDashboardOnly) {
      return const NotAllowed('Services are created by students. Sign in with a student account to make one.');
    }
    final Map<ServiceField, String> problems = draft.problems();
    if (problems.isNotEmpty) return _invalid(problems);
    final String id = _store.nextId();
    _store.add(
      Business(
        id: id,
        name: draft.name.trim(),
        category: draft.category!,
        ownerId: me.id,
        ownerName: me.displayName,
        classYear: me.classYear,
        tenantId: me.tenantId,
        description: draft.description.trim(),
        priceNote: draft.priceNote.trim(),
        hours: draft.hours.trim(),
        area: draft.area.trim(),
        vouchCount: 0,
        status: BusinessStatus.waiting,
        createdAt: _now,
      ),
    );
    return Succeeded(id: id);
  }

  /// Saves [draft] over the service [id]: the same id, so the change shows at once everywhere it appears — the
  /// Service Hub, search and bookmarks (SRS 3.4, Editing A Service: "only up to date true info"). Only its owner
  /// may. A service an admin turned down goes back into the review queue with the changes.
  @override
  Future<Outcome> saveEdit(String id, ServiceDraft draft) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Business? before = _findInMyCollege(id);
    if (before == null || before.status == BusinessStatus.unlisted) {
      return const NotAllowed('This service was delisted, so it cannot be changed.');
    }
    if (before.ownerId != _me?.id) return const NotAllowed('Only the student who runs this service can change it.');
    final Map<ServiceField, String> problems = draft.problems();
    if (problems.isNotEmpty) return _invalid(problems);
    final bool resubmitted = before.status == BusinessStatus.notApproved;
    _store.add(
      before.copyWith(
        name: draft.name.trim(),
        category: draft.category,
        description: draft.description.trim(),
        priceNote: draft.priceNote.trim(),
        hours: draft.hours.trim(),
        area: draft.area.trim(),
        status: resubmitted ? BusinessStatus.waiting : null,
        clearReviewNote: resubmitted,
      ),
    );
    return Succeeded(id: id);
  }

  /// Delists the service [id] the way SRS 3.4 says: it is not wiped, it turns Unlisted and is stamped with the
  /// time, so it leaves the Service Hub and search at once but stays openable from bookmarks for 30 days. Only its
  /// owner may.
  @override
  Future<Outcome> delist(String id) async {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final Business? b = _findInMyCollege(id);
    if (b == null || b.status == BusinessStatus.unlisted) return const NotAllowed('This service was already delisted.');
    if (b.ownerId != _me?.id) return const NotAllowed('Only the student who runs this service can delist it.');
    _store.add(b.copyWith(status: BusinessStatus.unlisted, unlistedAt: _now));
    return const Succeeded();
  }

  /// Approves the waiting service [id]: it goes on its college's Service Hub at once, and its owner is a Business
  /// Owner from then on (SRS 3.4). Only college staff of that college, or a developer, may. The owner is told
  /// (slice 4, plan 2.8: "Approvals of my services").
  @override
  Outcome approve(String id) {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final (Business? b, NotAllowed? refused) = _reviewable(id);
    if (refused != null) return refused;
    _store.add(b!.copyWith(status: BusinessStatus.available, clearReviewNote: true));
    _ref.read(notificationsStoreProvider.notifier).raise(
          recipientId: b.ownerId,
          kind: NotificationKind.approvals,
          title: serviceApprovedTitle,
          body: '${b.name} is on the Service Hub now.',
          route: RoutePaths.service(b.id),
          actorId: _me?.id,
        );
    // Demo only: a simulated student bookmarks the new service a few seconds later, so its owner hears of it.
    _ref.read(simulatedInterestProvider).bookmarkSoon(
          ownerId: b.ownerId,
          tenantId: b.tenantId,
          postId: b.id,
          what: 'service',
          title: b.name,
          route: RoutePaths.service(b.id),
        );
    return const Succeeded();
  }

  /// Turns down the waiting service [id] with [reason], which its owner sees on Account; editing it sends it back
  /// for review. The reason must say something (Invalid under "reason" otherwise).
  @override
  Outcome reject(String id, String reason) {
    final Failed? down = _networkFailure;
    if (down != null) return down;
    final (Business? b, NotAllowed? refused) = _reviewable(id);
    if (refused != null) return refused;
    final String why = reason.trim();
    if (why.isEmpty) {
      return const Invalid(<String, String>{reviewReasonField: 'Say why, so the owner knows what to fix.'});
    }
    _store.add(b!.copyWith(status: BusinessStatus.notApproved, reviewNote: why));
    _ref.read(notificationsStoreProvider.notifier).raise(
          recipientId: b.ownerId,
          kind: NotificationKind.approvals,
          title: serviceNotApprovedTitle,
          body: '${b.name}: ${asSentence(why)}',
          route: RoutePaths.service(b.id),
          hasReason: true,
          actorId: _me?.id,
        );
    return const Succeeded();
  }

  /// The waiting service [id] when the signed-in person may review it, or why not.
  (Business?, NotAllowed?) _reviewable(String id) {
    final Account? me = _me;
    if (me == null || !me.role.mayOpenDashboard) {
      return (null, const NotAllowed('Only college staff and developers review services.'));
    }
    final Business? b = _find(id);
    if (b == null || !me.administers(b.tenantId)) {
      return (null, const NotAllowed("This service belongs to another college's staff."));
    }
    if (b.status != BusinessStatus.waiting) return (null, const NotAllowed('This service was already reviewed.'));
    return (b, null);
  }
}

/// The one [ServiceWrites]: the practice copy's pretend server, or in the server build the one that calls Serverpod.
/// Screens call `await ref.read(serviceWritesProvider).create(draft)` and so on.
final Provider<ServiceWrites> serviceWritesProvider = Provider<ServiceWrites>(
  (Ref ref) => usesServer ? ServerServiceWrites(ref) : DemoServiceWrites(ref),
);
