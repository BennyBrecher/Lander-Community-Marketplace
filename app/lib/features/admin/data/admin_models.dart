// What the staff and developer dashboards show, as the app's OWN plain values: one class per thing on the page (a
// college, a student row, the database's state, one line of the activity log) and the answer every dashboard call
// gives back.
//
// Why the app has its own classes here, when Serverpod's generator already wrote one for each of these: the other
// features do the same (listings, chat, the profile). The screens and the demo stand-in then never touch generated
// code, and one file (serverpod_admin_api.dart) is the only place that has to change when the server's shapes do.
//
// Ids are text, as everywhere in the app ("42" stands for Serverpod's 42; the demo's own ids are words). Times are
// already in the device's own time zone.
import 'package:flutter/foundation.dart';

import '../../auth/data/account.dart';
import '../../auth/data/ratings.dart';

// ─── The answer to a call ─────────────────────────────────────────────────────────────────────────────────────────

/// Why a dashboard call did not do what was asked.
enum AdminProblemKind {
  /// Something typed was not acceptable. [AdminProblem.field] names the entry at fault.
  invalid,

  /// This person may not do this (not staff, not a developer, or a rule said no). Trying again changes nothing.
  notAllowed,

  /// Allowed, but only with a password typed in the last few minutes. The page offers "Sign in again".
  signInAgain,

  /// It did not get through, or the server could not finish it. Nothing changed; trying again may work.
  failed,
}

/// One refusal or failure, with the sentence to show AS IT IS. The server writes these sentences for people (SDD
/// 6.3), so the dashboard never rewords them.
@immutable
class AdminProblem {
  const AdminProblem(this.kind, this.sentence, {this.field});

  final AdminProblemKind kind;

  /// One plain sentence saying what went wrong.
  final String sentence;

  /// For [AdminProblemKind.invalid]: the entry the sentence is about ("confirm", "shortName"), when the server
  /// named one.
  final String? field;

  /// True when pressing the same button again could work.
  bool get canRetry => kind == AdminProblemKind.failed || kind == AdminProblemKind.invalid;

  @override
  bool operator ==(Object other) =>
      other is AdminProblem && other.kind == kind && other.sentence == sentence && other.field == field;

  @override
  int get hashCode => Object.hash(kind, sentence, field);

  @override
  String toString() => 'AdminProblem(${kind.name}${field == null ? '' : ', $field'})';
}

/// The answer to a dashboard call that fetches something: the thing, or why not. A "sealed" class has all its kinds
/// listed here, so a `switch` over one cannot forget the failure case.
sealed class AdminAnswer<T> {
  const AdminAnswer();

  /// The value, or null when the call was refused.
  T? get valueOrNull => switch (this) {
    AdminGot<T>(:final T value) => value,
    AdminRefused<T>() => null,
  };

  /// The problem, or null when the call worked.
  AdminProblem? get problemOrNull => switch (this) {
    AdminGot<T>() => null,
    AdminRefused<T>(:final AdminProblem problem) => problem,
  };
}

final class AdminGot<T> extends AdminAnswer<T> {
  const AdminGot(this.value);

  final T value;
}

final class AdminRefused<T> extends AdminAnswer<T> {
  const AdminRefused(this.problem);

  final AdminProblem problem;
}

/// How many rows the server sends of a long list at most (students, listings, services, Looking For posts, the
/// review queue).
const int adminListCap = 50;

/// One list as the server sends it: its first rows, and how many match in all. When more match than were sent
/// ([hidden] above zero) the page says so under the list.
@immutable
class AdminList<T> {
  const AdminList(this.rows, {this.matching});

  final List<T> rows;

  /// How many match in all, as the server counted them; null when it sent no count.
  final int? matching;

  /// How many match in all. Never fewer than the rows sent.
  int get total => matching == null || matching! < rows.length ? rows.length : matching!;

  /// How many match and were not sent.
  int get hidden => total - rows.length;
}

// ─── Who may open what ────────────────────────────────────────────────────────────────────────────────────────────

/// What the signed-in person may open. The server decides this again on every call (admin_gate.dart on the server);
/// the app only uses it to choose what to SHOW.
@immutable
class AdminAccess {
  const AdminAccess({
    required this.role,
    required this.tokenHasDeveloperRole,
    required this.developer,
    required this.staff,
    required this.collegeId,
    required this.collegeName,
    this.viewingCollegeId,
    this.viewingCollegeName,
  });

