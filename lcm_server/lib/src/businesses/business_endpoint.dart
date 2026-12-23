// The Student businesses endpoints (SDD table T-api): the Service Hub's browse and search (searchServices), one
// service's page (getService), creating a service and the owner's edit (submitService, updateMyService), the
// owner's own business dashboard and the owner's own take-down. Authority: a student reads the available services
// of their college; an owner changes their own services only.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../ratings/ratings_service.dart';
import '../shared/guard.dart';
import '../shared/rate_limiter.dart';
import '../shared/rule_failure.dart';
import 'business_service.dart';
import 'service_search.dart';
import 'services_service.dart';

class BusinessEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _business = BusinessService();
  static const _services = ServicesService();
  static const _search = ServiceSearch();
  static const _ratings = RatingsService();

  /// Every method needs a valid Keycloak token; Serverpod refuses the call before it starts otherwise.
  @override
  bool get requireLogin => true;

  /// A page of the Service Hub: the available services of the caller's college. With [query], the services that
  /// hold every word, best match first; without, most ratings first, then newest. [categoryId] narrows to one
  /// category. At most 50 a page. The first page of a browse with no words and no category also carries the
  /// spotlight. At most 60 searches a minute per student, shared with the listings' search.
  Future<ServiceSearchResult> searchServices(
    Session session, {
    String? query,
    int? categoryId,
    String? cursor,
    int pageSize = 20,
  }) => guard(
    session,
    'searchServices',
    onFailure: (outcome) => ServiceSearchResult(outcome: outcome, items: []),
    body: () async {
      final student = await _accounts.currentStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.search);
      return _search.search(
        session,
        caller: student,
        query: query,
        categoryId: categoryId,
        cursor: cursor,
        pageSize: pageSize,
      );
    },
  );

  /// One service's page. An available service opens for any onboarded student of its college; any other state
  /// for its owner and staff only; an unlisted one also for a student who bookmarked it, until it is deleted.
  /// Everyone else is refused in the same words as for a service that does not exist.
  Future<ServiceResult> getService(Session session, int serviceId) => guard(
    session,
    'getService',
    onFailure: (outcome) => ServiceResult(outcome: outcome),
    body: () async {
      final student = await _accounts.currentStudent(session);
      return ServiceResult(
        outcome: successOutcome(),
        service: await _services.detail(session, student, serviceId),
        spotlightMinRatings: await _ratings.spotlightMinRatings(session),
      );
    },
  );

  /// Creates a service; it waits for staff review before it shows on the hub. Needs onboarding, and only a
  /// student may create one (a developer counts as one; college staff do not). A retry with the same request ID
  /// returns the first answer and saves nothing twice.
  Future<SubmitServiceResult> submitService(
    Session session,
    ServiceDraft draft,
    String requestId,
  ) => guard(
    session,
    'submitService',
    requestId: requestId,
    onFailure: (outcome) => SubmitServiceResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      return _services.submit(session, student, draft, requestId);
    },
  );

  /// Changes the caller's own service. An unlisted service cannot be changed; a turned-down one goes back to
  /// review. Another student's service and one that does not exist are refused in the same words.
  Future<ServiceResult> updateMyService(
    Session session,
    int serviceId,
    ServiceDraft draft,
  ) => guard(
    session,
    'updateMyService',
    onFailure: (outcome) => ServiceResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      return ServiceResult(
        outcome: successOutcome(),
        service: await _services.update(session, student, serviceId, draft),
      );
    },
  );

  /// Everything the caller's own services show their owner: the services with their views, bookmarks and chats
  /// (in all, in the last 14 days, and per day), the latest chats and notifications about them, the caller's
  /// rating and the unlisted-post rule. A student with no services gets empty lists.
  Future<MyBusinessResult> getMyBusiness(Session session) => guard(
    session,
    'getMyBusiness',
    onFailure: (outcome) => MyBusinessResult(outcome: outcome),
    body: () async {
      final owner = await _accounts.currentStudent(session);
      // Only an owner can have services, and only an onboarded student can become one. The college a developer
      // is browsing does not matter here: this reads the caller's own rows only.
      if (owner.onboardingCompletedAt == null) {
        throw RuleFailure.forbidden(Reasons.onboardingNeeded);
      }
      return MyBusinessResult(
        outcome: successOutcome(),
        business: await _business.dashboard(session, owner),
      );
    },
  );

  /// The all-time views, bookmarks and chats of the caller's own service [serviceId], one entry per day since it
  /// was created; or, when [serviceId] is null, of the services the dashboard lists added together. Its totals
  /// equal the "in all" figures of getMyBusiness. Another student's service, or one that does not exist, is
  /// refused in the same words.
  Future<MyBusinessHistoryResult> getMyBusinessHistory(
    Session session, {
    int? serviceId,
  }) => guard(
    session,
    'getMyBusinessHistory',
    onFailure: (outcome) => MyBusinessHistoryResult(outcome: outcome),
    body: () async {
      final owner = await _accounts.currentStudent(session);
      // The same door as getMyBusiness: only an onboarded student can own a service.
      if (owner.onboardingCompletedAt == null) {
        throw RuleFailure.forbidden(Reasons.onboardingNeeded);
      }
      return MyBusinessHistoryResult(
        outcome: successOutcome(),
        history: await _business.history(
          session,
          owner,
          serviceId: serviceId,
        ),
      );
    },
  );

  /// The owner takes their own service off the Service Hub. It is deleted for good after the Rules page's
  /// "Keeping an unlisted post" days, exactly as when a developer takes it down. There is no put-back for owners.
  Future<ActionResult> delistMyService(Session session, int serviceId) => guard(
    session,
    'delistMyService',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final owner = await _accounts.onboardedStudent(session);
      await _business.delistMine(
        session,
        owner: owner,
        serviceId: serviceId,
      );
      return ActionResult(outcome: successOutcome());
    },
  );
}
