// The real [AdminApi]: every dashboard and status-page call, through the generated Serverpod client, and the
// translation between Serverpod's shapes and the app's own (admin_models.dart). Server build only.
//
// Two kinds of translation live here, each as a plain function so a test can check it without a server:
// - ANSWERS. Every call comes back with an `outcome` (success, invalid_input, forbidden, temporary_failure) and a
//   sentence. [problemFromOutcome] sorts them the way the whole app does (core/backend/server_outcome.dart) and
//   keeps the two things the dashboards need on top: the server's own sentence, shown as it is, and the marker
//   that says "this needs a password typed in the last few minutes".
// - SHAPES. Ids become text ("42"), times become the device's own time zone, and Serverpod's role and status words
//   become the app's.
//
// A request that never got an answer (no connection, a network filter) becomes a problem too, by what went wrong on
// the way ([problemFromError]).
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/account.dart';
import '../../auth/data/serverpod_ratings_about_me.dart';
import 'admin_api.dart';
import 'admin_models.dart';
import 'meal_menu_port.dart';
import 'admin_words.dart';

/// The marker the server puts in an outcome's `field` when the action needs a fresh sign-in (admin_gate.dart on the
/// server, `freshSignInField`).
const String freshSignInField = 'sign_in';

/// The dashboard's problem for Serverpod's [answer], or null when it says success.
AdminProblem? problemFromOutcome(api.Outcome answer) {
  final String said = (answer.reason ?? '').trim();
  return switch (outcomeFrom(answer)) {
    Succeeded() => null,
    Invalid(:final Map<String, String> problems) => AdminProblem(
      AdminProblemKind.invalid,
      problems.values.first,
      field: answer.field,
    ),
    NotAllowed(:final String reason) => AdminProblem(
      answer.field == freshSignInField ? AdminProblemKind.signInAgain : AdminProblemKind.notAllowed,
      reason,
    ),
    // The server's own words when it gave any ("AWS did not answer in time."); they say more than "try again".
    final Failed failed => AdminProblem(AdminProblemKind.failed, said.isEmpty ? sentenceForFailure(failed) : said),
  };
}

/// The dashboard's problem for a request that threw instead of answering.
AdminProblem problemFromError(Object error) =>
    AdminProblem(AdminProblemKind.failed, sentenceForFailure(failureFromError(error)));

/// What the app says when the server answered "success" with nothing in it: an answer the page cannot use.
const AdminProblem emptyAnswer = AdminProblem(AdminProblemKind.failed, 'LCM answered with nothing. Try again.');

/// What the app says for an id that is not one of Serverpod's numbers. It cannot be a real record.
const AdminProblem noSuchRecord = AdminProblem(AdminProblemKind.notAllowed, 'That record no longer exists.');

// ─── Shapes ───────────────────────────────────────────────────────────────────────────────────────────────────────

AccountRole roleFromApi(api.StudentRole role) => switch (role) {
  api.StudentRole.student => AccountRole.student,
  api.StudentRole.college_staff => AccountRole.collegeStaff,
  api.StudentRole.developer => AccountRole.developer,
};

api.StudentRole roleToApi(AccountRole role) => switch (role) {
  AccountRole.student => api.StudentRole.student,
  AccountRole.collegeStaff => api.StudentRole.college_staff,
  AccountRole.developer => api.StudentRole.developer,
};

AdminAccess accessFromApi(api.AdminAccess a) => AdminAccess(
  role: roleFromApi(a.role),
  tokenHasDeveloperRole: a.tokenHasDeveloperRole,
  developer: a.developer,
  staff: a.staff,
  collegeId: '${a.collegeId}',
  collegeName: a.collegeName,
  viewingCollegeId: a.viewingCollegeId?.toString(),
  viewingCollegeName: a.viewingCollegeName,
);

CloudOverview overviewFromApi(api.CloudOverview o) => CloudOverview(
  configured: o.configured,
  stopAllowed: o.stopAllowed,
  fetchedAt: o.fetchedAt.toLocal(),
  region: o.region,
  database: o.database == null ? null : databaseFromApi(o.database!),
  databaseError: o.databaseError,
  email: o.email == null ? null : emailFromApi(o.email!),
  emailError: o.emailError,
  machine: o.machine == null
      ? null
      : MachineHealth(
          instanceId: o.machine!.instanceId,
          statusCheckFailed: o.machine!.statusCheckFailed,
          cpuCreditBalance: o.machine!.cpuCreditBalance,
          cpuPercent: o.machine!.cpuPercent,
        ),
  machineError: o.machineError,
  alarms: o.alarms == null
      ? null
      : <CloudAlarm>[
          for (final api.CloudAlarm a in o.alarms!) CloudAlarm(name: a.name, state: a.state, reason: a.reason),
        ],
  alarmsError: o.alarmsError,
  storage: o.storage == null
      ? null
      : PhotoStorage(
          bucket: o.storage!.bucket,
          objects: o.storage!.objects,
          bytes: o.storage!.bytes,
          truncated: o.storage!.truncated,
        ),
  storageError: o.storageError,
  queues: <QueueFigures>[for (final api.QueueFigures q in o.queues) queueFromApi(q)],
);

QueueFigures queueFromApi(api.QueueFigures q) => QueueFigures(
  key: q.key,
  configured: q.configured,
  waiting: q.waiting,
  inFlight: q.inFlight,
  delayed: q.delayed,
  oldestAgeSeconds: q.oldestAgeSeconds,
  deadLetterConfigured: q.deadLetterConfigured,
  deadLetterWaiting: q.deadLetterWaiting,
  problem: q.problem,
);

DatabasePower databaseFromApi(api.DatabasePower d) => DatabasePower(
  instanceId: d.instanceId,
  status: d.status,
  engineVersion: d.engineVersion,
  instanceClass: d.instanceClass,
  allocatedGb: d.allocatedGb,
  freeStorageBytes: d.freeStorageBytes,
  connections: d.connections,
  latestRestorableTime: d.latestRestorableTime?.toLocal(),
  backupRetentionDays: d.backupRetentionDays,
  deletionProtection: d.deletionProtection,
);