  /// The role in LCM's own student table.
  final AccountRole role;

  /// True when this sign-in also carries the "lcm-developer" role of Keycloak, LCM's sign-in server. A developer
  /// needs both: the role in LCM and this one.
  final bool tokenHasDeveloperRole;

  /// True only with both: the developer dashboard opens.
  final bool developer;

  /// True for college staff and for developers: the review queue and the college's figures open.
  final bool staff;

  final String collegeId;
  final String collegeName;

  /// The college a developer is browsing instead of their own, if any.
  final String? viewingCollegeId;
  final String? viewingCollegeName;

  /// True for an account that is a developer in LCM but signed in without Keycloak's role: the tools stay closed,
  /// and the page says why.
  bool get developerWithoutToken => role == AccountRole.developer && !tokenHasDeveloperRole;

  @override
  bool operator ==(Object other) =>
      other is AdminAccess &&
      other.role == role &&
      other.tokenHasDeveloperRole == tokenHasDeveloperRole &&
      other.developer == developer &&
      other.staff == staff &&
      other.collegeId == collegeId &&
      other.collegeName == collegeName &&
      other.viewingCollegeId == viewingCollegeId &&
      other.viewingCollegeName == viewingCollegeName;

  @override
  int get hashCode => Object.hash(
    role,
    tokenHasDeveloperRole,
    developer,
    staff,
    collegeId,
    collegeName,
    viewingCollegeId,
    viewingCollegeName,
  );
}

// ─── AWS ──────────────────────────────────────────────────────────────────────────────────────────────────────────

/// Everything the dashboard shows about AWS (Amazon's cloud, where LCM runs). The five parts are read separately:
/// a part that could not be read is null and its `...Error` says why, so one failure never blanks the page.
@immutable
class CloudOverview {
  const CloudOverview({
    required this.configured,
    required this.stopAllowed,
    required this.fetchedAt,
    this.region,
    this.database,
    this.databaseError,
    this.email,
    this.emailError,
    this.machine,
    this.machineError,
    this.alarms,
    this.alarmsError,
    this.storage,
    this.storageError,
    this.queues = const <QueueFigures>[],
  });

  /// False when the server was started without its AWS settings (on a laptop): every part is then null.
  final bool configured;

  /// False while no start passphrase is set on the machine: the server then refuses Stop, because LCM could not
  /// start the database again. The database card says so instead of offering Stop.
  final bool stopAllowed;
  final DateTime fetchedAt;

  /// Which of AWS's data centres ("us-east-1").
  final String? region;
  final DatabasePower? database;
  final String? databaseError;
  final EmailStatus? email;
  final String? emailError;
  final MachineHealth? machine;
  final String? machineError;
  final List<CloudAlarm>? alarms;
  final String? alarmsError;
  final PhotoStorage? storage;
  final String? storageError;

  /// LCM's job queues, the notification queue first and then the image queue. Each says for itself whether it is
  /// set up and whether it could be read ([QueueFigures.problem]), so there is no error sentence for the whole part.
  final List<QueueFigures> queues;
}

/// The database server (AWS calls the service RDS).
@immutable
class DatabasePower {
  const DatabasePower({
    required this.instanceId,
    required this.status,
    this.engineVersion,
    this.instanceClass,
    this.allocatedGb,
    this.freeStorageBytes,
    this.connections,
    this.latestRestorableTime,
    this.backupRetentionDays,
    this.deletionProtection,
  });

  /// The server's name in AWS. Stopping it asks for this name, typed.
  final String instanceId;

  /// AWS's own word: available, stopped, starting, stopping, backing-up, modifying ...
  final String status;
  final String? engineVersion;

  /// The size of machine AWS runs it on ("db.t4g.micro").
  final String? instanceClass;
  final int? allocatedGb;
  final int? freeStorageBytes;
  final int? connections;

  /// The newest moment the automatic backups can restore to.
  final DateTime? latestRestorableTime;
  final int? backupRetentionDays;

  /// True when AWS refuses to delete this server until the protection is switched off.
  final bool? deletionProtection;

  /// The one state it can be stopped from.
  bool get isAvailable => status == 'available';
}

/// Amazon SES, the service that sends LCM's email.
@immutable
class EmailStatus {
  const EmailStatus({
    required this.productionAccess,
    required this.sendingEnabled,
    required this.max24HourSend,
    required this.sentLast24Hours,
    required this.maxSendRate,
    required this.identities,
    this.bounceRate,
    this.complaintRate,
  });

