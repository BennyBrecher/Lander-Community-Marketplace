// The Staff and Operations endpoints of SDD table T-api that need a sign-in: the dashboards' calls.
//
// Every method does the same three things in the same order:
//   1. asks admin_gate.dart who the caller is and whether they may do this (staff, developer, or developer
//      with a fresh sign-in). A caller who may not is answered "forbidden" and nothing else happens;
//   2. runs the rule in a service;
//   3. answers with an outcome, like every other LCM endpoint.
// The app hides the dashboard from students, but that is a courtesy. Step 1 is the lock.
import 'package:serverpod/serverpod.dart';

import '../accounts/majors_service.dart';
import '../demo/demo_service.dart';
import '../generated/protocol.dart';
import '../listings/categories_service.dart';
import '../matching/embedding_store.dart';
import '../meals/meal_menu_service.dart';
import '../operations/ops_service.dart';
import '../ratings/ratings_service.dart';
import '../settings/settings_service.dart';
import '../shared/guard.dart';
import '../shared/rule_failure.dart';
import 'activity_service.dart';
import 'admin_audit_log.dart';
import 'admin_gate.dart';
import 'admin_service.dart';
import 'staff_invite_service.dart';

class AdminEndpoint extends Endpoint {
  static const _gate = AdminGate();
  static const _admin = AdminService();
  static const _audit = AdminAuditLog();
  static const _settings = SettingsService();
  static const _categories = CategoriesService();
  static const _majors = MajorsService();
  static const _mealDishes = MealMenuService();
  static const _activity = ActivityService();
  static const _ratings = RatingsService();
  static const _embeddings = EmbeddingStore();
  static const _invites = StaffInviteService();

  /// The demo college's service; a test replaces it with one that holds a few rows.
  static DemoService demo = const DemoService();

  OpsService get _ops => OpsService.instance;

  /// Every method needs a valid Keycloak token; Serverpod refuses the call before it starts otherwise.
  @override
  bool get requireLogin => true;

  // -------------------------------------------------------------------------------------------------------
  // Who am I
  // -------------------------------------------------------------------------------------------------------

  /// What the caller may open. Any signed-in student may ask; a plain student is told they are one.
  Future<AdminAccessResult> getAccess(Session session) => guard(
    session,
    'getAccess',
    onFailure: (outcome) => AdminAccessResult(outcome: outcome),
    body: () async => AdminAccessResult(
      outcome: successOutcome(),
      access: await _gate.accessOf(session),
    ),
  );

  // -------------------------------------------------------------------------------------------------------
  // AWS (developer)
  // -------------------------------------------------------------------------------------------------------

  /// The database server, SES, the machine, the alarms and the photo bucket, as AWS reports them.
  Future<CloudOverviewResult> getCloudOverview(
    Session session, {
    bool refresh = false,
  }) => guard(
    session,
    'getCloudOverview',
    onFailure: (outcome) => CloudOverviewResult(outcome: outcome),
    body: () async {
      await _gate.developer(session);
      await _ops.saveWaitingAuditLines(session);
      return CloudOverviewResult(
        outcome: successOutcome(),
        overview: await _ops.overview(refresh: refresh),
      );
    },
  );

  /// Stops the database server. Needs a fresh sign-in and the server's name typed as [confirm].
  Future<DatabaseActionResult> stopDatabase(Session session, String confirm) =>
      guard(
        session,
        'stopDatabase',
        onFailure: (outcome) => DatabaseActionResult(outcome: outcome),
        body: () async {
          final actor = await _gate.freshDeveloper(session);
          return DatabaseActionResult(
            outcome: successOutcome(),
            status: await _ops.stopDatabase(
              session,
              actor: actor,
              typedName: confirm,
            ),
          );
        },
      );

  /// Saves a copy of the whole database now.
  Future<DatabaseActionResult> snapshotDatabase(Session session) => guard(
    session,
    'snapshotDatabase',
    onFailure: (outcome) => DatabaseActionResult(outcome: outcome),
    body: () async {
      final actor = await _gate.developer(session);
      return DatabaseActionResult(
        outcome: successOutcome(),
        status: await _ops.snapshotDatabase(session, actor: actor),
      );
    },
  );

  /// Asks SES to email [address] a confirmation link, so that mail can reach it while SES is in its sandbox.
  Future<ActionResult> addTesterEmail(Session session, String address) =>
      _write(session, 'addTesterEmail', () async {
        final actor = await _gate.developer(session);
        await _ops.addTesterEmail(session, actor: actor, address: address);
      });

  /// This month's AWS charges so far. Answers from a reading up to a day old unless [refresh]; each fresh
  /// reading costs one cent.
  Future<CostResult> getMonthCost(Session session, {bool refresh = false}) =>
      guard(
        session,
        'getMonthCost',
        onFailure: (outcome) => CostResult(outcome: outcome),
        body: () async {
          await _gate.developer(session);
          final cost = await _ops.monthCost(refresh: refresh);
          return CostResult(
            outcome: successOutcome(),
            monthToDateUsd: cost.amount,
            readAt: cost.readAt,
          );
        },
      );

