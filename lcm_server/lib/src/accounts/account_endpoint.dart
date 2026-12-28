// The Account endpoints of SDD table T-api: getMe, completeOnboarding, updateMyProfile, listMyPosts, plus listMajors.
// Authority: own account and posts only; the list of majors is the same for everyone.
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../listings/listings_service.dart';
import '../shared/guard.dart';
import '../shared/rule_failure.dart';
import 'accounts_service.dart';
import 'majors_service.dart';

class AccountEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _listings = ListingsService();
  static const _majors = MajorsService();

  /// Every method needs a valid Keycloak token; Serverpod refuses the call before it starts otherwise.
  @override
  bool get requireLogin => true;

  /// The caller's own profile. A new student's first call creates it (verified school email only).
  Future<AccountResult> getMe(Session session) => guard(
    session,
    'getMe',
    onFailure: (outcome) => AccountResult(outcome: outcome),
    body: () async {
      final student = await _accounts.currentStudent(session);
      return AccountResult(
        outcome: successOutcome(),
        account: await _accounts.viewOf(session, student),
      );
    },
  );

  /// The wizard's Done: saves the major and unlocks listing, bidding, claiming and chat (SDD 7.4).
  Future<AccountResult> completeOnboarding(
    Session session,
    String major, {
    int? avatarPhotoId,
  }) => guard(
    session,
    'completeOnboarding',
    onFailure: (outcome) => AccountResult(outcome: outcome),
    body: () async {
      final student = await _accounts.completeOnboarding(
        session,
        major: major,
        avatarPhotoId: avatarPhotoId,
      );
      return AccountResult(
        outcome: successOutcome(),
        account: await _accounts.viewOf(session, student),
      );
    },
  );

  /// Changes the major or the profile picture. Leaving a value out keeps it; removeAvatar returns to initials.
  Future<AccountResult> updateMyProfile(
    Session session, {
    String? major,
    int? avatarPhotoId,
    bool removeAvatar = false,
  }) => guard(
    session,
    'updateMyProfile',
    onFailure: (outcome) => AccountResult(outcome: outcome),
    body: () async {
      final student = await _accounts.updateProfile(
        session,
        major: major,
        avatarPhotoId: avatarPhotoId,
        removeAvatar: removeAvatar,
      );
      return AccountResult(
        outcome: successOutcome(),
        account: await _accounts.viewOf(session, student),
      );
    },
  );

  /// The list of majors, in order, retired ones included and marked. For anyone with a profile: the wizard asks
  /// for it before sign-up is finished.
  Future<MajorsResult> listMajors(Session session) => guard(
    session,
    'listMajors',
    onFailure: (outcome) => MajorsResult(outcome: outcome, majors: []),
    body: () async {
      await _accounts.currentStudent(session);
      return MajorsResult(
        outcome: successOutcome(),
        majors: await _majors.views(session),
      );
    },
  );

  /// The caller's own listings with their status, newest first (SDD 7.3, Owner management). Own services and
  /// Looking For posts join this answer when those modules are built.
  Future<MyPostsResult> listMyPosts(Session session) => guard(
    session,
    'listMyPosts',
    onFailure: (outcome) => MyPostsResult(outcome: outcome, listings: []),
    body: () async {
      final student = await _accounts.currentStudent(session);
      return MyPostsResult(
        outcome: successOutcome(),
        listings: await _listings.cardsOfSeller(session, student),
      );
    },
  );
}