EmailStatus emailFromApi(api.EmailServiceStatus e) => EmailStatus(
  productionAccess: e.productionAccess,
  sendingEnabled: e.sendingEnabled,
  max24HourSend: e.max24HourSend,
  sentLast24Hours: e.sentLast24Hours,
  maxSendRate: e.maxSendRate,
  bounceRate: e.bounceRate,
  complaintRate: e.complaintRate,
  identities: <EmailIdentity>[
    for (final api.EmailIdentityRow i in e.identities)
      EmailIdentity(name: i.name, isDomain: i.kind == 'domain', verified: i.verified),
  ],
);

SystemHealth healthFromApi(api.SystemHealth h) => SystemHealth(
  serverStartedAt: h.serverStartedAt.toLocal(),
  deployedCommit: h.deployedCommit,
  latestCommit: h.latestCommit,
  databaseOk: h.databaseOk,
  databaseMs: h.databaseMs,
  databaseVersion: h.databaseVersion,
  databaseSizeBytes: h.databaseSizeBytes,
  migrationVersion: h.migrationVersion,
  keycloakOk: h.keycloakOk,
  keycloakMs: h.keycloakMs,
  certificateExpiresAt: h.certificateExpiresAt?.toLocal(),
);

MatchingKind matchingKindFromApi(api.EmbeddingKind kind) => switch (kind) {
  api.EmbeddingKind.listing => MatchingKind.listings,
  api.EmbeddingKind.service => MatchingKind.services,
  api.EmbeddingKind.looking_for => MatchingKind.requests,
};

MatchingStatus matchingStatusFromApi(api.MatchingStatus m) => MatchingStatus(
  configured: m.configured,
  answering: m.answering,
  model: m.model,
  kinds: <MatchingCount>[
    for (final api.MatchingKindCount k in m.kinds)
      MatchingCount(
        kind: matchingKindFromApi(k.kind),
        current: k.current,
        outOfDate: k.outOfDate,
        missing: k.missing,
      ),
  ],
);

MatchingFill matchingFillFromApi(api.MatchingFillReport r) => MatchingFill(
  ran: r.ran,
  milliseconds: r.milliseconds,
  kinds: <MatchingFillLine>[
    for (final api.MatchingKindFill k in r.kinds)
      MatchingFillLine(
        kind: matchingKindFromApi(k.kind),
        checked: k.checked,
        embedded: k.embedded,
        failed: k.failed,
      ),
  ],
);

CollegeRow collegeFromApi(api.AdminCollegeRow c) => CollegeRow(
  id: '${c.id}',
  name: c.name,
  shortName: c.shortName,
  emailDomains: List<String>.unmodifiable(c.emailDomains),
  isDemo: c.isDemo,
  students: c.students,
  listings: c.listings,
  createdAt: c.createdAt.toLocal(),
);

CollegeSummary summaryFromApi(api.CollegeSummary s) => CollegeSummary(
  collegeId: '${s.collegeId}',
  collegeName: s.collegeName,
  students: s.students,
  onboarded: s.onboarded,
  closedAccounts: s.closedAccounts,
  listingsAvailable: s.listingsAvailable,
  listingsUnlisted: s.listingsUnlisted,
  auctionsOpen: s.auctionsOpen,
  conversations: s.conversations,
  messages: s.messages,
  servicesPending: s.servicesPending,
  servicesAvailable: s.servicesAvailable,
  requestsOpen: s.requestsOpen,
  daily: <DailyCount>[for (final api.DailyCount d in s.daily) dailyFromApi(d)],
);

StudentRow studentFromApi(api.AdminStudentRow s) => StudentRow(
  id: '${s.id}',
  username: s.username,
  email: s.email,
  collegeId: '${s.collegeId}',
  collegeName: s.collegeName,
  role: roleFromApi(s.role),
  onboarded: s.onboarded,
  closed: s.closed,
  seed: s.seed,
  listings: s.listings,
  createdAt: s.createdAt.toLocal(),
);

ListingRow listingFromApi(api.AdminListingRow l) => ListingRow(
  id: '${l.id}',
  title: l.title,
  collegeId: '${l.collegeId}',
  collegeName: l.collegeName,
  sellerId: '${l.sellerId}',
  sellerUsername: l.sellerUsername,
  listed: l.status == api.ListingStatus.available,
  sale: switch (l.saleFormat) {
    api.SaleFormat.fixed => AdminSaleKind.priced,
    api.SaleFormat.free => AdminSaleKind.free,
    api.SaleFormat.auction => AdminSaleKind.auction,
  },
  priceCents: l.priceCents,
  conversations: l.conversations,
  unlistedAt: l.unlistedAt?.toLocal(),
  createdAt: l.createdAt.toLocal(),
  auctionOpen: l.auctionStatus == api.AuctionStatus.open,
  bidCount: l.bidCount,
);

ReviewService reviewFromApi(api.ReviewServiceRow r) => ReviewService(
  id: '${r.id}',
  name: r.name,
  description: r.description,
  ownerUsername: r.ownerUsername,
  collegeId: '${r.collegeId}',
  collegeName: r.collegeName,
  categoryName: r.categoryName,
  createdAt: r.createdAt.toLocal(),
  priceNote: r.priceNote,
  hours: r.hours,
  area: r.area,
  contactNote: r.contactNote,
);

RatingRow ratingFromApi(api.AdminRatingRow r) => RatingRow(
  id: '${r.id}',
  collegeId: '${r.collegeId}',
  collegeName: r.collegeName,
  stars: r.stars,
  createdAt: r.createdAt.toLocal(),
  updatedAt: r.updatedAt.toLocal(),
  raterUsername: r.raterUsername,
  // A row names a service or a student. One whose service or student is gone still says which kind it was about.
  serviceName: r.serviceId == null ? null : (r.serviceName ?? 'a service that is gone'),
  ratedUsername: r.ratedStudentId == null ? null : (r.ratedUsername ?? 'a student who is gone'),
  body: r.body,
  reportedAt: r.reportedAt?.toLocal(),
  reportedByUsername: r.reportedByUsername,
  removedAt: r.removedAt?.toLocal(),
  removedByUsername: r.removedByUsername,
  removedReason: r.removedReason,
  basedOnTitle: r.basedOnTitle,
  basis: basisFromApi(r.basedOnKind),
);