  /// The server, its database, Keycloak, the deployed build and the certificate.
  Future<SystemHealthResult> getHealth(Session session) => guard(
    session,
    'getHealth',
    onFailure: (outcome) => SystemHealthResult(outcome: outcome),
    body: () async {
      await _gate.developer(session);
      return SystemHealthResult(
        outcome: successOutcome(),
        health: await _ops.health(session),
      );
    },
  );

  // -------------------------------------------------------------------------------------------------------
  // Colleges
  // -------------------------------------------------------------------------------------------------------

  Future<AdminCollegesResult> listColleges(Session session) => guard(
    session,
    'listColleges',
    onFailure: (outcome) => AdminCollegesResult(outcome: outcome, colleges: []),
    body: () async {
      await _gate.developer(session);
      return AdminCollegesResult(
        outcome: successOutcome(),
        colleges: await _admin.colleges(session),
      );
    },
  );

  /// Adds a college and the school email endings that belong to it.
  Future<AdminCollegesResult> addCollege(
    Session session,
    String name,
    String shortName,
    List<String> emailDomains,
  ) => guard(
    session,
    'addCollege',
    onFailure: (outcome) => AdminCollegesResult(outcome: outcome, colleges: []),
    body: () async {
      final actor = await _gate.developer(session);
      await _admin.addCollege(
        session,
        actor: actor,
        name: name,
        shortName: shortName,
        emailDomains: emailDomains,
      );
      return AdminCollegesResult(
        outcome: successOutcome(),
        colleges: await _admin.colleges(session),
      );
    },
  );

  /// One college's figures: counts only. Staff get their own college; a developer may name any.
  Future<CollegeSummaryResult> getCollegeSummary(
    Session session, {
    int? collegeId,
  }) => guard(
    session,
    'getCollegeSummary',
    onFailure: (outcome) => CollegeSummaryResult(outcome: outcome),
    body: () async {
      final viewer = await _gate.staff(session);
      return CollegeSummaryResult(
        outcome: successOutcome(),
        summary: await _admin.summary(
          session,
          viewer: viewer,
          developer: viewer.role == StudentRole.developer,
          collegeId: collegeId,
        ),
      );
    },
  );

  /// Sign-ups, listings and messages for every day since counting started, kept even when rows are deleted
  /// later. Staff get their own college; a developer may name one, or pass null for every real college added
  /// together (the test data college is never in it).
  Future<LifetimeActivityResult> getLifetimeActivity(
    Session session, {
    int? collegeId,
  }) => guard(
    session,
    'getLifetimeActivity',
    onFailure: (outcome) => LifetimeActivityResult(outcome: outcome),
    body: () async {
      final viewer = await _gate.staff(session);
      return LifetimeActivityResult(
        outcome: successOutcome(),
        activity: await _activity.read(
          session,
          viewer: viewer,
          developer: viewer.role == StudentRole.developer,
          collegeId: collegeId,
        ),
      );
    },
  );

  /// Empties the lifetime chart and starts counting again now. Needs a fresh sign-in and the words
  /// "reset activity" typed as [confirm].
  Future<ActionResult> resetLifetimeActivity(Session session, String confirm) =>
      _write(session, 'resetLifetimeActivity', () async {
        final actor = await _gate.freshDeveloper(session);
        await _activity.reset(session, actor: actor, typed: confirm);
      });

  // -------------------------------------------------------------------------------------------------------
  // Students (developer)
  // -------------------------------------------------------------------------------------------------------

  /// Students whose username or email holds [query], newest first, at most 50, with how many match in all.
  Future<AdminStudentsResult> findStudents(
    Session session, {
    String? query,
    int? collegeId,
  }) => guard(
    session,
    'findStudents',
    onFailure: (outcome) => AdminStudentsResult(outcome: outcome, students: []),
    body: () async {
      await _gate.developer(session);
      final found = await _admin.findStudents(
        session,
        query: query,
        collegeId: collegeId,
      );
      return AdminStudentsResult(
        outcome: successOutcome(),
        students: found.rows,
        total: found.total,
      );
    },
  );

  Future<ActionResult> setStudentRole(
    Session session,
    int studentId,
    StudentRole role,
  ) => _write(session, 'setStudentRole', () async {
    final actor = await _gate.freshDeveloper(session);
    await _admin.setRole(
      session,
      actor: actor,
      studentId: studentId,
      role: role,
    );
  });

  /// Closes an account (the student can no longer use LCM, and their open auctions are canceled) or opens it again.
  Future<ActionResult> setStudentClosed(
    Session session,
    int studentId,
    bool closed,
  ) => _write(session, 'setStudentClosed', () async {
    final actor = await _gate.developer(session);
    await _admin.setClosed(
      session,
      actor: actor,
      studentId: studentId,
      closed: closed,
    );
  });

  /// What deleting this student would remove. Nothing is kept: the delete is run and rolled back.
  Future<PurgeReport> previewDeleteStudent(Session session, int studentId) =>
      _purge(session, 'previewDeleteStudent', preview: true, () async {
        final actor = await _gate.developer(session);
        return _admin.previewDeleteStudent(
          session,
          actor: actor,
          studentId: studentId,
        );
      });

