// The owner's half of the Student businesses endpoints (SDD table T-api): a student's own business dashboard and
// the owner's own take-down. Authority: own services only. The calls that create, edit and show services to other
// students (submitService, updateMyService, searchServices, getService) are not built yet.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../shared/guard.dart';
import '../shared/rule_failure.dart';
import 'business_service.dart';

class BusinessEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _business = BusinessService();

  /// Every method needs a valid Keycloak token; Serverpod refuses the call before it starts otherwise.
  @override
  bool get requireLogin => true;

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