api.RatingFilter ratingFilterToApi(RatingFilter filter) => switch (filter) {
  RatingFilter.all => api.RatingFilter.all,
  RatingFilter.reported => api.RatingFilter.reported,
  RatingFilter.removed => api.RatingFilter.removed,
};

ServiceState serviceStateFromApi(api.ServiceStatus status) => switch (status) {
  api.ServiceStatus.pending_review => ServiceState.pendingReview,
  api.ServiceStatus.available => ServiceState.available,
  api.ServiceStatus.rejected => ServiceState.rejected,
  api.ServiceStatus.unlisted => ServiceState.unlisted,
};

api.ServiceStatus serviceStateToApi(ServiceState state) => switch (state) {
  ServiceState.pendingReview => api.ServiceStatus.pending_review,
  ServiceState.available => api.ServiceStatus.available,
  ServiceState.rejected => api.ServiceStatus.rejected,
  ServiceState.unlisted => api.ServiceStatus.unlisted,
};

ServiceRow serviceFromApi(api.AdminServiceRow s) => ServiceRow(
  id: '${s.id}',
  name: s.name,
  collegeId: '${s.collegeId}',
  collegeName: s.collegeName,
  ownerId: '${s.ownerId}',
  ownerUsername: s.ownerUsername,
  categoryName: s.categoryName,
  state: serviceStateFromApi(s.status),
  conversations: s.conversations,
  reviewNote: s.reviewNote,
  unlistedAt: s.unlistedAt?.toLocal(),
  createdAt: s.createdAt.toLocal(),
);

RequestState requestStateFromApi(api.LookingForStatus status) => switch (status) {
  api.LookingForStatus.open => RequestState.open,
  api.LookingForStatus.settled => RequestState.settled,
  api.LookingForStatus.expired => RequestState.expired,
};

api.LookingForStatus requestStateToApi(RequestState state) => switch (state) {
  RequestState.open => api.LookingForStatus.open,
  RequestState.settled => api.LookingForStatus.settled,
  RequestState.expired => api.LookingForStatus.expired,
};

RequestRow requestFromApi(api.AdminRequestRow r) => RequestRow(
  id: '${r.id}',
  title: r.title,
  collegeId: '${r.collegeId}',
  collegeName: r.collegeName,
  requesterId: '${r.requesterId}',
  requesterUsername: r.requesterUsername,
  categoryName: r.categoryName,
  state: requestStateFromApi(r.status),
  budgetCents: r.budgetCents,
  claims: r.claims,
  conversations: r.conversations,
  expiresAt: r.expiresAt.toLocal(),
  createdAt: r.createdAt.toLocal(),
);

CategoryBoardKind boardFromApi(api.CategoryKind kind) => switch (kind) {
  api.CategoryKind.item => CategoryBoardKind.item,
  api.CategoryKind.service => CategoryBoardKind.service,
  api.CategoryKind.request => CategoryBoardKind.request,
};

api.CategoryKind boardToApi(CategoryBoardKind board) => switch (board) {
  CategoryBoardKind.item => api.CategoryKind.item,
  CategoryBoardKind.service => api.CategoryKind.service,
  CategoryBoardKind.request => api.CategoryKind.request,
};

CategoryRow categoryFromApi(api.AdminCategoryRow c) => CategoryRow(
  id: '${c.id}',
  parentId: c.parentId?.toString(),
  board: boardFromApi(c.kind),
  slug: c.slug,
  name: c.name,
  sortOrder: c.sortOrder,
  freeOnly: c.freeOnly,
  retired: c.retired,
  retiredAt: c.retiredAt?.toLocal(),
  uses: c.uses,
  protected: c.protected,
);

RuleRow ruleFromApi(api.SettingRow r) => RuleRow(
  key: r.key,
  group: r.group,
  label: r.label,
  help: r.help,
  kind: switch (r.kind) {
    api.SettingKind.whole_number => RuleKind.wholeNumber,
    api.SettingKind.decimal => RuleKind.decimal,
    api.SettingKind.days => RuleKind.days,
  },
  unit: r.unit,
  value: r.value,
  defaultValue: r.defaultValue,
  min: r.min,
  max: r.max,
  changed: r.changed,
  updatedByUsername: r.updatedByUsername,
  updatedAt: r.updatedAt?.toLocal(),
);

/// The server counts whole days in UTC (the world's reference time zone); the day is kept as that date, not shifted
/// into the device's zone, where it could show as the evening before.
DailyCount dailyFromApi(api.DailyCount d) => DailyCount(
  day: DateTime(d.day.toUtc().year, d.day.toUtc().month, d.day.toUtc().day),
  signUps: d.signUps,
  listings: d.listings,
  messages: d.messages,
);

LifetimeActivity lifetimeFromApi(api.LifetimeActivity a) {
  final DateTime? since = a.countingSince?.toUtc();
  return LifetimeActivity(
    collegeId: a.collegeId?.toString(),
    collegeName: a.collegeName,
    // The first day counted, as the same UTC date the days below carry.
    countingSince: since == null ? null : DateTime(since.year, since.month, since.day),
    days: <DailyCount>[for (final api.DailyCount d in a.days) dailyFromApi(d)],
    signUps: a.signUps,
    listings: a.listings,
    messages: a.messages,
  );
}

LoginRow loginFromApi(api.LoginRow l) => LoginRow(
  id: l.keycloakUserId,
  username: l.username,
  email: l.email,
  emailVerified: l.emailVerified,
  createdAt: l.createdAt?.toLocal(),
  hasProfile: l.hasProfile,
);

StaffInviteState inviteStateFromApi(api.StaffInviteStatus status) => switch (status) {
  api.StaffInviteStatus.waiting => StaffInviteState.waiting,
  api.StaffInviteStatus.accepted => StaffInviteState.accepted,
  api.StaffInviteStatus.expired => StaffInviteState.expired,
  api.StaffInviteStatus.withdrawn => StaffInviteState.withdrawn,
};