  /// Deletes a student, everything of theirs, and their sign-in. Needs a fresh sign-in and the student's
  /// username typed as [confirm].
  Future<PurgeReport> deleteStudent(
    Session session,
    int studentId,
    String confirm,
  ) => _purge(session, 'deleteStudent', preview: false, () async {
    final actor = await _gate.freshDeveloper(session);
    return _admin.deleteStudent(
      session,
      actor: actor,
      studentId: studentId,
      typedUsername: confirm,
    );
  });

  // -------------------------------------------------------------------------------------------------------
  // Listings (developer)
  // -------------------------------------------------------------------------------------------------------

  /// Listings whose title holds [query], newest first, at most 50, with how many match in all.
  Future<AdminListingsResult> findListings(
    Session session, {
    String? query,
    int? collegeId,
    ListingStatus? status,
  }) => guard(
    session,
    'findListings',
    onFailure: (outcome) => AdminListingsResult(outcome: outcome, listings: []),
    body: () async {
      await _gate.developer(session);
      final found = await _admin.findListings(
        session,
        query: query,
        collegeId: collegeId,
        status: status,
      );
      return AdminListingsResult(
        outcome: successOutcome(),
        listings: found.rows,
        total: found.total,
      );
    },
  );

  /// Takes a listing off the board (restorable for 30 days unless the Rules page says otherwise), or puts it back.
  /// [reason] is why it is taken down, for its seller to read: 3 to 300 characters. Putting back ignores it.
  Future<ActionResult> setListingListed(
    Session session,
    int listingId,
    bool listed, {
    String? reason,
  }) => _write(session, 'setListingListed', () async {
    final actor = await _gate.developer(session);
    await _admin.setListed(
      session,
      actor: actor,
      listingId: listingId,
      listed: listed,
      reason: reason,
    );
  });

  /// Cancels a listing's open auction and tells its bidders. [reason] (3 to 300 characters) is kept in the audit
  /// log and never shown to them. [sellerReadsReason] true says the dashboard told its reader that the seller reads
  /// the reason; null comes from a dashboard that promised otherwise. For a developer, or that college's own staff.
  Future<ActionResult> cancelAuction(
    Session session,
    int listingId,
    String reason, {
    bool? sellerReadsReason,
  }) => _write(session, 'cancelAuction', () async {
    final actor = await _gate.staff(session);
    await _admin.cancelAuction(
      session,
      actor: actor,
      listingId: listingId,
      reason: reason,
      sellerReadsReason: sellerReadsReason ?? false,
    );
  });

  Future<PurgeReport> previewDeleteListing(Session session, int listingId) =>
      _purge(session, 'previewDeleteListing', preview: true, () async {
        await _gate.developer(session);
        return _admin.previewDeleteListing(session, listingId: listingId);
      });

  /// Deletes a listing for good. Needs a fresh sign-in and the listing's title typed as [confirm].
  /// [reason] is why, for its seller to read: 3 to 300 characters.
  Future<PurgeReport> deleteListing(
    Session session,
    int listingId,
    String confirm, {
    String? reason,
  }) => _purge(session, 'deleteListing', preview: false, () async {
    final actor = await _gate.freshDeveloper(session);
    return _admin.deleteListing(
      session,
      actor: actor,
      listingId: listingId,
      typedTitle: confirm,
      reason: reason,
    );
  });

  // -------------------------------------------------------------------------------------------------------
  // Services (developer)
  // -------------------------------------------------------------------------------------------------------

  /// Services whose name holds [query], newest first, at most 50, with how many match in all.
  Future<AdminServicesResult> findServices(
    Session session, {
    String? query,
    int? collegeId,
    ServiceStatus? status,
  }) => guard(
    session,
    'findServices',
    onFailure: (outcome) => AdminServicesResult(outcome: outcome, services: []),
    body: () async {
      await _gate.developer(session);
      final found = await _admin.findServices(
        session,
        query: query,
        collegeId: collegeId,
        status: status,
      );
      return AdminServicesResult(
        outcome: successOutcome(),
        services: found.rows,
        total: found.total,
      );
    },
  );

  /// Takes an approved service off the Service Hub (restorable for 30 days unless the Rules page says
  /// otherwise), or puts it back. [reason] is why it is taken down, for its owner to read: 3 to 300 characters.
  /// Putting back ignores it.
  Future<ActionResult> setServiceListed(
    Session session,
    int serviceId,
    bool listed, {
    String? reason,
  }) => _write(session, 'setServiceListed', () async {
    final actor = await _gate.developer(session);
    await _admin.setServiceListed(
      session,
      actor: actor,
      serviceId: serviceId,
      listed: listed,
      reason: reason,
    );
  });

  /// What deleting this service would remove. Nothing is kept: the delete is run and rolled back.
  Future<PurgeReport> previewDeleteService(Session session, int serviceId) =>
      _purge(session, 'previewDeleteService', preview: true, () async {
        await _gate.developer(session);
        return _admin.previewDeleteService(session, serviceId: serviceId);
      });