  /// False means the SANDBOX: mail reaches confirmed addresses only.
  final bool productionAccess;
  final bool sendingEnabled;
  final double max24HourSend;
  final double sentLast24Hours;

  /// The most emails per second.
  final double maxSendRate;

  /// Fractions (0.02 is 2 %); null when SES has no figure yet.
  final double? bounceRate;
  final double? complaintRate;
  final List<EmailIdentity> identities;
}

/// One sender or recipient address (or whole domain) SES knows, and whether its owner confirmed it.
@immutable
class EmailIdentity {
  const EmailIdentity({required this.name, required this.isDomain, required this.verified});

  final String name;
  final bool isDomain;
  final bool verified;
}

/// The machine LCM's server runs on (AWS calls the service EC2).
@immutable
class MachineHealth {
  const MachineHealth({this.instanceId, this.statusCheckFailed, this.cpuCreditBalance, this.cpuPercent});

  final String? instanceId;

  /// True when AWS's own status checks failed in the last ten minutes.
  final bool? statusCheckFailed;

  /// This kind of machine saves up "credits" while idle and spends them when busy; near zero it is slowed down.
  final double? cpuCreditBalance;
  final double? cpuPercent;
}

/// One alarm of CloudWatch, AWS's monitoring service.
@immutable
class CloudAlarm {
  const CloudAlarm({required this.name, required this.state, this.reason});

  final String name;

  /// OK, ALARM or INSUFFICIENT_DATA.
  final String state;
  final String? reason;
}

/// The bucket (AWS's word for a storage folder) that holds listing photos.
@immutable
class PhotoStorage {
  const PhotoStorage({required this.bucket, required this.objects, required this.bytes, required this.truncated});

  final String bucket;
  final int objects;
  final int bytes;

  /// True when the bucket holds more files than were counted.
  final bool truncated;
}

/// One of LCM's two job queues (AWS calls the service SQS): a line of jobs waiting for a worker to pick them up.
/// The notification queue carries push alerts and the timed clean-up jobs; the image queue carries photo resizing.
/// A job that fails five times is moved to the queue's "dead-letter queue", which stays empty when all is well.
@immutable
class QueueFigures {
  const QueueFigures({
    required this.key,
    required this.configured,
    this.waiting = 0,
    this.inFlight = 0,
    this.delayed = 0,
    this.oldestAgeSeconds,
    this.deadLetterConfigured = false,
    this.deadLetterWaiting,
    this.problem,
  });

  /// Which queue: "notification" or "image".
  final String key;

  /// False while the server has no address for this queue: it does not exist yet, and AWS was not asked.
  final bool configured;

  /// Jobs waiting to be picked up.
  final int waiting;

  /// Jobs a worker has picked up and is working on.
  final int inFlight;

  /// Jobs held back on purpose before they may be picked up.
  final int delayed;

  /// How long the oldest waiting job has waited, in seconds; null when AWS has no reading (an idle queue reports
  /// nothing).
  final int? oldestAgeSeconds;

  /// False while the server has no address for this queue's dead-letter queue.
  final bool deadLetterConfigured;

  /// Jobs that failed five times and wait in the dead-letter queue; null when it is not set up or was not read.
  final int? deadLetterWaiting;

  /// Why a reading failed, in one plain sentence; null when everything that is set up was read.
  final String? problem;

  /// True when jobs sit in the dead-letter queue: each failed five times, and someone has to look.
  bool get hasFailedJobs => (deadLetterWaiting ?? 0) > 0;
}

/// This month's AWS charges so far, and when AWS was asked.
@immutable
class MonthCost {
  const MonthCost({required this.amountUsd, required this.readAt});

  /// A decimal number as text, in US dollars: "3.41".
  final String amountUsd;
  final DateTime readAt;
}

/// The health card: the server program itself, its database, Keycloak, the build and the certificate.
@immutable
class SystemHealth {
  const SystemHealth({
    required this.serverStartedAt,
    required this.databaseOk,
    required this.keycloakOk,
    this.deployedCommit,
    this.latestCommit,
    this.databaseMs,
    this.databaseVersion,
    this.databaseSizeBytes,
    this.migrationVersion,
    this.keycloakMs,
    this.certificateExpiresAt,
  });

  final DateTime serverStartedAt;