StaffInviteRow inviteFromApi(api.StaffInviteRow r) => StaffInviteRow(
  id: '${r.id}',
  collegeId: '${r.collegeId}',
  collegeName: r.collegeName,
  name: r.name,
  email: r.email,
  state: inviteStateFromApi(r.status),
  invitedByName: r.invitedByName,
  createdAt: r.createdAt.toLocal(),
  expiresAt: r.expiresAt.toLocal(),
  lastSentAt: r.lastSentAt?.toLocal(),
  sendCount: r.sendCount,
  acceptedAt: r.acceptedAt?.toLocal(),
  withdrawnAt: r.revokedAt?.toLocal(),
);

PurgeReport purgeFromApi(api.PurgeReport r) => PurgeReport(
  counts: <PurgeCount>[for (final api.PurgeCount c in r.counts) PurgeCount(c.what, c.rows)],
  preview: r.preview,
  loginRemoved: r.loginRemoved,
  note: r.note,
);

DemoCollegeStatus demoFromApi(api.DemoStatus s) => DemoCollegeStatus(
  collegeId: s.collegeId?.toString(),
  collegeName: s.collegeName,
  sellers: s.sellers,
  listings: s.listings,
  seedListings: s.seedListings,
  seedVersion: s.seedVersion,
  viewing: s.viewing,
);

AuditEntry auditFromApi(api.AuditEntry e) => AuditEntry(
  id: '${e.id}',
  at: e.at.toLocal(),
  actorName: e.actorName,
  action: e.action,
  targetKind: e.targetKind,
  targetId: e.targetId?.toString(),
  collegeName: e.collegeName,
  detail: e.detail,
);

// ─── The calls ────────────────────────────────────────────────────────────────────────────────────────────────────

class ServerpodAdminApi implements AdminApi {
  const ServerpodAdminApi(this._client);

  final api.Client _client;

  /// Runs one call that fetches something. [outcome] and [value] pick the two halves out of Serverpod's result
  /// class (each endpoint has its own, and they share no parent the app could read them through).
  static Future<AdminAnswer<T>> _fetch<R, T extends Object>(
    Future<R> Function() call, {
    required api.Outcome Function(R result) outcome,
    required T? Function(R result) value,
  }) async {
    final R result;
    try {
      result = await call();
    } on Object catch (error) {
      return AdminRefused<T>(problemFromError(error));
    }
    final AdminProblem? problem = problemFromOutcome(outcome(result));
    if (problem != null) return AdminRefused<T>(problem);
    final T? got = value(result);
    return got == null ? AdminRefused<T>(emptyAnswer) : AdminGot<T>(got);
  }

  /// Runs one call that only changes something.
  static Future<AdminProblem?> _change(Future<api.ActionResult> Function() call) async {
    try {
      return problemFromOutcome((await call()).outcome);
    } on Object catch (error) {
      return problemFromError(error);
    }
  }

  static Future<AdminAnswer<String>> _databaseAction(Future<api.DatabaseActionResult> Function() call) =>
      _fetch<api.DatabaseActionResult, String>(
        call,
        outcome: (api.DatabaseActionResult r) => r.outcome,
        // AWS always names a status; "unknown" only stands in if a reply ever came without one.
        value: (api.DatabaseActionResult r) => r.status ?? 'unknown',
      );

  static Future<AdminAnswer<PurgeReport>> _purge(Future<api.PurgeReport> Function() call) =>
      _fetch<api.PurgeReport, PurgeReport>(call, outcome: (api.PurgeReport r) => r.outcome, value: purgeFromApi);

  static Future<AdminAnswer<DemoCollegeStatus>> _demo(Future<api.DemoStatusResult> Function() call) =>
      _fetch<api.DemoStatusResult, DemoCollegeStatus>(
        call,
        outcome: (api.DemoStatusResult r) => r.outcome,
        value: (api.DemoStatusResult r) => r.status == null ? null : demoFromApi(r.status!),
      );

  static Future<AdminAnswer<List<CollegeRow>>> _colleges(Future<api.AdminCollegesResult> Function() call) =>
      _fetch<api.AdminCollegesResult, List<CollegeRow>>(
        call,
        outcome: (api.AdminCollegesResult r) => r.outcome,
        value: (api.AdminCollegesResult r) => <CollegeRow>[
          for (final api.AdminCollegeRow c in r.colleges) collegeFromApi(c),
        ],
      );

  static Future<AdminAnswer<List<CategoryRow>>> _categories(Future<api.AdminCategoriesResult> Function() call) =>
      _fetch<api.AdminCategoriesResult, List<CategoryRow>>(
        call,
        outcome: (api.AdminCategoriesResult r) => r.outcome,
        value: (api.AdminCategoriesResult r) => <CategoryRow>[
          for (final api.AdminCategoryRow c in r.categories) categoryFromApi(c),
        ],
      );

  static Future<AdminAnswer<List<MajorRow>>> _majors(Future<api.AdminMajorsResult> Function() call) =>
      _fetch<api.AdminMajorsResult, List<MajorRow>>(
        call,
        outcome: (api.AdminMajorsResult r) => r.outcome,
        value: (api.AdminMajorsResult r) => <MajorRow>[
          for (final api.AdminMajorRow m in r.majors)
            MajorRow(id: '${m.id}', name: m.name, retired: m.retired, students: m.students, listings: m.listings),
        ],
      );

  static Future<AdminAnswer<List<RuleRow>>> _rules(Future<api.SettingsResult> Function() call) =>
      _fetch<api.SettingsResult, List<RuleRow>>(
        call,
        outcome: (api.SettingsResult r) => r.outcome,
        value: (api.SettingsResult r) => <RuleRow>[for (final api.SettingRow row in r.settings) ruleFromApi(row)],
      );

  static const AdminRefused<List<CategoryRow>> _noSuchCategory = AdminRefused<List<CategoryRow>>(noSuchRecord);
  static const AdminRefused<List<MajorRow>> _noSuchMajor = AdminRefused<List<MajorRow>>(noSuchRecord);

  /// Serverpod's number for the app's text id, or null when the text is not a number.
  static int? _number(String? id) => id == null ? null : int.tryParse(id);