  /// Deletes a service for good. Needs a fresh sign-in and the service's name typed as [confirm].
  /// [reason] is why, for its owner to read: 3 to 300 characters.
  Future<PurgeReport> deleteService(
    Session session,
    int serviceId,
    String confirm, {
    String? reason,
  }) => _purge(session, 'deleteService', preview: false, () async {
    final actor = await _gate.freshDeveloper(session);
    return _admin.deleteService(
      session,
      actor: actor,
      serviceId: serviceId,
      typedName: confirm,
      reason: reason,
    );
  });

  // -------------------------------------------------------------------------------------------------------
  // Looking For posts (developer)
  // -------------------------------------------------------------------------------------------------------

  /// Looking For posts whose title holds [query], newest first, at most 50, with how many match in all.
  Future<AdminRequestsResult> findRequests(
    Session session, {
    String? query,
    int? collegeId,
    LookingForStatus? status,
  }) => guard(
    session,
    'findRequests',
    onFailure: (outcome) => AdminRequestsResult(outcome: outcome, requests: []),
    body: () async {
      await _gate.developer(session);
      final found = await _admin.findRequests(
        session,
        query: query,
        collegeId: collegeId,
        status: status,
      );
      return AdminRequestsResult(
        outcome: successOutcome(),
        requests: found.rows,
        total: found.total,
      );
    },
  );

  /// Takes an open Looking For post off the board: it is marked expired now. [reason] is why, for the
  /// student who posted it to read: 3 to 300 characters.
  Future<ActionResult> closeRequest(
    Session session,
    int requestId, {
    String? reason,
  }) => _write(session, 'closeRequest', () async {
    final actor = await _gate.developer(session);
    await _admin.closeRequest(
      session,
      actor: actor,
      requestId: requestId,
      reason: reason,
    );
  });

  /// What deleting this post would remove. Nothing is kept: the delete is run and rolled back.
  Future<PurgeReport> previewDeleteRequest(Session session, int requestId) =>
      _purge(session, 'previewDeleteRequest', preview: true, () async {
        await _gate.developer(session);
        return _admin.previewDeleteRequest(session, requestId: requestId);
      });

  /// Deletes a Looking For post for good. Needs a fresh sign-in and the post's title typed as [confirm].
  /// [reason] is why, for the student who posted it to read: 3 to 300 characters.
  Future<PurgeReport> deleteRequest(
    Session session,
    int requestId,
    String confirm, {
    String? reason,
  }) => _purge(session, 'deleteRequest', preview: false, () async {
    final actor = await _gate.freshDeveloper(session);
    return _admin.deleteRequest(
      session,
      actor: actor,
      requestId: requestId,
      typedTitle: confirm,
      reason: reason,
    );
  });

  // -------------------------------------------------------------------------------------------------------
  // The service review queue (staff and developers)
  // -------------------------------------------------------------------------------------------------------

  /// Services waiting for review, oldest first, at most 50, with how many wait in all.
  Future<ReviewQueueResult> listReviewQueue(
    Session session, {
    int? collegeId,
  }) => guard(
    session,
    'listReviewQueue',
    onFailure: (outcome) => ReviewQueueResult(outcome: outcome, services: []),
    body: () async {
      final viewer = await _gate.staff(session);
      final found = await _admin.reviewQueue(
        session,
        viewer: viewer,
        developer: viewer.role == StudentRole.developer,
        collegeId: collegeId,
      );
      return ReviewQueueResult(
        outcome: successOutcome(),
        services: found.rows,
        total: found.total,
      );
    },
  );

  /// Approves or turns down a waiting service. Turning it down needs a [reason] of 3 to 300 characters, which
  /// the owner is shown and the log keeps. The owner is notified either way.
  Future<ActionResult> decideService(
    Session session,
    int serviceId,
    bool approve, {
    String? reason,
  }) => _write(session, 'decideService', () async {
    final reviewer = await _gate.staff(session);
    await _admin.decideService(
      session,
      reviewer: reviewer,
      developer: reviewer.role == StudentRole.developer,
      serviceId: serviceId,
      approve: approve,
      reason: reason,
    );
  });

  // -------------------------------------------------------------------------------------------------------
  // Ratings (staff and developers)
  // -------------------------------------------------------------------------------------------------------

  /// Ratings with who wrote them, one page of at most 50 from [offset] (none or 0 for the first page, 50 for the next):
  /// open reports first, then the newest, with how many match in all. Staff see their own college; a developer
  /// sees every college, or [collegeId]. [filter] is all (null), reported (an open report) or removed.
  Future<AdminRatingsResult> findRatings(
    Session session, {
    int? collegeId,
    RatingFilter? filter,
    int? offset,
  }) => guard(
    session,
    'findRatings',
    onFailure: (outcome) => AdminRatingsResult(outcome: outcome, ratings: []),
    body: () async {
      final viewer = await _gate.staff(session);
      final found = await _ratings.staffList(
        session,
        viewer: viewer,
        developer: viewer.role == StudentRole.developer,
        collegeId: collegeId,
        filter: filter,
        offset: offset ?? 0,
      );
      return AdminRatingsResult(
        outcome: successOutcome(),
        ratings: found.rows,
        total: found.total,
      );
    },
  );