  /// The commit (one saved version of the code) the running server was built from; null on a laptop.
  final String? deployedCommit;

  /// The newest commit on GitHub; null when GitHub could not be asked.
  final String? latestCommit;
  final bool databaseOk;

  /// How long the database took to answer one trivial question, in milliseconds.
  final int? databaseMs;
  final String? databaseVersion;
  final int? databaseSizeBytes;

  /// The newest migration (a dated change to the tables) the database has had applied.
  final String? migrationVersion;
  final bool keycloakOk;
  final int? keycloakMs;

  /// When the site's HTTPS certificate runs out. The web server renews it about a month before.
  final DateTime? certificateExpiresAt;
}

/// Whether what is running is the newest build.
enum BuildFreshness { upToDate, newerOnGitHub, unknown }

/// Compares the two commits of the health card.
BuildFreshness buildFreshness(SystemHealth health) {
  final String? deployed = health.deployedCommit;
  final String? latest = health.latestCommit;
  if (deployed == null || latest == null || deployed.isEmpty || latest.isEmpty) return BuildFreshness.unknown;
  return deployed == latest ? BuildFreshness.upToDate : BuildFreshness.newerOnGitHub;
}

// ─── Matching by meaning ──────────────────────────────────────────────────────────────────────────────────────────
//
// LCM compares what things MEAN, not only the words they share: a small model, the embedder, turns the words of a
// listing, a service or a Looking For post into a list of numbers (its vector), and two things with close numbers
// mean alike. "Is it already on LCM?" and the match alerts stand on it.

/// The three kinds of thing matching compares.
enum MatchingKind {
  listings('Listings', 'listing', 'listings'),
  services('Services', 'service', 'services'),
  requests('Looking For posts', 'Looking For post', 'Looking For posts');

  const MatchingKind(this.label, this.one, this.many);

  /// The words of its row.
  final String label;

  /// One of them, and several, inside a sentence.
  final String one;
  final String many;
}

/// For one kind: how many of the things matching can search have a vector that is current, how many have one made
/// from older words or by another model, and how many have none.
@immutable
class MatchingCount {
  const MatchingCount({required this.kind, required this.current, required this.outOfDate, required this.missing});

  final MatchingKind kind;
  final int current;
  final int outOfDate;
  final int missing;

  /// How many the button would embed.
  int get due => outOfDate + missing;
}

/// The matching card: is an embedder set up, does it answer, which model, and the three kinds' counts.
@immutable
class MatchingStatus {
  const MatchingStatus({required this.configured, required this.answering, required this.model, required this.kinds});

  /// False on a server started without an embedder's address: LCM then compares words only.
  final bool configured;
  final bool answering;
  final String model;
  final List<MatchingCount> kinds;

  /// How many things in all the button would embed.
  int get due => kinds.fold(0, (int sum, MatchingCount k) => sum + k.due);
}

/// One kind's line of a run of "Embed what is missing": how many it looked at, how many vectors it made, and how
/// many the embedder did not make.
@immutable
class MatchingFillLine {
  const MatchingFillLine({required this.kind, required this.checked, required this.embedded, required this.failed});

  final MatchingKind kind;
  final int checked;
  final int embedded;
  final int failed;
}

/// What one run did. [ran] is false when no embedder is set up: nothing was tried.
@immutable
class MatchingFill {
  const MatchingFill({required this.ran, required this.kinds, required this.milliseconds});

  final bool ran;
  final List<MatchingFillLine> kinds;
  final int milliseconds;

  int get embedded => kinds.fold(0, (int sum, MatchingFillLine k) => sum + k.embedded);
  int get failed => kinds.fold(0, (int sum, MatchingFillLine k) => sum + k.failed);
}

// ─── Records ──────────────────────────────────────────────────────────────────────────────────────────────────────