  @override
  Future<AdminAnswer<AdminAccess>> access() => _fetch<api.AdminAccessResult, AdminAccess>(
    _client.admin.getAccess,
    outcome: (api.AdminAccessResult r) => r.outcome,
    value: (api.AdminAccessResult r) => r.access == null ? null : accessFromApi(r.access!),
  );

  @override
  Future<AdminAnswer<CloudOverview>> cloudOverview({bool refresh = false}) =>
      _fetch<api.CloudOverviewResult, CloudOverview>(
        () => _client.admin.getCloudOverview(refresh: refresh),
        outcome: (api.CloudOverviewResult r) => r.outcome,
        value: (api.CloudOverviewResult r) => r.overview == null ? null : overviewFromApi(r.overview!),
      );

  @override
  Future<AdminAnswer<String>> stopDatabase(String confirm) =>
      _databaseAction(() => _client.admin.stopDatabase(confirm));

  @override
  Future<AdminAnswer<String>> snapshotDatabase() => _databaseAction(_client.admin.snapshotDatabase);

  @override
  Future<AdminProblem?> addTesterEmail(String address) => _change(() => _client.admin.addTesterEmail(address));

  @override
  Future<AdminAnswer<MonthCost>> monthCost({required bool refresh}) => _fetch<api.CostResult, MonthCost>(
    () => _client.admin.getMonthCost(refresh: refresh),
    outcome: (api.CostResult r) => r.outcome,
    value: (api.CostResult r) => r.monthToDateUsd == null || r.readAt == null
        ? null
        : MonthCost(amountUsd: r.monthToDateUsd!, readAt: r.readAt!.toLocal()),
  );

  @override
  Future<AdminAnswer<SystemHealth>> health() => _fetch<api.SystemHealthResult, SystemHealth>(
    _client.admin.getHealth,
    outcome: (api.SystemHealthResult r) => r.outcome,
    value: (api.SystemHealthResult r) => r.health == null ? null : healthFromApi(r.health!),
  );

  @override
  Future<AdminAnswer<MatchingStatus>> matchingStatus() => _fetch<api.MatchingStatusResult, MatchingStatus>(
    _client.admin.getMatchingStatus,
    outcome: (api.MatchingStatusResult r) => r.outcome,
    value: (api.MatchingStatusResult r) => r.status == null ? null : matchingStatusFromApi(r.status!),
  );

  @override
  Future<AdminAnswer<MatchingFill>> runMatchingFill() => _fetch<api.MatchingFillResult, MatchingFill>(
    _client.admin.runMatchingFill,
    outcome: (api.MatchingFillResult r) => r.outcome,
    value: (api.MatchingFillResult r) => r.report == null ? null : matchingFillFromApi(r.report!),
  );

  @override
  Future<AdminAnswer<List<CollegeRow>>> colleges() => _colleges(_client.admin.listColleges);

  @override
  Future<AdminAnswer<List<CollegeRow>>> addCollege({
    required String name,
    required String shortName,
    required List<String> emailDomains,
  }) => _colleges(() => _client.admin.addCollege(name, shortName, emailDomains));

  @override
  Future<AdminAnswer<CollegeSummary>> collegeSummary({String? collegeId}) =>
      _fetch<api.CollegeSummaryResult, CollegeSummary>(
        () => _client.admin.getCollegeSummary(collegeId: _number(collegeId)),
        outcome: (api.CollegeSummaryResult r) => r.outcome,
        value: (api.CollegeSummaryResult r) => r.summary == null ? null : summaryFromApi(r.summary!),
      );

  @override
  Future<AdminAnswer<LifetimeActivity>> lifetimeActivity({String? collegeId}) =>
      _fetch<api.LifetimeActivityResult, LifetimeActivity>(
        () => _client.admin.getLifetimeActivity(collegeId: _number(collegeId)),
        outcome: (api.LifetimeActivityResult r) => r.outcome,
        value: (api.LifetimeActivityResult r) => r.activity == null ? null : lifetimeFromApi(r.activity!),
      );

  @override
  Future<AdminProblem?> resetLifetimeActivity(String confirm) =>
      _change(() => _client.admin.resetLifetimeActivity(confirm));

  @override
  Future<AdminAnswer<AdminList<StudentRow>>> findStudents({String? query, String? collegeId}) =>
      _fetch<api.AdminStudentsResult, AdminList<StudentRow>>(
        () => _client.admin.findStudents(query: query, collegeId: _number(collegeId)),
        outcome: (api.AdminStudentsResult r) => r.outcome,
        value: (api.AdminStudentsResult r) => AdminList<StudentRow>(<StudentRow>[
          for (final api.AdminStudentRow s in r.students) studentFromApi(s),
        ], matching: r.total),
      );

  @override
  Future<AdminProblem?> setStudentRole(String studentId, AccountRole role) async {
    final int? id = _number(studentId);
    if (id == null) return noSuchRecord;
    return _change(() => _client.admin.setStudentRole(id, roleToApi(role)));
  }

  @override
  Future<AdminProblem?> setStudentClosed(String studentId, {required bool closed}) async {
    final int? id = _number(studentId);
    if (id == null) return noSuchRecord;
    return _change(() => _client.admin.setStudentClosed(id, closed));
  }

  @override
  Future<AdminAnswer<PurgeReport>> previewDeleteStudent(String studentId) async {
    final int? id = _number(studentId);
    if (id == null) return const AdminRefused<PurgeReport>(noSuchRecord);
    return _purge(() => _client.admin.previewDeleteStudent(id));
  }

  @override
  Future<AdminAnswer<PurgeReport>> deleteStudent(String studentId, String confirm) async {
    final int? id = _number(studentId);
    if (id == null) return const AdminRefused<PurgeReport>(noSuchRecord);
    return _purge(() => _client.admin.deleteStudent(id, confirm));
  }

  @override
  Future<AdminAnswer<AdminList<ListingRow>>> findListings({String? query, String? collegeId, bool? listed}) =>
      _fetch<api.AdminListingsResult, AdminList<ListingRow>>(
        () => _client.admin.findListings(
          query: query,
          collegeId: _number(collegeId),
          status: listed == null ? null : (listed ? api.ListingStatus.available : api.ListingStatus.unbrowsable),
        ),
        outcome: (api.AdminListingsResult r) => r.outcome,
        value: (api.AdminListingsResult r) => AdminList<ListingRow>(<ListingRow>[
          for (final api.AdminListingRow l in r.listings) listingFromApi(l),
        ], matching: r.total),
      );