  /// Removes a rating: it is no longer shown or counted, its writer is told, and they cannot rate that service
  /// or student again. Needs a [reason] of 3 to 300 characters, which its writer is told and the log keeps.
  Future<ActionResult> removeRating(
    Session session,
    int ratingId,
    String reason,
  ) => _write(session, 'removeRating', () async {
    final actor = await _gate.staff(session);
    await _ratings.remove(
      session,
      actor: actor,
      developer: actor.role == StudentRole.developer,
      ratingId: ratingId,
      reason: reason,
    );
  });

  /// Puts a removed rating back as it was.
  Future<ActionResult> restoreRating(Session session, int ratingId) =>
      _write(session, 'restoreRating', () async {
        final actor = await _gate.staff(session);
        await _ratings.restore(
          session,
          actor: actor,
          developer: actor.role == StudentRole.developer,
          ratingId: ratingId,
        );
      });

  /// Keeps a reported rating as it is and clears its report.
  Future<ActionResult> keepRating(Session session, int ratingId) =>
      _write(session, 'keepRating', () async {
        final actor = await _gate.staff(session);
        await _ratings.keep(
          session,
          actor: actor,
          developer: actor.role == StudentRole.developer,
          ratingId: ratingId,
        );
      });

  // -------------------------------------------------------------------------------------------------------
  // Sign-ins in Keycloak (developer)
  // -------------------------------------------------------------------------------------------------------

  /// Keycloak's sign-ins (at most 100) with Keycloak's own count of how many match.
  Future<LoginsResult> listLogins(Session session, {String? query}) => guard(
    session,
    'listLogins',
    onFailure: (outcome) =>
        LoginsResult(outcome: outcome, configured: true, logins: []),
    body: () async {
      await _gate.developer(session);
      final answer = await _admin.logins(session, query: query);
      return LoginsResult(
        outcome: successOutcome(),
        configured: answer.configured,
        logins: answer.logins,
        total: answer.total,
      );
    },
  );

  /// Removes a sign-in that has no LCM profile.
  Future<ActionResult> deleteLogin(Session session, String keycloakUserId) =>
      _write(session, 'deleteLogin', () async {
        final actor = await _gate.freshDeveloper(session);
        await _admin.deleteLogin(
          session,
          actor: actor,
          keycloakUserId: keycloakUserId,
        );
      });

  Future<ActionResult> resendVerification(
    Session session,
    String keycloakUserId,
  ) => _write(session, 'resendVerification', () async {
    final actor = await _gate.developer(session);
    await _admin.resendVerification(
      session,
      actor: actor,
      keycloakUserId: keycloakUserId,
    );
  });

  // -------------------------------------------------------------------------------------------------------
  // Staff invitations (developer): college staff join only this way
  // -------------------------------------------------------------------------------------------------------

  /// Invites [email] to be staff of [collegeId]: makes their Keycloak sign-in and has Keycloak email them a
  /// link to set a password. When the email did not go, the invitation is kept and [StaffInviteResult.note]
  /// says so, for the dashboard to offer "Send again".
  Future<StaffInviteResult> inviteStaff(
    Session session,
    int collegeId,
    String name,
    String email,
  ) => _staffInvite(session, 'inviteStaff', (actor) async {
    final made = await _invites.invite(
      session,
      actor: actor,
      collegeId: collegeId,
      name: name,
      email: email,
    );
    return (made.invite, made.note);
  });

  /// Every staff invitation, or [collegeId]'s, newest first.
  Future<StaffInvitesResult> listStaffInvites(
    Session session, {
    int? collegeId,
  }) => guard(
    session,
    'listStaffInvites',
    onFailure: (outcome) => StaffInvitesResult(outcome: outcome, invites: []),
    body: () async {
      await _gate.developer(session);
      return StaffInvitesResult(
        outcome: successOutcome(),
        invites: await _invites.list(session, collegeId: collegeId),
      );
    },
  );

  /// Emails the link again and gives it the rule's days from now. Only while waiting or expired.
  Future<StaffInviteResult> resendStaffInvite(Session session, int inviteId) =>
      _staffInvite(
        session,
        'resendStaffInvite',
        (actor) async => (
          await _invites.resend(session, actor: actor, inviteId: inviteId),
          null,
        ),
      );

  /// Withdraws an invitation that was not accepted, and removes its unused sign-in.
  Future<StaffInviteResult> withdrawStaffInvite(
    Session session,
    int inviteId,
  ) => _staffInvite(session, 'withdrawStaffInvite', (actor) async {
    final done = await _invites.withdraw(
      session,
      actor: actor,
      inviteId: inviteId,
    );
    return (done.invite, done.note);
  });

  // -------------------------------------------------------------------------------------------------------
  // The demo college (developer)
  // -------------------------------------------------------------------------------------------------------

  Future<DemoStatusResult> getDemoStatus(Session session) =>
      _demo(session, 'getDemoStatus', (actor) async {});