@immutable
class CollegeRow {
  const CollegeRow({
    required this.id,
    required this.name,
    required this.shortName,
    required this.emailDomains,
    required this.isDemo,
    required this.students,
    required this.listings,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String shortName;

  /// The school email endings whose students join this college ("touro.edu").
  final List<String> emailDomains;

  /// True for the demo college, whose content is loaded and cleared from the dashboard.
  final bool isDemo;
  final int students;
  final int listings;
  final DateTime createdAt;
}

/// One day's new sign-ups, listings and messages.
@immutable
class DailyCount {
  const DailyCount({required this.day, required this.signUps, required this.listings, required this.messages});

  final DateTime day;
  final int signUps;
  final int listings;
  final int messages;
}

/// One college's figures. Counts only: no names, no addresses and no message text.
@immutable
class CollegeSummary {
  const CollegeSummary({
    required this.collegeId,
    required this.collegeName,
    required this.students,
    required this.onboarded,
    required this.closedAccounts,
    required this.listingsAvailable,
    required this.listingsUnlisted,
    required this.auctionsOpen,
    required this.conversations,
    required this.messages,
    required this.servicesPending,
    required this.servicesAvailable,
    required this.requestsOpen,
    required this.daily,
  });

  final String collegeId;
  final String collegeName;
  final int students;

  /// How many finished the create-an-account wizard.
  final int onboarded;
  final int closedAccounts;
  final int listingsAvailable;
  final int listingsUnlisted;
  final int auctionsOpen;
  final int conversations;
  final int messages;
  final int servicesPending;
  final int servicesAvailable;

  /// Open Looking For requests.
  final int requestsOpen;

  /// The last 14 days, oldest first.
  final List<DailyCount> daily;
}

/// Sign-ups, listings and messages for every day since counting started. The server keeps these counts even when
/// the rows themselves are deleted later.
@immutable
class LifetimeActivity {
  const LifetimeActivity({
    required this.days,
    required this.signUps,
    required this.listings,
    required this.messages,
    this.collegeId,
    this.collegeName,
    this.countingSince,
  });

  /// The college counted; null for every real college added together.
  final String? collegeId;
  final String? collegeName;

  /// The day counting started; null when nothing has been counted yet.
  final DateTime? countingSince;

  /// One entry a day, oldest first, ending today. A day with nothing is there with zeros.
  final List<DailyCount> days;

  /// The three totals over all of [days].
  final int signUps;
  final int listings;
  final int messages;
}

@immutable
class StudentRow {
  const StudentRow({
    required this.id,
    required this.username,
    required this.email,
    required this.collegeId,
    required this.collegeName,
    required this.role,
    required this.onboarded,
    required this.closed,
    required this.seed,
    required this.listings,
    required this.createdAt,
  });

  final String id;
  final String username;
  final String email;
  final String collegeId;
  final String collegeName;
  final AccountRole role;
  final bool onboarded;

  /// True once the account was closed: it can no longer use LCM, and its open auctions were canceled. Nothing else of
  /// it was removed.
  final bool closed;

  /// True for a made-up seller of the demo college: no person and no sign-in behind it.
  final bool seed;
  final int listings;
  final DateTime createdAt;
}

/// How a listing is sold.
enum AdminSaleKind { priced, free, auction }

@immutable
class ListingRow {
  const ListingRow({
    required this.id,
    required this.title,
    required this.collegeId,
    required this.collegeName,
    required this.sellerId,
    required this.sellerUsername,
    required this.listed,
    required this.sale,
    required this.conversations,
    required this.createdAt,
    this.priceCents,
    this.unlistedAt,
    this.auctionOpen = false,
    this.bidCount,
  });

  final String id;
  final String title;
  final String collegeId;
  final String collegeName;
  final String sellerId;
  final String sellerUsername;

  /// True while students can browse it; false once it was taken off the board.
  final bool listed;
  final AdminSaleKind sale;

  /// The price in cents (money is kept as whole cents); null for a free listing or an auction.
  final int? priceCents;

  /// How many chats were started about it.
  final int conversations;
  final DateTime? unlistedAt;

  /// True for an auction that still takes bids: the only kind of listing "Cancel auction" is offered on.
  final bool auctionOpen;

  /// How many bids an auction has; null for any other listing.
  final int? bidCount;
  final DateTime createdAt;
}

/// One student business waiting for review.
@immutable
class ReviewService {
  const ReviewService({
    required this.id,
    required this.name,
    required this.description,
    required this.ownerUsername,
    required this.collegeId,
    required this.collegeName,
    required this.categoryName,
    required this.createdAt,
    this.priceNote,
    this.hours,
    this.area,
    this.contactNote,
  });

  final String id;
  final String name;
  final String description;
  final String ownerUsername;
  final String collegeId;
  final String collegeName;
  final String categoryName;
  final DateTime createdAt;

  /// What the owner wrote about the price, the hours, where they work and how to reach them. Each is null when
  /// they left it empty.
  final String? priceNote;
  final String? hours;
  final String? area;
  final String? contactNote;
}

// ─── Ratings (staff and developers) ───────────────────────────────────────────────────────────────────────────────

/// Which ratings the staff list shows: every one, those with an open report, or the removed ones.
enum RatingFilter {
  all('All'),
  reported('Reported'),
  removed('Removed');

  const RatingFilter(this.label);

  /// The words on its chip.
  final String label;
}

/// Where a rating stands, for staff.
enum RatingState {
  shown('Shown'),
  reported('Reported'),
  removed('Removed');

  const RatingState(this.label);

  /// The words on its chip.
  final String label;
}

/// One rating, as staff see it: everything about it, who wrote it included (rules approved 2026-12-14: nobody but
/// staff sees who wrote a rating). It is about exactly one thing: a service ([serviceName]) or a student
/// ([ratedUsername]).
@immutable
class RatingRow {
  const RatingRow({
    required this.id,
    required this.collegeId,
    required this.collegeName,
    required this.stars,
    required this.createdAt,
    required this.updatedAt,
    this.raterUsername,
    this.serviceName,
    this.ratedUsername,
    this.body,
    this.reportedAt,
    this.reportedByUsername,
    this.removedAt,
    this.removedByUsername,
    this.removedReason,
    this.basedOnTitle,
    this.basis = RatingBasis.lookingFor,
  });

  final String id;
  final String collegeId;
  final String collegeName;
  final int stars;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Who wrote it. Null when their account is gone.
  final String? raterUsername;

  /// What it is about: a service's name, or a student's username. One of the two is set.
  final String? serviceName;
  final String? ratedUsername;
  final String? body;

  /// The open report: when, and by whom (the service's owner, or the student it is about).
  final DateTime? reportedAt;
  final String? reportedByUsername;

  /// When staff removed it, who did, and the reason its writer was told.
  final DateTime? removedAt;
  final String? removedByUsername;
  final String? removedReason;

  /// What a rating of a student was for ([basis]: a Looking For post, an auction or a sale) and that thing's title.
  /// The title is null for a service's rating, and once the post or listing is gone.
  final String? basedOnTitle;
  final RatingBasis basis;

  bool get aboutService => serviceName != null;

  RatingState get state => removedAt != null
      ? RatingState.removed
      : (reportedAt != null ? RatingState.reported : RatingState.shown);
}

/// Where a service stands.
enum ServiceState {
  pendingReview('Waiting for review'),
  available('On the Hub'),
  rejected('Turned down'),
  unlisted('Taken down');

  const ServiceState(this.label);

  /// The words on its chip.
  final String label;
}

/// One student service, as the record tools list it.
@immutable
class ServiceRow {
  const ServiceRow({
    required this.id,
    required this.name,
    required this.collegeId,
    required this.collegeName,
    required this.ownerId,
    required this.ownerUsername,
    required this.categoryName,
    required this.state,
    required this.conversations,
    required this.createdAt,
    this.reviewNote,
    this.unlistedAt,
  });

  final String id;
  final String name;
  final String collegeId;
  final String collegeName;
  final String ownerId;
  final String ownerUsername;
  final String categoryName;
  final ServiceState state;

  /// How many chats were started about it.
  final int conversations;

  /// For a service that was turned down: the reason its owner was given.
  final String? reviewNote;
  final DateTime? unlistedAt;
  final DateTime createdAt;
}

/// Where a Looking For post stands.
enum RequestState {
  open('Open'),
  settled('Settled'),
  expired('Closed');

  const RequestState(this.label);

  /// The words on its chip.
  final String label;
}

/// One Looking For post, as the record tools list it.
@immutable
class RequestRow {
  const RequestRow({
    required this.id,
    required this.title,
    required this.collegeId,
    required this.collegeName,
    required this.requesterId,
    required this.requesterUsername,
    required this.categoryName,
    required this.state,
    required this.claims,
    required this.conversations,
    required this.expiresAt,
    required this.createdAt,
    this.budgetCents,
  });

  final String id;
  final String title;
  final String collegeId;
  final String collegeName;
  final String requesterId;
  final String requesterUsername;
  final String categoryName;
  final RequestState state;

  /// What the student offers to pay, in cents; null when they named no amount.
  final int? budgetCents;

  /// How many students offered to help, and how many chats were started about it.
  final int claims;
  final int conversations;

  /// When it leaves the board by itself (or left it, for one that is closed).
  final DateTime expiresAt;
  final DateTime createdAt;
}

/// One sign-in at Keycloak. A sign-in without an LCM profile is someone who signed up and never confirmed their
/// email, or never came back.
@immutable
class LoginRow {
  const LoginRow({
    required this.id,
    required this.username,
    required this.emailVerified,
    required this.hasProfile,
    this.email,
    this.createdAt,
  });

  /// Keycloak's own id for the sign-in.
  final String id;
  final String username;
  final String? email;
  final bool emailVerified;
  final DateTime? createdAt;

  /// True when LCM has a profile for this sign-in.
  final bool hasProfile;
}

/// The answer to "list the sign-ins".
@immutable
class LoginsList {
  const LoginsList({required this.configured, required this.logins, this.total});

  /// False when the server has no admin login for Keycloak: the list is then empty, and that is not an error.
  final bool configured;
  final List<LoginRow> logins;

  /// How many sign-ins match in all, by Keycloak's own count; null when that count could not be read.
  final int? total;

  /// How many match and are not in [logins]; 0 when the count is not known.
  int get hidden => total == null || total! <= logins.length ? 0 : total! - logins.length;
}

// ─── College staff invitations ────────────────────────────────────────────────────────────────────────────────────

/// Where a staff invitation stands (the owner's decision of 2026-12-20: college staff join only this way).
enum StaffInviteState {
  /// Sent, and its link still works.
  waiting,

  /// The person set a password and signed in: their staff account exists.
  accepted,

  /// Its days ran out before it was used. A developer may send it again.
  expired,

  /// A developer took it back. Its link no longer works.
  withdrawn,
}

/// One staff invitation, as the developer dashboard lists it.
@immutable
class StaffInviteRow {
  const StaffInviteRow({
    required this.id,
    required this.collegeId,
    required this.collegeName,
    required this.name,
    required this.email,
    required this.state,
    required this.invitedByName,
    required this.createdAt,
    required this.expiresAt,
    required this.sendCount,
    this.lastSentAt,
    this.acceptedAt,
    this.withdrawnAt,
  });

  final String id;
  final String collegeId;
  final String collegeName;

  /// The person's name, as the developer typed it.
  final String name;
  final String email;
  final StaffInviteState state;

  /// The username of the developer who sent it.
  final String invitedByName;
  final DateTime createdAt;

  /// When its link stops working.
  final DateTime expiresAt;

  /// When its email last went out; null when it never did.
  final DateTime? lastSentAt;

  /// How many times its email went out.
  final int sendCount;
  final DateTime? acceptedAt;
  final DateTime? withdrawnAt;

  /// "Send again" is offered while it waits and once it expired.
  bool get maySendAgain => state == StaffInviteState.waiting || state == StaffInviteState.expired;

  /// "Withdraw" is offered unless it was accepted (and does nothing new once it was withdrawn).
  bool get mayWithdraw => state == StaffInviteState.waiting || state == StaffInviteState.expired;
}

/// The answer to inviting, sending again or withdrawing: the invitation as it now stands, and, when something needs
/// a follow-up ("The invitation is saved, but the email could not be sent."), the server's sentence.
@immutable
class StaffInviteDone {
  const StaffInviteDone(this.invite, {this.note});

  final StaffInviteRow invite;
  final String? note;
}

/// How many rows of one kind a delete removes: "listings", 3.
@immutable
class PurgeCount {
  const PurgeCount(this.what, this.rows);

  final String what;
  final int rows;

  @override
  bool operator ==(Object other) => other is PurgeCount && other.what == what && other.rows == rows;

  @override
  int get hashCode => Object.hash(what, rows);
}

/// What a delete WOULD remove (a preview) or DID remove.
@immutable
class PurgeReport {
  const PurgeReport({required this.counts, required this.preview, this.loginRemoved, this.note});

  final List<PurgeCount> counts;

  /// True when nothing was kept: this was only a preview.
  final bool preview;

  /// For a deleted student: whether their sign-in was removed too. Null when it does not apply.
  final bool? loginRemoved;

  /// One plain sentence when something needs a follow-up ("the sign-in was not removed").
  final String? note;
}

// ─── Categories and rules ─────────────────────────────────────────────────────────────────────────────────────────

/// The three boards that keep a category list of their own.
enum CategoryBoardKind {
  item('Items', 'item'),
  service('Services', 'service'),
  request('Looking For', 'request');

  const CategoryBoardKind(this.label, this.one);

  /// The board's name on its switch.
  final String label;

  /// One post of the board inside a sentence: "the item category".
  final String one;
}

/// One category, as the Categories page lists it. A top-level category has no [parentId]; the ones under it name
/// it. There are two levels at most.
@immutable
class CategoryRow {
  const CategoryRow({
    required this.id,
    required this.board,
    required this.slug,
    required this.name,
    required this.sortOrder,
    required this.freeOnly,
    required this.retired,
    required this.uses,
    required this.protected,
    this.parentId,
    this.retiredAt,
  });

  final String id;
  final String? parentId;
  final CategoryBoardKind board;

  /// The fixed name the code and every post use for it. Made from its first name, and never changed after.
  final String slug;

  /// What people see. It can be changed at any time.
  final String name;

  /// Where it goes among the others at its level: smaller first.
  final int sortOrder;

  /// True for a category of items that may only be given away free.
  final bool freeOnly;

  /// True once it was retired: people posting are no longer offered it, and posts already in it keep it.
  final bool retired;
  final DateTime? retiredAt;

  /// How many posts are filed under it.
  final int uses;

  /// True for a board's catch-all ("Other", "Other service"), which can never be retired.
  final bool protected;

  bool get isTopLevel => parentId == null;
}

/// One major, as the Majors page lists it.
@immutable
class MajorRow {
  const MajorRow({
    required this.id,
    required this.name,
    required this.retired,
    required this.students,
    required this.listings,
  });

  final String id;
  final String name;

  /// True once it was retired: nobody is offered it any more, and whoever has it keeps it.
  final bool retired;

  /// How many students have it, and how many listings are marked as useful for it.
  final int students;
  final int listings;
}

/// What kind of number a rule takes.
enum RuleKind { wholeNumber, decimal, days }

/// One marketplace rule a developer may change: a number with a default and the range it may move in.
@immutable
class RuleRow {
  const RuleRow({
    required this.key,
    required this.group,
    required this.label,
    required this.help,
    required this.kind,
    required this.unit,
    required this.value,
    required this.defaultValue,
    required this.min,
    required this.max,
    required this.changed,
    this.updatedByUsername,
    this.updatedAt,
  });

  /// The rule's fixed name ("interest.half_life_days"). A refused value names it as the entry at fault.
  final String key;

  /// The heading it sits under on the Rules page.
  final String group;
  final String label;

  /// One sentence saying what the number does.
  final String help;
  final RuleKind kind;

  /// "points", "days".
  final String unit;

  /// The value in force and the default, as text ("3", "2.5").
  final String value;
  final String defaultValue;
  final double min;
  final double max;

  /// True when a developer set it to something other than leaving the default.
  final bool changed;
  final String? updatedByUsername;
  final DateTime? updatedAt;
}

/// The demo college: a separate college filled with made-up sellers and a cleaned copy of old marketplace posts, so
/// search can be shown at full size without touching a real college's data.
@immutable
class DemoCollegeStatus {
  const DemoCollegeStatus({
    required this.sellers,
    required this.listings,
    required this.seedListings,
    required this.seedVersion,
    required this.viewing,
    this.collegeId,
    this.collegeName,
  });

  /// Null until the demo college has been created.
  final String? collegeId;
  final String? collegeName;
  final int sellers;
  final int listings;

  /// How many listings the seed (the file the demo content is loaded from) holds, and which seed it is.
  final int seedListings;
  final String seedVersion;

  /// True when the developer asking is browsing the demo college right now.
  final bool viewing;
}

/// One line of the dashboards' own log: who did what, and when.
@immutable
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.at,
    required this.actorName,
    required this.action,
    this.targetKind,
    this.targetId,
    this.collegeName,
    this.detail,
  });

  final String id;
  final DateTime at;
  final String actorName;

  /// What was done, as a fixed word: database.stop, student.delete, listing.unlist ...
  final String action;
  final String? targetKind;
  final String? targetId;
  final String? collegeName;

  /// One short plain sentence. Never an email address and never message text.
  final String? detail;
}

/// The public "Is LCM up?" answer.
@immutable
class SystemStatus {
  const SystemStatus({required this.apiOk, required this.databaseOk, required this.checkedAt});

  /// The API is LCM's server program. It answered, or there would be no reply at all.
  final bool apiOk;
  final bool databaseOk;
  final DateTime checkedAt;
}