  @override
  Future<AdminProblem?> setListingListed(String listingId, {required bool listed, String? reason}) async {
    final int? id = _number(listingId);
    if (id == null) return noSuchRecord;
    return _change(() => _client.admin.setListingListed(id, listed, reason: reason));
  }

  @override
  Future<AdminProblem?> cancelAuction(String listingId, String reason, {required bool sellerReadsReason}) async {
    final int? id = _number(listingId);
    if (id == null) return noSuchRecord;
    return _change(() => _client.admin.cancelAuction(id, reason, sellerReadsReason: sellerReadsReason));
  }

  @override
  Future<AdminAnswer<PurgeReport>> previewDeleteListing(String listingId) async {
    final int? id = _number(listingId);
    if (id == null) return const AdminRefused<PurgeReport>(noSuchRecord);
    return _purge(() => _client.admin.previewDeleteListing(id));
  }

  @override
  Future<AdminAnswer<PurgeReport>> deleteListing(String listingId, String confirm, {String? reason}) async {
    final int? id = _number(listingId);
    if (id == null) return const AdminRefused<PurgeReport>(noSuchRecord);
    return _purge(() => _client.admin.deleteListing(id, confirm, reason: reason));
  }

  @override
  Future<AdminAnswer<AdminList<ServiceRow>>> findServices({String? query, String? collegeId, ServiceState? state}) =>
      _fetch<api.AdminServicesResult, AdminList<ServiceRow>>(
        () => _client.admin.findServices(
          query: query,
          collegeId: _number(collegeId),
          status: state == null ? null : serviceStateToApi(state),
        ),
        outcome: (api.AdminServicesResult r) => r.outcome,
        value: (api.AdminServicesResult r) => AdminList<ServiceRow>(<ServiceRow>[
          for (final api.AdminServiceRow s in r.services) serviceFromApi(s),
        ], matching: r.total),
      );

  @override
  Future<AdminProblem?> setServiceListed(String serviceId, {required bool listed, String? reason}) async {
    final int? id = _number(serviceId);
    if (id == null) return noSuchRecord;
    return _change(() => _client.admin.setServiceListed(id, listed, reason: reason));
  }

  @override
  Future<AdminAnswer<PurgeReport>> previewDeleteService(String serviceId) async {
    final int? id = _number(serviceId);
    if (id == null) return const AdminRefused<PurgeReport>(noSuchRecord);
    return _purge(() => _client.admin.previewDeleteService(id));
  }

  @override
  Future<AdminAnswer<PurgeReport>> deleteService(String serviceId, String confirm, {String? reason}) async {
    final int? id = _number(serviceId);
    if (id == null) return const AdminRefused<PurgeReport>(noSuchRecord);
    return _purge(() => _client.admin.deleteService(id, confirm, reason: reason));
  }

  @override
  Future<AdminAnswer<AdminList<RequestRow>>> findRequests({String? query, String? collegeId, RequestState? state}) =>
      _fetch<api.AdminRequestsResult, AdminList<RequestRow>>(
        () => _client.admin.findRequests(
          query: query,
          collegeId: _number(collegeId),
          status: state == null ? null : requestStateToApi(state),
        ),
        outcome: (api.AdminRequestsResult r) => r.outcome,
        value: (api.AdminRequestsResult r) => AdminList<RequestRow>(<RequestRow>[
          for (final api.AdminRequestRow p in r.requests) requestFromApi(p),
        ], matching: r.total),
      );

  @override
  Future<AdminProblem?> closeRequest(String requestId, {String? reason}) async {
    final int? id = _number(requestId);
    if (id == null) return noSuchRecord;
    return _change(() => _client.admin.closeRequest(id, reason: reason));
  }

  @override
  Future<AdminAnswer<PurgeReport>> previewDeleteRequest(String requestId) async {
    final int? id = _number(requestId);
    if (id == null) return const AdminRefused<PurgeReport>(noSuchRecord);
    return _purge(() => _client.admin.previewDeleteRequest(id));
  }

  @override
  Future<AdminAnswer<PurgeReport>> deleteRequest(String requestId, String confirm, {String? reason}) async {
    final int? id = _number(requestId);
    if (id == null) return const AdminRefused<PurgeReport>(noSuchRecord);
    return _purge(() => _client.admin.deleteRequest(id, confirm, reason: reason));
  }

  @override
  Future<AdminAnswer<AdminList<ReviewService>>> reviewQueue({String? collegeId}) =>
      _fetch<api.ReviewQueueResult, AdminList<ReviewService>>(
        () => _client.admin.listReviewQueue(collegeId: _number(collegeId)),
        outcome: (api.ReviewQueueResult r) => r.outcome,
        value: (api.ReviewQueueResult r) => AdminList<ReviewService>(<ReviewService>[
          for (final api.ReviewServiceRow s in r.services) reviewFromApi(s),
        ], matching: r.total),
      );

  @override
  Future<AdminProblem?> decideService(String serviceId, {required bool approve, String? reason}) async {
    final int? id = _number(serviceId);
    if (id == null) return noSuchRecord;
    return _change(() => _client.admin.decideService(id, approve, reason: reason));
  }

  @override
  Future<AdminAnswer<AdminList<RatingRow>>> findRatings({
    String? collegeId,
    RatingFilter filter = RatingFilter.all,
    int offset = 0,
  }) =>
      _fetch<api.AdminRatingsResult, AdminList<RatingRow>>(
        () => _client.admin.findRatings(
          collegeId: _number(collegeId),
          filter: ratingFilterToApi(filter),
          offset: offset == 0 ? null : offset,
        ),
        outcome: (api.AdminRatingsResult r) => r.outcome,
        value: (api.AdminRatingsResult r) => AdminList<RatingRow>(<RatingRow>[
          for (final api.AdminRatingRow row in r.ratings) ratingFromApi(row),
        ], matching: r.total),
      );