  /// Creates the demo college if needed and loads the seed listings into it.
  Future<DemoStatusResult> populateDemo(Session session) =>
      _demo(session, 'populateDemo', (actor) => demo.populate(session, actor));

  /// Empties the demo college. Needs the words "clear test data" typed as [confirm].
  Future<DemoStatusResult> clearDemo(Session session, String confirm) => _demo(
    session,
    'clearDemo',
    (actor) => demo.clear(session, actor, confirm),
  );

  /// Browse [collegeId] instead of your own college (read only), or pass null to go back.
  Future<DemoStatusResult> setViewingCollege(Session session, int? collegeId) =>
      _demo(
        session,
        'setViewingCollege',
        (actor) => demo.setViewing(session, actor, collegeId),
      );

  // -------------------------------------------------------------------------------------------------------
  // Categories (developer). There is no delete: posts point at their category, so retiring is the removal.
  // -------------------------------------------------------------------------------------------------------

  /// Every category of [kind] (of every board when null), retired ones included, with how many posts use each.
  Future<AdminCategoriesResult> listCategoriesAdmin(
    Session session, {
    CategoryKind? kind,
  }) => _taxonomy(session, 'listCategoriesAdmin', kind, (actor) async => null);

  /// Adds a category last among its siblings. [parentId] null adds a top-level one; a child cannot be given
  /// children. The slug is made from [name] and never changes. Answers with the board's categories.
  Future<AdminCategoriesResult> addCategory(
    Session session,
    CategoryKind kind,
    int? parentId,
    String name,
    bool freeOnly,
  ) => _taxonomy(
    session,
    'addCategory',
    kind,
    (actor) => _categories.add(
      session,
      actor: actor,
      kind: kind,
      parentId: parentId,
      name: name,
      freeOnly: freeOnly,
    ),
  );

  /// Renames a category or changes its free-only flag. Answers with its board's categories.
  Future<AdminCategoriesResult> updateCategory(
    Session session,
    int id,
    String name,
    bool freeOnly,
  ) => _taxonomy(
    session,
    'updateCategory',
    null,
    (actor) => _categories.update(
      session,
      actor: actor,
      id: id,
      name: name,
      freeOnly: freeOnly,
    ),
  );

  /// Puts one level of a board in the order of [orderedIds], which must name exactly the categories at that
  /// level ([parentId] null is the top level).
  Future<AdminCategoriesResult> reorderCategories(
    Session session,
    CategoryKind kind,
    int? parentId,
    List<int> orderedIds,
  ) => _taxonomy(session, 'reorderCategories', kind, (actor) async {
    await _categories.reorder(
      session,
      actor: actor,
      kind: kind,
      parentId: parentId,
      orderedIds: orderedIds,
    );
    return null;
  });

  /// Retires a category, or offers it again. The board's catch-all "Other" and a board's last open top-level
  /// category are refused.
  Future<AdminCategoriesResult> setCategoryRetired(
    Session session,
    int id,
    bool retired,
  ) => _taxonomy(
    session,
    'setCategoryRetired',
    null,
    (actor) => _categories.setRetired(
      session,
      actor: actor,
      id: id,
      retired: retired,
    ),
  );

  // -------------------------------------------------------------------------------------------------------
  // Majors (developer): one list for every college. There is no delete: a major is retired, or merged into another.
  // -------------------------------------------------------------------------------------------------------

  /// Every major in order, retired ones included, with how many students and listings carry each.
  Future<AdminMajorsResult> listMajorsAdmin(Session session) =>
      _majorList(session, 'listMajorsAdmin', (actor) async {});

  /// Adds a major last on the list. Answers with all majors, as every call here does.
  Future<AdminMajorsResult> addMajor(Session session, String name) =>
      _majorList(
        session,
        'addMajor',
        (actor) => _majors.add(session, actor: actor, name: name),
      );

  /// Renames a major; the students and listings that carry it follow.
  Future<AdminMajorsResult> updateMajor(Session session, int id, String name) =>
      _majorList(
        session,
        'updateMajor',
        (actor) => _majors.rename(session, actor: actor, id: id, name: name),
      );

  /// Puts the list in the order of [ids], which must name every major once.
  Future<AdminMajorsResult> reorderMajors(Session session, List<int> ids) =>
      _majorList(
        session,
        'reorderMajors',
        (actor) => _majors.reorder(session, actor: actor, ids: ids),
      );

  /// Retires a major, or offers it again. The last open major cannot be retired.
  Future<AdminMajorsResult> setMajorRetired(
    Session session,
    int id,
    bool retired,
  ) => _majorList(
    session,
    'setMajorRetired',
    (actor) =>
        _majors.setRetired(session, actor: actor, id: id, retired: retired),
  );

  /// Moves every student and listing under [fromId] to [intoId], and takes [fromId] off the list for good.
  Future<AdminMajorsResult> mergeMajor(
    Session session,
    int fromId,
    int intoId,
  ) => _majorList(
    session,
    'mergeMajor',
    (actor) =>
        _majors.merge(session, actor: actor, fromId: fromId, intoId: intoId),
  );

