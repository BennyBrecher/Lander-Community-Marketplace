// The Staff and Operations endpoints of SDD table T-api that need a sign-in: the dashboards' calls.
//
// Every method does the same three things in the same order:
//   1. asks admin_gate.dart who the caller is and whether they may do this (staff, developer, or developer
//      with a fresh sign-in). A caller who may not is answered "forbidden" and nothing else happens;
//   2. runs the rule in a service;
//   3. answers with an outcome, like every other LCM endpoint.
// The app hides the dashboard from students, but that is a courtesy. Step 1 is the lock.
import 'package:serverpod/serverpod.dart';

import '../demo/demo_service.dart';
import '../generated/protocol.dart';
import '../listings/categories_service.dart';
import '../operations/ops_service.dart';
import '../ratings/ratings_service.dart';
import '../settings/settings_service.dart';
import '../shared/guard.dart';
import '../shared/rule_failure.dart';
import 'activity_service.dart';
import 'admin_audit_log.dart';
import 'admin_gate.dart';
import 'admin_service.dart';

class AdminEndpoint extends Endpoint {
  static const _gate = AdminGate();
  static const _admin = AdminService();
  static const _audit = AdminAuditLog();
  static const _settings = SettingsService();
  static const _categories = CategoriesService();
  static const _activity = ActivityService();
  static const _ratings = RatingsService();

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

  /// Closes an account (the student can no longer use LCM; nothing is removed) or opens it again.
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
  Future<ActionResult> setListingListed(
    Session session,
    int listingId,
    bool listed,
  ) => _write(session, 'setListingListed', () async {
    final actor = await _gate.developer(session);
    await _admin.setListed(
      session,
      actor: actor,
      listingId: listingId,
      listed: listed,
    );
  });

  Future<PurgeReport> previewDeleteListing(Session session, int listingId) =>
      _purge(session, 'previewDeleteListing', preview: true, () async {
        await _gate.developer(session);
        return _admin.previewDeleteListing(session, listingId: listingId);
      });

  /// Deletes a listing for good. Needs a fresh sign-in and the listing's title typed as [confirm].
  Future<PurgeReport> deleteListing(
    Session session,
    int listingId,
    String confirm,
  ) => _purge(session, 'deleteListing', preview: false, () async {
    final actor = await _gate.freshDeveloper(session);
    return _admin.deleteListing(
      session,
      actor: actor,
      listingId: listingId,
      typedTitle: confirm,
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
  /// otherwise), or puts it back.
  Future<ActionResult> setServiceListed(
    Session session,
    int serviceId,
    bool listed,
  ) => _write(session, 'setServiceListed', () async {
    final actor = await _gate.developer(session);
    await _admin.setServiceListed(
      session,
      actor: actor,
      serviceId: serviceId,
      listed: listed,
    );
  });

  /// What deleting this service would remove. Nothing is kept: the delete is run and rolled back.
  Future<PurgeReport> previewDeleteService(Session session, int serviceId) =>
      _purge(session, 'previewDeleteService', preview: true, () async {
        await _gate.developer(session);
        return _admin.previewDeleteService(session, serviceId: serviceId);
      });

  /// Deletes a service for good. Needs a fresh sign-in and the service's name typed as [confirm].
  Future<PurgeReport> deleteService(
    Session session,
    int serviceId,
    String confirm,
  ) => _purge(session, 'deleteService', preview: false, () async {
    final actor = await _gate.freshDeveloper(session);
    return _admin.deleteService(
      session,
      actor: actor,
      serviceId: serviceId,
      typedName: confirm,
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

  /// Takes an open Looking For post off the board: it is marked expired now.
  Future<ActionResult> closeRequest(Session session, int requestId) =>
      _write(session, 'closeRequest', () async {
        final actor = await _gate.developer(session);
        await _admin.closeRequest(session, actor: actor, requestId: requestId);
      });

  /// What deleting this post would remove. Nothing is kept: the delete is run and rolled back.
  Future<PurgeReport> previewDeleteRequest(Session session, int requestId) =>
      _purge(session, 'previewDeleteRequest', preview: true, () async {
        await _gate.developer(session);
        return _admin.previewDeleteRequest(session, requestId: requestId);
      });

  /// Deletes a Looking For post for good. Needs a fresh sign-in and the post's title typed as [confirm].
  Future<PurgeReport> deleteRequest(
    Session session,
    int requestId,
    String confirm,
  ) => _purge(session, 'deleteRequest', preview: false, () async {
    final actor = await _gate.freshDeveloper(session);
    return _admin.deleteRequest(
      session,
      actor: actor,
      requestId: requestId,
      typedTitle: confirm,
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
  /// or student again. Needs a [reason] of 3 to 300 characters, which the log keeps.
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