  @override
  Future<AdminProblem?> removeRating(String ratingId, String reason) async {
    final int? id = _number(ratingId);
    if (id == null) return noSuchRecord;
    return _change(() => _client.admin.removeRating(id, reason));
  }

  @override
  Future<AdminProblem?> restoreRating(String ratingId) async {
    final int? id = _number(ratingId);
    if (id == null) return noSuchRecord;
    return _change(() => _client.admin.restoreRating(id));
  }

  @override
  Future<AdminProblem?> keepRating(String ratingId) async {
    final int? id = _number(ratingId);
    if (id == null) return noSuchRecord;
    return _change(() => _client.admin.keepRating(id));
  }

  @override
  Future<AdminAnswer<LoginsList>> logins({String? query}) => _fetch<api.LoginsResult, LoginsList>(
    () => _client.admin.listLogins(query: query),
    outcome: (api.LoginsResult r) => r.outcome,
    value: (api.LoginsResult r) => LoginsList(
      configured: r.configured,
      logins: <LoginRow>[for (final api.LoginRow l in r.logins) loginFromApi(l)],
      total: r.total,
    ),
  );

  @override
  Future<AdminProblem?> deleteLogin(String loginId) => _change(() => _client.admin.deleteLogin(loginId));

  @override
  Future<AdminProblem?> resendVerification(String loginId) => _change(() => _client.admin.resendVerification(loginId));

  static Future<AdminAnswer<StaffInviteDone>> _invite(Future<api.StaffInviteResult> Function() call) =>
      _fetch<api.StaffInviteResult, StaffInviteDone>(
        call,
        outcome: (api.StaffInviteResult r) => r.outcome,
        value: (api.StaffInviteResult r) =>
            r.invite == null ? null : StaffInviteDone(inviteFromApi(r.invite!), note: r.note),
      );

  static const AdminRefused<StaffInviteDone> _noSuchInvite = AdminRefused<StaffInviteDone>(noSuchRecord);

  @override
  Future<AdminAnswer<List<StaffInviteRow>>> staffInvites({String? collegeId}) async {
    final int? college = _number(collegeId);
    if (collegeId != null && college == null) return const AdminRefused<List<StaffInviteRow>>(noSuchRecord);
    return _fetch<api.StaffInvitesResult, List<StaffInviteRow>>(
      () => _client.admin.listStaffInvites(collegeId: college),
      outcome: (api.StaffInvitesResult r) => r.outcome,
      value: (api.StaffInvitesResult r) => <StaffInviteRow>[
        for (final api.StaffInviteRow i in r.invites) inviteFromApi(i),
      ],
    );
  }

  @override
  Future<AdminAnswer<StaffInviteDone>> inviteStaff({
    required String collegeId,
    required String name,
    required String email,
  }) async {
    final int? college = _number(collegeId);
    if (college == null) {
      return const AdminRefused<StaffInviteDone>(
        AdminProblem(AdminProblemKind.invalid, 'No such college.', field: 'collegeId'),
      );
    }
    return _invite(() => _client.admin.inviteStaff(college, name, email));
  }

  @override
  Future<AdminAnswer<StaffInviteDone>> resendStaffInvite(String inviteId) async {
    final int? id = _number(inviteId);
    if (id == null) return _noSuchInvite;
    return _invite(() => _client.admin.resendStaffInvite(id));
  }

  @override
  Future<AdminAnswer<StaffInviteDone>> withdrawStaffInvite(String inviteId) async {
    final int? id = _number(inviteId);
    if (id == null) return _noSuchInvite;
    return _invite(() => _client.admin.withdrawStaffInvite(id));
  }

  @override
  Future<AdminAnswer<List<CategoryRow>>> categories(CategoryBoardKind board) =>
      _categories(() => _client.admin.listCategoriesAdmin(kind: boardToApi(board)));

  @override
  Future<AdminAnswer<List<CategoryRow>>> addCategory({
    required CategoryBoardKind board,
    required String name,
    String? parentId,
    bool freeOnly = false,
  }) async {
    final int? parent = _number(parentId);
    if (parentId != null && parent == null) return _noSuchCategory;
    return _categories(() => _client.admin.addCategory(boardToApi(board), parent, name, freeOnly));
  }

  @override
  Future<AdminAnswer<List<CategoryRow>>> updateCategory(
    String id, {
    required String name,
    required bool freeOnly,
  }) async {
    final int? number = _number(id);
    if (number == null) return _noSuchCategory;
    return _categories(() => _client.admin.updateCategory(number, name, freeOnly));
  }

  @override
  Future<AdminAnswer<List<CategoryRow>>> reorderCategories({
    required CategoryBoardKind board,
    required List<String> orderedIds,
    String? parentId,
  }) async {
    final int? parent = _number(parentId);
    final List<int?> ids = <int?>[for (final String id in orderedIds) _number(id)];
    if ((parentId != null && parent == null) || ids.contains(null)) return _noSuchCategory;
    return _categories(() => _client.admin.reorderCategories(boardToApi(board), parent, ids.cast<int>()));
  }

  @override
  Future<AdminAnswer<List<CategoryRow>>> setCategoryRetired(String id, {required bool retired}) async {
    final int? number = _number(id);
    if (number == null) return _noSuchCategory;
    return _categories(() => _client.admin.setCategoryRetired(number, retired));
  }

  // ─── Majors ─────────────────────────────────────────────────────────────────────────────────────────────────────

  @override
  Future<AdminAnswer<List<MajorRow>>> majors() => _majors(() => _client.admin.listMajorsAdmin());

  @override
  Future<AdminAnswer<List<MajorRow>>> addMajor(String name) => _majors(() => _client.admin.addMajor(name));

  @override
  Future<AdminAnswer<List<MajorRow>>> updateMajor(String id, {required String name}) async {
    final int? number = _number(id);
    if (number == null) return _noSuchMajor;
    return _majors(() => _client.admin.updateMajor(number, name));
  }

  @override
  Future<AdminAnswer<List<MajorRow>>> reorderMajors(List<String> orderedIds) async {
    final List<int?> ids = <int?>[for (final String id in orderedIds) _number(id)];
    if (ids.contains(null)) return _noSuchMajor;
    return _majors(() => _client.admin.reorderMajors(ids.cast<int>()));
  }