  // -------------------------------------------------------------------------------------------------------
  // Meal menu (developer): meals/meal_menu_service.dart. College staff do not edit it. There is no delete: a dish
  // is switched off, and old meals keep the name they were made with.
  // -------------------------------------------------------------------------------------------------------

  /// Every dish of [collegeId], switched-off ones included, lunch first, each meal in its order.
  Future<AdminMealDishesResult> listMealDishes(
    Session session,
    int collegeId,
  ) => _mealMenu(session, 'listMealDishes', collegeId, (actor) async => null);

  /// Adds a dish last on [collegeId]'s [type] menu, served on [weekdays] (Monday 1 to Sunday 7).
  Future<AdminMealDishesResult> addMealDish(
    Session session,
    int collegeId,
    MealType type,
    String name,
    List<int> weekdays,
  ) => _mealMenu(
    session,
    'addMealDish',
    collegeId,
    (actor) => _mealDishes.add(
      session,
      actor: actor,
      collegeId: collegeId,
      type: type,
      name: name,
      weekdays: weekdays,
    ),
  );

  /// Renames a dish or changes its weekdays. Answers with its college's dishes.
  Future<AdminMealDishesResult> updateMealDish(
    Session session,
    int dishId,
    String name,
    List<int> weekdays,
  ) => _mealMenu(
    session,
    'updateMealDish',
    null,
    (actor) => _mealDishes.update(
      session,
      actor: actor,
      dishId: dishId,
      name: name,
      weekdays: weekdays,
    ),
  );

  /// Switches a dish off (it leaves today's menu) or on again. Answers with its college's dishes.
  Future<AdminMealDishesResult> setMealDishActive(
    Session session,
    int dishId,
    bool active,
  ) => _mealMenu(
    session,
    'setMealDishActive',
    null,
    (actor) => _mealDishes.setActive(
      session,
      actor: actor,
      dishId: dishId,
      active: active,
    ),
  );

  /// Puts [collegeId]'s [type] menu in the order of [orderedIds], which must name every dish of that menu,
  /// switched-off ones included, exactly once.
  Future<AdminMealDishesResult> reorderMealDishes(
    Session session,
    int collegeId,
    MealType type,
    List<int> orderedIds,
  ) => _mealMenu(session, 'reorderMealDishes', collegeId, (actor) async {
    await _mealDishes.reorder(
      session,
      actor: actor,
      collegeId: collegeId,
      type: type,
      orderedIds: orderedIds,
    );
    return null;
  });

  // -------------------------------------------------------------------------------------------------------
  // Meaning-based matching (developer): matching/embedding_store.dart
  // -------------------------------------------------------------------------------------------------------

  /// Whether an embedder is set up and answers, its model, and how many available listings and services and
  /// open requests have a current vector, an out-of-date one, or none.
  Future<MatchingStatusResult> getMatchingStatus(Session session) => guard(
    session,
    'getMatchingStatus',
    onFailure: (outcome) => MatchingStatusResult(outcome: outcome),
    body: () async {
      await _gate.developer(session);
      return MatchingStatusResult(
        outcome: successOutcome(),
        status: await _embeddings.status(session),
      );
    },
  );

  /// Runs the filler now: embeds everything matching can search that lacks a current vector, and answers
  /// with what it did. The run is written to the dashboard's log.
  Future<MatchingFillResult> runMatchingFill(Session session) => guard(
    session,
    'runMatchingFill',
    onFailure: (outcome) => MatchingFillResult(outcome: outcome),
    body: () async {
      final actor = await _gate.developer(session);
      final report = await _embeddings.fill(session);
      final made = report.kinds.fold(0, (sum, k) => sum + k.embedded);
      final failed = report.kinds.fold(0, (sum, k) => sum + k.failed);
      await _audit.record(
        session,
        actor: actor,
        action: 'matching.fill',
        detail: report.ran
            ? 'Embedded what was missing or out of date: $made vectors made'
                  '${failed == 0 ? '' : ', $failed not made (the embedder did not answer)'}.'
            : 'Embedded nothing: no embedder is set up.',
      );
      return MatchingFillResult(outcome: successOutcome(), report: report);
    },
  );

  // -------------------------------------------------------------------------------------------------------
  // The rules a developer may change (developer): settings/settings_registry.dart lists them
  // -------------------------------------------------------------------------------------------------------

  /// Every rule with its value now, its default and its limits.
  Future<SettingsResult> listSettings(Session session) =>
      _rules(session, 'listSettings', (actor) async {});

  /// Changes one rule. [value] is text ("30", "2.5"); a value of the wrong kind or outside the rule's limits is
  /// refused as invalid_input with the rule's key as the field.
  Future<SettingsResult> setSetting(
    Session session,
    String key,
    String value,
  ) => _rules(
    session,
    'setSetting',
    (actor) => _settings.set(session, actor: actor, key: key, value: value),
  );

  /// Puts one rule back to its default.
  Future<SettingsResult> resetSetting(Session session, String key) => _rules(
    session,
    'resetSetting',
    (actor) => _settings.reset(session, actor: actor, key: key),
  );

  // -------------------------------------------------------------------------------------------------------
  // The dashboard's own log (developer)
  // -------------------------------------------------------------------------------------------------------

  /// The newest 50 lines, or the 50 before [beforeId].
  Future<AuditLogResult> listAuditLog(Session session, {int? beforeId}) =>
      guard(
        session,
        'listAuditLog',
        onFailure: (outcome) => AuditLogResult(outcome: outcome, entries: []),
        body: () async {
          await _gate.developer(session);
          await _ops.saveWaitingAuditLines(session);
          return AuditLogResult(
            outcome: successOutcome(),
            entries: await _audit.page(session, beforeId: beforeId),
          );
        },
      );

  // -------------------------------------------------------------------------------------------------------

  /// A write that answers with nothing but its outcome.
  Future<ActionResult> _write(
    Session session,
    String operation,
    Future<void> Function() body,
  ) => guard(
    session,
    operation,
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      await body();
      return ActionResult(outcome: successOutcome());
    },
  );

  Future<PurgeReport> _purge(
    Session session,
    String operation,
    Future<PurgeReport> Function() body, {
    required bool preview,
  }) => guard(
    session,
    operation,
    onFailure: (outcome) =>
        PurgeReport(outcome: outcome, counts: [], preview: preview),
    body: body,
  );

  /// Runs one Categories-page action as a developer, then answers with the categories of the board it was
  /// about: [kind], or the board of the row [action] returns, or every board.
  Future<AdminCategoriesResult> _taxonomy(
    Session session,
    String operation,
    CategoryKind? kind,
    Future<Category?> Function(Student actor) action,
  ) => guard(
    session,
    operation,
    onFailure: (outcome) =>
        AdminCategoriesResult(outcome: outcome, categories: []),
    body: () async {
      final actor = await _gate.developer(session);
      final touched = await action(actor);
      return AdminCategoriesResult(
        outcome: successOutcome(),
        categories: await _categories.adminRows(
          session,
          kind: kind ?? touched?.kind,
        ),
      );
    },
  );

  /// Runs one Majors-page action as a developer, then answers with every major as it now stands.
  Future<AdminMajorsResult> _majorList(
    Session session,
    String operation,
    Future<void> Function(Student actor) action,
  ) => guard(
    session,
    operation,
    onFailure: (outcome) => AdminMajorsResult(outcome: outcome, majors: []),
    body: () async {
      await action(await _gate.developer(session));
      return AdminMajorsResult(
        outcome: successOutcome(),
        majors: await _majors.adminRows(session),
      );
    },
  );

  /// Runs one Meal-menu action as a developer, then answers with the dishes of [collegeId], or of the college of
  /// the dish [action] returns.
  Future<AdminMealDishesResult> _mealMenu(
    Session session,
    String operation,
    int? collegeId,
    Future<MealDish?> Function(Student actor) action,
  ) => guard(
    session,
    operation,
    onFailure: (outcome) => AdminMealDishesResult(outcome: outcome, dishes: []),
    body: () async {
      final actor = await _gate.developer(session);
      final touched = await action(actor);
      final college = collegeId ?? touched?.collegeId;
      return AdminMealDishesResult(
        outcome: successOutcome(),
        dishes: college == null
            ? []
            : await _mealDishes.adminRows(session, college),
      );
    },
  );

  /// Runs one Rules-page action as a developer, then answers with every rule as it now stands.
  Future<SettingsResult> _rules(
    Session session,
    String operation,
    Future<void> Function(Student actor) action,
  ) => guard(
    session,
    operation,
    onFailure: (outcome) => SettingsResult(outcome: outcome, settings: []),
    body: () async {
      final actor = await _gate.developer(session);
      await action(actor);
      return SettingsResult(
        outcome: successOutcome(),
        settings: await _settings.rows(session),
      );
    },
  );

  /// Runs one staff-invitation action as a developer and answers with the invitation it touched.
  Future<StaffInviteResult> _staffInvite(
    Session session,
    String operation,
    Future<(StaffInviteRow, String?)> Function(Student actor) action,
  ) => guard(
    session,
    operation,
    onFailure: (outcome) => StaffInviteResult(outcome: outcome),
    body: () async {
      final actor = await _gate.developer(session);
      final (invite, note) = await action(actor);
      return StaffInviteResult(
        outcome: successOutcome(),
        invite: invite,
        note: note,
      );
    },
  );

  /// Runs one demo-college action as a developer, then answers with the demo college as it now stands.
  Future<DemoStatusResult> _demo(
    Session session,
    String operation,
    Future<void> Function(Student actor) action,
  ) => guard(
    session,
    operation,
    onFailure: (outcome) => DemoStatusResult(outcome: outcome),
    body: () async {
      final actor = await _gate.developer(session);
      await action(actor);
      // Read the developer again: setViewingCollege has just changed their row.
      final now = await _gate.developer(session);
      return DemoStatusResult(
        outcome: successOutcome(),
        status: await demo.status(session, now),
      );
    },
  );
}