  @override
  Future<AdminAnswer<List<MajorRow>>> setMajorRetired(String id, {required bool retired}) async {
    final int? number = _number(id);
    if (number == null) return _noSuchMajor;
    return _majors(() => _client.admin.setMajorRetired(number, retired));
  }

  @override
  Future<AdminAnswer<List<MajorRow>>> mergeMajor(String id, {required String intoId}) async {
    final int? from = _number(id);
    final int? into = _number(intoId);
    if (from == null || into == null) return _noSuchMajor;
    return _majors(() => _client.admin.mergeMajor(from, into));
  }

  // ─── Meal menu ──────────────────────────────────────────────────────────────────────────────────────────────────

  static MealDishMeal _mealFromApi(api.MealType type) => switch (type) {
        api.MealType.lunch => MealDishMeal.lunch,
        api.MealType.dinner => MealDishMeal.dinner,
      };

  static api.MealType _mealToApi(MealDishMeal meal) => switch (meal) {
        MealDishMeal.lunch => api.MealType.lunch,
        MealDishMeal.dinner => api.MealType.dinner,
      };

  /// One dish as the dashboard lists it.
  static MealDishRow mealDishFromApi(api.AdminMealDishRow row) => MealDishRow(
        id: '${row.id}',
        collegeId: '${row.collegeId}',
        meal: _mealFromApi(row.type),
        name: row.name,
        weekdays: List<int>.unmodifiable(row.weekdays),
        active: row.active,
        order: row.sortOrder,
      );

  static Future<AdminAnswer<List<MealDishRow>>> _dishes(Future<api.AdminMealDishesResult> Function() call) =>
      _fetch<api.AdminMealDishesResult, List<MealDishRow>>(
        call,
        outcome: (api.AdminMealDishesResult r) => r.outcome,
        value: (api.AdminMealDishesResult r) => <MealDishRow>[
          for (final api.AdminMealDishRow d in r.dishes) mealDishFromApi(d),
        ],
      );

  static const AdminRefused<List<MealDishRow>> _noSuchDish = AdminRefused<List<MealDishRow>>(noSuchRecord);

  @override
  Future<AdminAnswer<List<MealDishRow>>> mealDishes(String collegeId) async {
    final int? college = _number(collegeId);
    if (college == null) return _noSuchDish;
    return _dishes(() => _client.admin.listMealDishes(college));
  }

  @override
  Future<AdminAnswer<List<MealDishRow>>> addMealDish({
    required String collegeId,
    required MealDishMeal meal,
    required String name,
    required List<int> weekdays,
  }) async {
    final int? college = _number(collegeId);
    if (college == null) return _noSuchDish;
    return _dishes(() => _client.admin.addMealDish(college, _mealToApi(meal), name, weekdays));
  }

  @override
  Future<AdminAnswer<List<MealDishRow>>> updateMealDish(
    String id, {
    required String name,
    required List<int> weekdays,
  }) async {
    final int? dish = _number(id);
    if (dish == null) return _noSuchDish;
    return _dishes(() => _client.admin.updateMealDish(dish, name, weekdays));
  }

  @override
  Future<AdminAnswer<List<MealDishRow>>> setMealDishActive(String id, {required bool active}) async {
    final int? dish = _number(id);
    if (dish == null) return _noSuchDish;
    return _dishes(() => _client.admin.setMealDishActive(dish, active));
  }

  @override
  Future<AdminAnswer<List<MealDishRow>>> reorderMealDishes({
    required String collegeId,
    required MealDishMeal meal,
    required List<String> orderedIds,
  }) async {
    final int? college = _number(collegeId);
    final List<int?> ids = <int?>[for (final String id in orderedIds) _number(id)];
    if (college == null || ids.contains(null)) return _noSuchDish;
    return _dishes(() => _client.admin.reorderMealDishes(college, _mealToApi(meal), ids.cast<int>()));
  }

  @override
  Future<AdminAnswer<List<RuleRow>>> rules() => _rules(_client.admin.listSettings);

  @override
  Future<AdminAnswer<List<RuleRow>>> setRule(String key, String value) =>
      _rules(() => _client.admin.setSetting(key, value));

  @override
  Future<AdminAnswer<List<RuleRow>>> resetRule(String key) => _rules(() => _client.admin.resetSetting(key));

  @override
  Future<AdminAnswer<DemoCollegeStatus>> demoStatus() => _demo(_client.admin.getDemoStatus);

  @override
  Future<AdminAnswer<DemoCollegeStatus>> populateDemo() => _demo(_client.admin.populateDemo);

  @override
  Future<AdminAnswer<DemoCollegeStatus>> clearDemo(String confirm) => _demo(() => _client.admin.clearDemo(confirm));

  @override
  Future<AdminAnswer<DemoCollegeStatus>> setViewingCollege(String? collegeId) async {
    final int? id = _number(collegeId);
    if (collegeId != null && id == null) return const AdminRefused<DemoCollegeStatus>(noSuchRecord);
    return _demo(() => _client.admin.setViewingCollege(id));
  }

  @override
  Future<AdminAnswer<List<AuditEntry>>> auditLog({String? beforeId}) => _fetch<api.AuditLogResult, List<AuditEntry>>(
    () => _client.admin.listAuditLog(beforeId: _number(beforeId)),
    outcome: (api.AuditLogResult r) => r.outcome,
    value: (api.AuditLogResult r) => <AuditEntry>[for (final api.AuditEntry e in r.entries) auditFromApi(e)],
  );

  @override
  Future<AdminAnswer<SystemStatus>> systemStatus() async {
    // This one call has no outcome: an answer at all means the server program is up.
    try {
      final api.SystemStatus s = await _client.operations.getSystemStatus();
      return AdminGot<SystemStatus>(
        SystemStatus(apiOk: s.apiOk, databaseOk: s.databaseOk, checkedAt: s.checkedAt.toLocal()),
      );
    } on Object catch (error) {
      return AdminRefused<SystemStatus>(problemFromError(error));
    }
  }

  @override
  Future<AdminAnswer<String>> startDatabase(String passphrase) =>
      _databaseAction(() => _client.operations.startDatabase(passphrase));
}
