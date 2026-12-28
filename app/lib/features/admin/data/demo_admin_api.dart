// The DEMO build's [AdminApi]: every dashboard and status-page answer, from made-up data kept in memory, so the
// whole dashboard can be clicked through with no server. Nothing here leaves the phone, and closing the app puts
// everything back.
//
// It follows the real server's rules closely enough to teach them (the server files are named beside each):
// - who may ask what: staff, developer, developer with a fresh sign-in (lcm_server .../admin/admin_gate.dart);
// - the typed confirmations: the database server's name, a student's username, a listing's title, a service's
//   name, a Looking For post's title, "clear test data", "reset activity";
// - the refusals, in the server's own sentences ("Nobody changes their own role.");
// - a preview of a delete counts exactly what the delete then removes, because both walk the same lists;
// - every change adds a line to the activity log.
//
// THE CATEGORIES are not kept here: they are the demo build's own category list, which Home, the filters and the
// post form read. The router hands it in ([DemoAdminApi.categoryPort], data/category_port.dart), so a category
// renamed on the practice dashboard is renamed on the practice Home at once.
//
// THE MAJORS are the practice copy's own list too ([DemoAdminApi.majorPort], data/major_port.dart): a major renamed
// here is renamed at once on Account, on the practice Home and in sign-up.
//
// THE RATINGS are not kept here either: they are the demo build's own ratings of services and people, which the
// flyer, the cards and the Account page read. The router hands them in the same way ([DemoAdminApi.ratingsPort],
// data/ratings_port.dart), so a rating removed here is gone from the practice flyer at once, and the Rules page's
// "Ratings before an average shows" decides when the practice Service Hub shows a service's average.
//
// THE POSTS OF THE STUDENTS WHO CAN SIGN IN to the practice copy are the real ones, handed in the same way
// ([DemoAdminApi.postsPort], data/student_posts_port.dart), beside the invented ones of the simulated students: one
// taken down here is off the practice Home, Service Hub or Bounty Board at once, and its owner is told. They go with
// their student when a developer deletes the student. The counts and the lists hold both; the activity chart, the
// matching and the category counts are of the invented ones alone.
//
// The DATABASE really moves: available → stopping → stopped, and after Start with the demo passphrase, starting →
// available, each step a few seconds long. Nothing ticks to make that happen: the state is worked out from the
// clock each time someone asks, so a test can move the clock and see every step.
//
// One thing is kinder than the real server, on purpose: with the real database stopped, LCM cannot read who is
// asking, so every dashboard call fails until it is started again. Here the dashboard keeps answering, so the
// database card can be watched going through its states.
//
// THE PEOPLE are the demo build's own made-up people (features/auth/data/people.dart): the three demo sign-ins and
// the fourteen simulated sellers. The listings and the two unfinished sign-ins are invented here, the services, the
// Looking For posts and the rules in demo_admin_seed.dart; none names a real person.
import 'package:flutter/foundation.dart' show ValueNotifier, listEquals;

import '../../../core/demo/outcome.dart';
import '../../auth/data/account.dart';
import '../../auth/data/demo_major_store.dart';
import '../../auth/data/people.dart';
import '../../auth/data/tenants.dart';
import 'admin_api.dart';
import 'admin_models.dart';
import 'admin_words.dart';
import 'category_port.dart';
import 'major_port.dart';
import 'meal_menu_port.dart';
import 'demo_admin_seed.dart';
import 'ratings_port.dart';
import 'student_posts_port.dart';

/// The name the server gives the test-data college, and so does the demo.
const String demoCollegeName = 'LCM Test Data College';

/// The demo database server's name. Stopping it asks for this, typed.
const String demoDatabaseName = 'lcm-demo-db';

/// The passphrase the demo's status page accepts. It is made up, protects nothing, and the demo status page shows
/// it, so anyone clicking through can start the database again.
const String demoStartPassphrase = 'start demo';

/// How long each step of the demo database takes.
const Duration demoStopTakes = Duration(seconds: 4);
const Duration demoStartTakes = Duration(seconds: 6);
const Duration demoSnapshotTakes = Duration(seconds: 3);
const Duration demoStartsItselfAfter = Duration(days: 7);

/// How far back the demo's all-time activity chart starts counting: about five months.
const int demoActivityDays = 150;

/// The ending of a made-up demo seller's address. ".invalid" is a name the internet's own rules promise will never
/// exist, so no such address can receive mail or belong to anyone. (The same ending the server uses.)
const String seedEmailDomain = 'seed.lcm.invalid';

/// The model the demo's embedder names: the one the server's embedder runs.
const String demoEmbeddingModel = 'mdbr-leaf-ir@4262131b';

/// The server's sentences, word for word, so the demo reads like the real thing.
const String _notAllowedHere = "You can't do that here.";
const String _needsBothKeys =
    "Your LCM account is a developer, but this sign-in does not carry Keycloak's lcm-developer role. Both are needed.";
const String freshSignInSentence =
    'For safety, sign in again to do this: this action needs a password typed in the last few minutes.';

class _College {
  _College({
    required this.id,
    required this.name,
    required this.shortName,
    required this.emailDomains,
    required this.createdAt,
    this.isDemo = false,
  });

  final String id;
  final String name;
  final String shortName;
  final List<String> emailDomains;
  final DateTime createdAt;
  final bool isDemo;
}

class _Student {
  _Student({
    required this.id,
    required this.username,
    required this.email,
    required this.collegeId,
    required this.createdAt,
    this.role = AccountRole.student,
    this.onboarded = true,
    this.seed = false,
  });

  final String id;
  final String username;
  final String email;
  final String collegeId;
  final DateTime createdAt;
  AccountRole role;
  bool onboarded;
  bool closed = false;
  final bool seed;
}

class _Listing {
  _Listing({
    required this.id,
    required this.title,
    required this.sellerId,
    required this.collegeId,
    required this.sale,
    required this.createdAt,
    this.priceCents,
    this.conversations = 0,
    this.unlistedAt,
    this.bidCount,
    this.portId,
    this.sellerUsername,
    this.takesBids = true,
  });

  final String id;
  final String title;
  final String sellerId;
  final String collegeId;

  /// The listing's own id in the practice copy, for one of a student who can sign in there; null for an invented one.
  final String? portId;
  final String? sellerUsername;
  final AdminSaleKind sale;
  final int? priceCents;
  final int conversations;
  final DateTime createdAt;
  DateTime? unlistedAt;

  /// An auction's bids; null for any other listing.
  final int? bidCount;

  /// False once a student's own auction has ended. An invented one never reaches an end: it is open until it leaves the
  /// board.
  final bool takesBids;

  /// True while it still takes bids.
  bool get auctionOpen => sale == AdminSaleKind.auction && unlistedAt == null && takesBids;

  bool get hasBids => (bidCount ?? 0) > 0;
}

class _Service {
  _Service({
    required this.id,
    required this.name,
    required this.description,
    required this.ownerId,
    required this.ownerUsername,
    required this.collegeId,
    required this.categorySlug,
    required this.categoryName,
    required this.createdAt,
    this.state = ServiceState.available,
    this.conversations = 0,
    this.bookmarks = 0,
    this.ratings = 0,
    this.reviewNote,
    this.unlistedAt,
    this.priceNote,
    this.hours,
    this.area,
    this.contactNote,
    this.portId,
  });

  final String id;
  final String name;

  /// As a listing's.
  final String? portId;
  final String description;
  final String ownerId;
  final String ownerUsername;
  final String collegeId;

  /// Its category on the Services board, by slug, and that category's name when the demo started (shown only when
  /// the category list has not been handed in).
  final String categorySlug;
  final String categoryName;
  final DateTime createdAt;
  final int conversations;
  final int bookmarks;
  final int ratings;
  final String? priceNote;
  final String? hours;
  final String? area;
  final String? contactNote;
  ServiceState state;
  String? reviewNote;
  DateTime? unlistedAt;
}

class _Request {
  _Request({
    required this.id,
    required this.title,
    required this.requesterId,
    required this.collegeId,
    required this.categorySlug,
    required this.categoryName,
    required this.state,
    required this.claims,
    required this.conversations,
    required this.expiresAt,
    required this.createdAt,
    this.budgetCents,
    this.portId,
    this.requesterUsername,
  });

  final String id;

  /// As a listing's.
  final String? portId;
  final String? requesterUsername;
  final String title;
  final String requesterId;
  final String collegeId;
  final String categorySlug;
  final String categoryName;
  final int? budgetCents;
  final int claims;
  final int conversations;
  final DateTime createdAt;
  RequestState state;
  DateTime expiresAt;
}

class _Login {
  _Login({required this.id, required this.username, required this.email, required this.verified, this.createdAt});

  final String id;
  final String username;
  final String email;
  final bool verified;
  final DateTime? createdAt;
}

class _Invite {
  _Invite({
    required this.id,
    required this.collegeId,
    required this.name,
    required this.email,
    required this.invitedBy,
    required this.createdAt,
    required this.expiresAt,
    this.lastSentAt,
    this.sendCount = 0,
    this.acceptedAt,
  });

  final String id;
  final String collegeId;
  final String name;
  final String email;
  final String invitedBy;
  final DateTime createdAt;
  DateTime expiresAt;
  DateTime? lastSentAt;
  int sendCount;
  DateTime? acceptedAt;
  DateTime? withdrawnAt;
}

/// Who is asking the demo stand-in: the stand-in for "the signed-in account, as the server reads it".
class DemoCaller {
  const DemoCaller({
    required this.role,
    this.id = demoDeveloperId,
    this.username = 'lcm.developer',
    this.collegeId = landerCollegeId,
    this.tokenHasDeveloperRole = true,
  });

  /// Nobody signed in: a plain visitor, who may only use the public status calls.
  static const DemoCaller nobody = DemoCaller(role: AccountRole.student, id: '', username: '');

  final AccountRole role;
  final String id;
  final String username;
  final String collegeId;

  /// False plays an account that is a developer in LCM but signed in without Keycloak's developer role.
  final bool tokenHasDeveloperRole;
}

class DemoAdminApi implements AdminApi {
  /// [caller] answers who is "signed in" each time a call is made, so ONE stand-in serves everyone who signs in
  /// while the app is open: a developer can stop the database, sign out, and find it stopped on the status page.
  /// [clock] tells the time; a test hands in one it can move. [network] answers the pretend connection's failure,
  /// or null while requests get through.
  DemoAdminApi({required DateTime Function() clock, required this.caller, Failed? Function()? network})
    : _clock = clock,
      _network = network ?? (() => null) {
    _startedAt = clock();
    _fill();
  }

  /// The same, for one fixed person: what a test usually wants.
  DemoAdminApi.as(DemoCaller who, {required DateTime Function() clock, Failed? Function()? network})
    : this(clock: clock, caller: () => who, network: network);

  final DateTime Function() _clock;

  /// Who is signed in right now.
  final DemoCaller Function() caller;
  final Failed? Function() _network;
  late final DateTime _startedAt;

  AccountRole get role => caller().role;
  String get meId => caller().id;
  String get username => caller().username;
  String get collegeId => caller().collegeId;
  bool get tokenHasDeveloperRole => caller().tokenHasDeveloperRole;

  /// True makes every action that needs a fresh sign-in answer "sign in again", until [noteFreshSignIn]. A test (or
  /// a curious developer) sets it to see that path.
  bool signInIsStale = false;

  /// True makes the next student delete leave the sign-in behind, the way a real one does when Keycloak does not
  /// answer, so the follow-up note can be seen.
  bool failNextLoginRemoval = false;

  /// False plays a server started without its AWS settings, as on a laptop: the overview then says "not
  /// configured" and holds nothing, which the page shows as one calm sentence.
  bool awsConfigured = true;

  /// False plays a server with no addresses for its job queues, which is how the live site is until the photos
  /// update: each queue then says "not set up yet".
  bool queuesSetUp = true;

  /// A sentence here plays AWS refusing to read the image queue: the queue then shows that sentence. One that starts
  /// with [deadLetterProblemLead] plays a failure to read its dead-letter queue only.
  String? queueProblem;

  /// False plays a machine with no start passphrase set: the overview then says Stop is not allowed, and Stop is
  /// refused in the server's own sentence, because nothing could start the database again.
  bool startPassphraseSet = true;

  /// False plays a server with no admin login for Keycloak: the sign-ins cannot be listed, and the page says so
  /// calmly.
  bool keycloakConfigured = true;

  /// True makes the next staff invitation email fail to go, the way a real one does when Keycloak's mail does not
  /// answer, so the follow-up sentence can be seen.
  bool failNextInviteEmail = false;

  /// Set to play Keycloak refusing the next invitation email, with this reason (the server's second kind of email
  /// failure, 2026-12-20: a setting in Keycloak, not the mail server).
  String? keycloakRefusesNextInvite;

  /// The server's sentences for that refusal: the note after inviting, and the answer to "Send again".
  static String keycloakInviteNote(String reason) =>
      'The invitation is saved, but Keycloak refused to send the email: $reason. This is a setting in Keycloak, not '
      'the mail server.';
  static String keycloakResendRefusal(String reason) =>
      'Keycloak refused to send the email: $reason. This is a setting in Keycloak, not the mail server.';

  /// False plays a server started without an embedder's address: matching then compares words only, the card says
  /// so, and "Embed what is missing" answers that nothing was tried.
  bool embedderSetUp = true;

  /// False plays an embedder that is set up but silent: the card says "Not answering", and a run makes no vector.
  bool embedderAnswers = true;

  /// How long a run of "Embed what is missing" pretends to take, so the card can be seen saying "Embedding…" (the
  /// real run takes as long as the embedder does). A test that only wants the answer sets it to nothing.
  Duration matchingFillTakes = const Duration(milliseconds: 900);

  /// How many times AWS was "asked" for the month's cost. Each fresh reading costs a cent on the real server, so
  /// the dashboard must never ask by itself; a test checks this stays 0 until the button is pressed.
  int costReadings = 0;

  final List<_College> _colleges = <_College>[];
  final List<_Student> _students = <_Student>[];

  /// The ids of the students deleted here: they no longer count under their major.
  final Set<String> _deletedStudents = <String>{};
  final List<_Listing> _listings = <_Listing>[];
  final List<_Service> _services = <_Service>[];
  final List<_Request> _requests = <_Request>[];

  /// The rules a developer changed: the value as text, who set it and when. A rule not in here has its default.
  final Map<String, ({String value, String by, DateTime at})> _ruleChanges =
      <String, ({String value, String by, DateTime at})>{};

  /// The demo build's category list, handed in by the router (core/router/app_router.dart), the one file that may
  /// reach the listings world where it is kept. Null where nobody handed it in (a test of something else): the
  /// category calls then say the list is not connected.
  DemoCategoryPort? categoryPort;

  /// The practice copy's list of majors, handed in by the router (major_port.dart), as the category list is.
  DemoMajorPort? majorPort;

  /// The demo build's meal menu, handed in by the router (meal_menu_port.dart), as the category list is.
  DemoMealMenuPort? mealMenuPort;

  /// The demo build's ratings, handed in by the router the same way. Null where nobody handed them in: the ratings
  /// calls then say the list is not connected.
  DemoRatingsPort? ratingsPort;

  /// The practice copy's posts of the students who can sign in there, handed in by the router the same way. Null where
  /// nobody handed them in: the lists then hold the invented ones only.
  DemoStudentPostsPort? postsPort;

  /// How the id of such a post begins on the dashboard, so that it is never an invented one's ("svc-1" is both).
  static const String _portIdStart = 'student-';

  /// Every listing, the invented ones and the students' own as they stand now.
  List<_Listing> get _allListings => <_Listing>[
    ..._listings,
    for (final StudentListing l in postsPort?.listings() ?? const <StudentListing>[])
      _Listing(
        id: '$_portIdStart${l.id}',
        portId: l.id,
        title: l.title,
        sellerId: l.sellerId,
        sellerUsername: l.sellerUsername,
        collegeId: l.collegeId,
        sale: l.sale,
        priceCents: l.priceCents,
        conversations: l.conversations,
        createdAt: l.createdAt,
        unlistedAt: l.unlistedAt,
        bidCount: l.bidCount,
        takesBids: l.auctionOpen,
      ),
  ];

  List<_Service> get _allServices => <_Service>[
    ..._services,
    for (final StudentService s in postsPort?.services() ?? const <StudentService>[])
      _Service(
        id: '$_portIdStart${s.id}',
        portId: s.id,
        name: s.name,
        description: '',
        ownerId: s.ownerId,
        ownerUsername: s.ownerUsername,
        collegeId: s.collegeId,
        categorySlug: s.categorySlug,
        categoryName: s.categoryName,
        createdAt: s.createdAt,
        state: s.state,
        conversations: s.conversations,
        bookmarks: s.bookmarks,
        ratings: s.ratings,
        unlistedAt: s.unlistedAt,
      ),
  ];

  List<_Request> get _allRequests => <_Request>[
    ..._requests,
    for (final StudentRequest r in postsPort?.requests() ?? const <StudentRequest>[])
      _Request(
        id: '$_portIdStart${r.id}',
        portId: r.id,
        title: r.title,
        requesterId: r.requesterId,
        requesterUsername: r.requesterUsername,
        collegeId: r.collegeId,
        categorySlug: r.categorySlug,
        categoryName: r.categoryName,
        budgetCents: r.budgetCents,
        state: r.state,
        claims: r.claims,
        conversations: r.conversations,
        expiresAt: r.expiresAt,
        createdAt: r.createdAt,
      ),
  ];

  /// The meaning vectors the demo "holds", by kind and id ("listings:item-3"): true for one that is current, false
  /// for one made from older words. A thing matching can search that is not in here has none yet.
  final Map<String, bool> _vectors = <String, bool>{};

  /// The moment the all-time activity chart counts from, and the day it was last emptied (null = never).
  late DateTime _activitySince;
  DateTime? _activityResetDay;
  final List<_Login> _logins = <_Login>[];
  final List<_Invite> _invites = <_Invite>[];
  final List<EmailIdentity> _identities = <EmailIdentity>[];
  final List<AuditEntry> _log = <AuditEntry>[];
  final List<DateTime> _wrongPassphrases = <DateTime>[];

  /// Students who "bid on someone else's auction": the server will not delete those, only close them.
  final Set<String> _bidders = <String>{'s9'};

  /// Counts the times Stop or Start was accepted. The app's maintenance notice (core/widgets/maintenance_notice.dart)
  /// listens, so it asks the status call again at once.
  final ValueNotifier<int> databaseMoves = ValueNotifier<int>(0);

  DateTime? _stopSentAt;
  DateTime? _startSentAt;
  DateTime? _snapshotSentAt;
  MonthCost? _cost;
  String? _viewingCollegeId;
  int _nextId = 1;

  static const String _demoCollegeId = 'demo';
  static const String _seedVersion = 'demo-build-seed-1';

  /// The made-up posts the demo college is loaded with: a title, cents (null = free), how many days ago, and which
  /// of the four made-up sellers.
  static const List<(String, int?, int, int)> _seed = <(String, int?, int, int)>[
    ('Statistics textbook, 4th edition', 3500, 12, 0),
    ('Dorm desk chair', 2000, 40, 1),
    ('Microwave, 700 watts', 2500, 95, 2),
    ('Graphing calculator', 4500, 180, 3),
    ('Box of hangers', null, 260, 0),
    ('Floor lamp', 1500, 410, 1),
    ('Biology lab manual', 1000, 640, 2),
    ('Rolling suitcase', 3000, 880, 3),
  ];

  // ─── The made-up data ───────────────────────────────────────────────────────────────────────────────────────────

  void _fill() {
    final DateTime now = _clock();
    DateTime daysAgo(int days, [int hours = 0]) => now.subtract(Duration(days: days, hours: hours));

    for (final Tenant t in <Tenant>[landerCollege, sampleCollege]) {
      _colleges.add(
        _College(
          id: t.id,
          name: t.name,
          shortName: t.shortName.toLowerCase().replaceAll(' ', '-'),
          emailDomains: t.emailDomains,
          createdAt: daysAgo(t.isSample ? 30 : 120),
        ),
      );
    }

    // The three demo sign-ins, then the fourteen simulated sellers, joined at made-up moments over the last weeks.
    final List<Account> people = <Account>[demoStudent, demoStaff, demoDeveloper, ...simulatedSellers];
    for (int i = 0; i < people.length; i++) {
      final Account a = people[i];
      final DateTime joined = daysAgo(i < 3 ? 60 + i : (i * 5) % 19, i * 3);
      _students.add(
        _Student(
          id: a.id,
          username: a.username,
          email: a.email,
          collegeId: a.tenantId,
          role: a.role,
          // The last seller signed up and has not finished the wizard yet, so that state can be seen too.
          onboarded: i != people.length - 1,
          createdAt: joined,
        ),
      );
      _logins.add(_Login(id: 'kc-${a.id}', username: a.username, email: a.email, verified: true, createdAt: joined));
    }
    // Two sign-ins that never became LCM profiles: one never confirmed its email, one never came back.
    _logins
      ..add(
        _Login(
          id: 'kc-unfinished-1',
          username: 'new.signup',
          email: 'new.signup@people.demo.test',
          verified: false,
          createdAt: daysAgo(1, 4),
        ),
      )
      ..add(
        _Login(
          id: 'kc-unfinished-2',
          username: 'left.early',
          email: 'left.early@people.demo.test',
          verified: true,
          createdAt: daysAgo(9),
        ),
      );

    void listing(
      String title,
      String seller,
      AdminSaleKind sale,
      int? cents,
      int chats,
      int days, {
      int? unlistedDays,
      int? bids,
    }) {
      _listings.add(
        _Listing(
          id: 'item-${_listings.length + 1}',
          title: title,
          sellerId: seller,
          collegeId: _students.firstWhere((_Student s) => s.id == seller).collegeId,
          sale: sale,
          priceCents: cents,
          conversations: chats,
          createdAt: daysAgo(days, _listings.length * 2),
          unlistedAt: unlistedDays == null ? null : daysAgo(unlistedDays),
          bidCount: bids,
        ),
      );
    }

    listing('Calculus: Early Transcendentals, 9th edition', 's1', AdminSaleKind.priced, 4500, 2, 1);
    listing('Desk lamp with a USB port', 's2', AdminSaleKind.priced, 1200, 1, 2);
    listing('Mini fridge, 3.2 cubic feet', 's3', AdminSaleKind.priced, 6000, 3, 3);
    listing('Graphing calculator, TI-84 Plus', 's4', AdminSaleKind.priced, 4000, 2, 4);
    listing('Organic chemistry model kit', 's3', AdminSaleKind.free, null, 0, 5);
    listing('Twin XL bedding set', 's5', AdminSaleKind.priced, 2500, 1, 6);
    listing('Noise-cancelling headphones', 's6', AdminSaleKind.auction, null, 4, 7, bids: 3);
    listing('Intro to Accounting textbook', 's1', AdminSaleKind.priced, 3000, 0, 9);
    listing('Electric kettle', 's7', AdminSaleKind.priced, 1000, 0, 11, unlistedDays: 3);
    listing('Bike lock', 's8', AdminSaleKind.free, null, 1, 12);
    listing('Standing desk converter', 's9', AdminSaleKind.priced, 5500, 2, 13);
    listing('Sample College hoodie', 'x1', AdminSaleKind.priced, 2000, 0, 2);
    listing('Lab coat, size M', 'x2', AdminSaleKind.free, null, 1, 8);

    void service(
      String name,
      String category,
      Account owner,
      int days, {
      int hours = 0,
      ServiceState state = ServiceState.available,
      String description = '',
      int chats = 0,
      int bookmarks = 0,
      String? reviewNote,
      int? unlistedDays,
      String? priceNote,
      String? openHours,
      String? area,
      String? contactNote,
    }) {
      _services.add(
        _Service(
          id: 'svc-${_services.length + 1}',
          name: name,
          description: description,
          ownerId: owner.id,
          ownerUsername: owner.username,
          collegeId: owner.tenantId,
          categorySlug: _slugOf(category),
          categoryName: category,
          createdAt: daysAgo(days, hours),
          state: state,
          conversations: chats,
          bookmarks: bookmarks,
          reviewNote: reviewNote,
          unlistedAt: unlistedDays == null ? null : daysAgo(unlistedDays),
          priceNote: priceNote,
          hours: openHours,
          area: area,
          contactNote: contactNote,
        ),
      );
    }

    // The three waiting for review come first (svc-1 to svc-3). One left its details empty, so that shows too.
    service(
      'Weekend Bike Repair',
      'Other service',
      simulatedServiceOwners[24],
      0,
      hours: 5,
      state: ServiceState.pendingReview,
      description: 'Flat tyres, brakes and chains fixed on Sundays, outside the dorm.',
      priceNote: r'$10 a flat, $15 for brakes',
      openHours: 'Sundays, 10 AM to 2 PM',
      area: 'Outside the dorm',
      contactNote: 'Message me here first',
    );
    service(
      'Resume Proofreading',
      'Tutoring & lessons',
      simulatedServiceOwners[3],
      2,
      state: ServiceState.pendingReview,
      description: 'One page read and marked up within a day.',
      priceNote: r'$8 a page',
    );
    service(
      'Sample Snack Cart',
      'Food & catering',
      simulatedServiceOwners[25],
      1,
      state: ServiceState.pendingReview,
      description: 'Snacks sold in the Sample College lobby in the evening.',
      openHours: 'Weeknights, 8 PM to 11 PM',
      area: 'The lobby',
    );
    // Then the rest: most are on the Hub, a few were taken down, a few turned down with the reason given.
    for (int i = 0; i < seedServices.length; i++) {
      final (String name, String category) = seedServices[i];
      final bool takenDown = i % 9 == 4;
      final bool turnedDown = i % 13 == 6;
      service(
        name,
        category,
        simulatedServiceOwners[i % 25],
        3 + i * 2,
        hours: i * 5 % 24,
        state: turnedDown ? ServiceState.rejected : (takenDown ? ServiceState.unlisted : ServiceState.available),
        chats: turnedDown ? 0 : (i * 3) % 5,
        bookmarks: turnedDown ? 0 : (i * 7) % 4,
        // One of the sheet's own common reasons (the second, third or fourth of them).
        reviewNote: turnedDown ? turnDownReasons[1 + i % 3] : null,
        unlistedDays: takenDown ? 1 + i % 6 : null,
      );
    }
    for (int i = 0; i < seedSampleServices.length; i++) {
      final (String name, String category) = seedSampleServices[i];
      service(name, category, simulatedServiceOwners[26 + i], 6 + i * 9, chats: i, bookmarks: 1);
    }

    void request(SeedRequest seed, String requester, int days) {
      final (String title, String category, int? cents, RequestState state) = seed;
      final DateTime posted = daysAgo(days, 2 + _requests.length * 3);
      _requests.add(
        _Request(
          id: 'req-${_requests.length + 1}',
          title: title,
          requesterId: requester,
          collegeId: _students.firstWhere((_Student s) => s.id == requester).collegeId,
          categorySlug: _slugOf(category),
          categoryName: category,
          budgetCents: cents,
          state: state,
          claims: state == RequestState.settled ? 1 + days % 3 : (state == RequestState.open ? days % 3 : 0),
          conversations: state == RequestState.expired ? 0 : days % 3,
          // A post stays on the board for two weeks. A closed one left it a day ago; a settled one keeps its date.
          expiresAt: state == RequestState.expired ? daysAgo(1, days) : posted.add(const Duration(days: 14)),
          createdAt: posted,
        ),
      );
    }

    for (int i = 0; i < seedRequests.length; i++) {
      // The posts of a made-up Lander seller each (s1 to s12), a few days apart; the closed ones are older.
      request(seedRequests[i], 's${1 + i % 12}', seedRequests[i].$4 == RequestState.expired ? 16 + i : i % 13);
    }
    for (int i = 0; i < seedSampleRequests.length; i++) {
      request(seedSampleRequests[i], 'x${1 + i}', 2 + i * 3);
    }

    // Three staff invitations, one in each state a developer meets most: the practice staff persona's own, accepted
    // long ago; one still waiting; one whose days ran out. Made-up names at ".edu" example addresses.
    _invites
      ..add(
        _Invite(
          id: 'invite-1',
          collegeId: landerCollegeId,
          name: demoStaff.name!,
          email: demoStaff.email,
          invitedBy: 'lcm.developer',
          createdAt: daysAgo(64),
          expiresAt: daysAgo(57),
          lastSentAt: daysAgo(64),
          sendCount: 1,
          acceptedAt: daysAgo(63),
        ),
      )
      ..add(
        _Invite(
          id: 'invite-2',
          collegeId: sampleCollege.id,
          name: 'Riley Practice',
          email: 'riley.practice@example.edu',
          invitedBy: 'lcm.developer',
          createdAt: daysAgo(12),
          expiresAt: daysAgo(5),
          lastSentAt: daysAgo(12),
          sendCount: 1,
        ),
      )
      ..add(
        _Invite(
          id: 'invite-3',
          collegeId: landerCollegeId,
          name: 'Jordan Example',
          email: 'jordan.example@example.edu',
          invitedBy: 'lcm.developer',
          createdAt: daysAgo(2),
          expiresAt: daysAgo(2).add(const Duration(days: 7)),
          lastSentAt: daysAgo(2),
          sendCount: 1,
        ),
      );

    // Named by its date, not by taking 150 times 24 hours away: a clock change in between would land an hour off.
    _activitySince = DateTime(now.year, now.month, now.day - demoActivityDays);

    // The email service starts in its sandbox with two identities: LCM's own domain, confirmed, and one tester
    // address still waiting for its owner to press the link.
    _identities
      ..add(const EmailIdentity(name: 'lcm.demo.test', isDomain: true, verified: true))
      ..add(const EmailIdentity(name: 'tester@people.demo.test', isDomain: false, verified: false));

    // Matching by meaning: everything it can search has its vector, except a little left for the button to do. The
    // two newest listings and the newest open Looking For post have none yet, and one service's words were changed
    // after its vector was made.
    final Map<MatchingKind, List<String>> searchable = _searchable();
    for (final MatchingKind kind in MatchingKind.values) {
      final List<String> ids = searchable[kind]!;
      final int without = kind == MatchingKind.listings ? 2 : (kind == MatchingKind.requests ? 1 : 0);
      for (int i = without; i < ids.length; i++) {
        _vectors['${kind.name}:${ids[i]}'] = !(kind == MatchingKind.services && i == 0);
      }
    }
  }

  /// What matching can search, by kind: listings on the board, services on the Hub, open Looking For posts. (The
  /// server's rule: anything a student could be shown as an answer.)
  Map<MatchingKind, List<String>> _searchable() => <MatchingKind, List<String>>{
    MatchingKind.listings: <String>[
      for (final _Listing l in _listings)
        if (l.unlistedAt == null) l.id,
    ],
    MatchingKind.services: <String>[
      for (final _Service s in _services)
        if (s.state == ServiceState.available) s.id,
    ],
    MatchingKind.requests: <String>[
      for (final _Request r in _requests)
        if (r.state == RequestState.open) r.id,
    ],
  };

  // ─── Who may ask ────────────────────────────────────────────────────────────────────────────────────────────────

  bool get _isDeveloper => role == AccountRole.developer && tokenHasDeveloperRole;

  bool get _isStaff => _isDeveloper || role == AccountRole.collegeStaff;

  /// Why this call is refused, or null when it may go ahead: first the pretend connection, then the same three
  /// questions the server's gate asks.
  AdminProblem? _refusal({bool staff = false, bool fresh = false, bool public = false}) {
    final Failed? down = _network();
    if (down != null) return AdminProblem(AdminProblemKind.failed, sentenceForFailure(down));
    if (public) return null;
    if (staff) return _isStaff ? null : const AdminProblem(AdminProblemKind.notAllowed, _notAllowedHere);
    if (role != AccountRole.developer) return const AdminProblem(AdminProblemKind.notAllowed, _notAllowedHere);
    if (!tokenHasDeveloperRole) return const AdminProblem(AdminProblemKind.notAllowed, _needsBothKeys);
    if (fresh && signInIsStale) return const AdminProblem(AdminProblemKind.signInAgain, freshSignInSentence);
    return null;
  }

  /// The demo's "Sign in again": from now on the sign-in counts as fresh.
  void noteFreshSignIn() => signInIsStale = false;

  static AdminProblem _no(String sentence) => AdminProblem(AdminProblemKind.notAllowed, sentence);

  static AdminProblem _invalid(String field, String sentence) =>
      AdminProblem(AdminProblemKind.invalid, sentence, field: field);

  void _record(String action, String detail, {String? targetKind, String? targetId, String? college, String? actor}) {
    _log.insert(
      0,
      AuditEntry(
        id: '${_nextId++}',
        at: _clock(),
        actorName: actor ?? username,
        action: action,
        targetKind: targetKind,
        targetId: targetId,
        collegeName: college == null ? null : _collegeName(college),
        detail: detail,
      ),
    );
  }

  String _collegeName(String id) {
    for (final _College c in _colleges) {
      if (c.id == id) return c.name;
    }
    return '';
  }

  @override
  Future<AdminAnswer<AdminAccess>> access() async {
    final AdminProblem? no = _refusal(public: true);
    if (no != null) return AdminRefused<AdminAccess>(no);
    final String? viewing = _isDeveloper ? _viewingCollegeId : null;
    return AdminGot<AdminAccess>(
      AdminAccess(
        role: role,
        tokenHasDeveloperRole: tokenHasDeveloperRole,
        developer: _isDeveloper,
        staff: _isStaff,
        collegeId: collegeId,
        collegeName: _collegeName(collegeId),
        viewingCollegeId: viewing,
        viewingCollegeName: viewing == null ? null : _collegeName(viewing),
      ),
    );
  }

  // ─── AWS ────────────────────────────────────────────────────────────────────────────────────────────────────────

  /// AWS's word for the demo database right now, worked out from when Stop, Start or Snapshot was last pressed.
  String get databaseStatus {
    final DateTime now = _clock();
    final DateTime? started = _startSentAt;
    if (started != null) {
      if (now.difference(started) < demoStartTakes) return 'starting';
      _startSentAt = null; // it is up again
    }
    final DateTime? stopped = _stopSentAt;
    if (stopped != null) {
      // AWS starts a stopped database by itself after seven days, and so does this one (Settings → Demo controls →
      // "Jump ahead 31 days" shows it).
      if (now.difference(stopped) < demoStartsItselfAfter) {
        return now.difference(stopped) < demoStopTakes ? 'stopping' : 'stopped';
      }
      _stopSentAt = null;
    }
    final DateTime? snapshot = _snapshotSentAt;
    if (snapshot != null && now.difference(snapshot) < demoSnapshotTakes) return 'backing-up';
    return 'available';
  }

  bool get _databaseAnswers => const <String>{'available', 'backing-up'}.contains(databaseStatus);

  @override
  Future<AdminAnswer<CloudOverview>> cloudOverview({bool refresh = false}) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<CloudOverview>(no);
    final DateTime now = _clock();
    if (!awsConfigured) {
      return AdminGot<CloudOverview>(CloudOverview(configured: false, stopAllowed: false, fetchedAt: now));
    }
    final bool up = _databaseAnswers;
    return AdminGot<CloudOverview>(
      CloudOverview(
        configured: true,
        stopAllowed: startPassphraseSet,
        fetchedAt: now,
        region: 'us-east-1',
        database: DatabasePower(
          instanceId: demoDatabaseName,
          status: databaseStatus,
          engineVersion: '18.3',
          instanceClass: 'db.t4g.micro',
          allocatedGb: 20,
          // A stopped server reports no readings, as on AWS.
          freeStorageBytes: up ? 18467201024 : null,
          connections: up ? 6 : null,
          latestRestorableTime: now.subtract(const Duration(minutes: 5)),
          backupRetentionDays: 7,
          deletionProtection: true,
        ),
        email: EmailStatus(
          productionAccess: false,
          sendingEnabled: true,
          max24HourSend: 200,
          sentLast24Hours: 14,
          maxSendRate: 1,
          bounceRate: 0.021,
          complaintRate: 0,
          identities: List<EmailIdentity>.unmodifiable(_identities),
        ),
        machine: const MachineHealth(
          instanceId: 'i-demo-machine',
          statusCheckFailed: false,
          cpuCreditBalance: 132.5,
          cpuPercent: 3.4,
        ),
        alarms: <CloudAlarm>[
          const CloudAlarm(name: 'lcm-machine-status-check', state: 'OK'),
          CloudAlarm(
            name: 'lcm-database-connections',
            state: up ? 'OK' : 'INSUFFICIENT_DATA',
            reason: up ? null : 'The database is not reporting while it is $databaseStatus.',
          ),
          const CloudAlarm(
            name: 'lcm-email-bounce-rate',
            state: 'ALARM',
            reason: 'Made up for the demo: the bounce rate went above 2 % for one hour.',
          ),
        ],
        storage: const PhotoStorage(bucket: 'lcm-demo-photos', objects: 128, bytes: 50646221, truncated: false),
        queues: _queues,
      ),
    );
  }

  /// The two job queues, made up: the notification queue calm with nothing in it, the image queue with a few jobs
  /// waiting and one in its dead-letter queue, so the page's warning can be seen.
  List<QueueFigures> get _queues {
    if (!queuesSetUp) {
      return const <QueueFigures>[
        QueueFigures(key: 'notification', configured: false),
        QueueFigures(key: 'image', configured: false),
      ];
    }
    final String? problem = queueProblem;
    // As on the real server: a reading that failed leaves its figures empty. A sentence about the dead-letter queue
    // alone leaves the queue's own figures in place.
    final bool read = problem == null || problem.startsWith(deadLetterProblemLead);
    return <QueueFigures>[
      const QueueFigures(key: 'notification', configured: true, deadLetterConfigured: true, deadLetterWaiting: 0),
      QueueFigures(
        key: 'image',
        configured: true,
        waiting: read ? 3 : 0,
        inFlight: read ? 1 : 0,
        oldestAgeSeconds: read ? 42 : null,
        deadLetterConfigured: true,
        deadLetterWaiting: problem == null ? 1 : null,
        problem: problem,
      ),
    ];
  }

  @override
  Future<AdminAnswer<String>> stopDatabase(String confirm) async {
    final AdminProblem? no = _refusal(fresh: true);
    if (no != null) return AdminRefused<String>(no);
    if (!startPassphraseSet) {
      return AdminRefused<String>(
        _no(
          'Stopping is switched off: no start passphrase is set on the machine (LCM_OPS_START_PASSPHRASE), so LCM '
          'could not start the database again.',
        ),
      );
    }
    if (confirm.trim() != demoDatabaseName) {
      return AdminRefused<String>(_invalid(confirmField, "Type the database server's name exactly to stop it."));
    }
    final String status = databaseStatus;
    if (status != 'available') {
      return AdminRefused<String>(
        _no('The database is "$status" right now. It can be stopped only while it is available.'),
      );
    }
    _record('database.stop', 'Stopped $demoDatabaseName from the dashboard.');
    _stopSentAt = _clock();
    _startSentAt = null;
    databaseMoves.value += 1;
    return const AdminGot<String>('stopping');
  }

  @override
  Future<AdminAnswer<String>> snapshotDatabase() async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<String>(no);
    final String status = databaseStatus;
    if (status != 'available') {
      return AdminRefused<String>(
        AdminProblem(AdminProblemKind.failed, 'AWS refused the snapshot: the database is "$status", not available.'),
      );
    }
    _snapshotSentAt = _clock();
    _record('database.snapshot', 'Started a snapshot of $demoDatabaseName.');
    return const AdminGot<String>('backing-up');
  }

  @override
  Future<AdminProblem?> addTesterEmail(String address) async {
    final AdminProblem? no = _refusal();
    if (no != null) return no;
    final String clean = address.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(clean) || clean.length > 254) {
      return _invalid('address', 'That is not an email address.');
    }
    if (!_identities.any((EmailIdentity i) => i.name == clean)) {
      _identities.add(EmailIdentity(name: clean, isDomain: false, verified: false));
    }
    // The address itself is not written to the log, only where it is.
    _record('email.add_tester', 'Asked SES to verify one address at ${clean.split('@').last}.');
    return null;
  }

  @override
  Future<AdminAnswer<MonthCost>> monthCost({required bool refresh}) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<MonthCost>(no);
    final DateTime now = _clock();
    final MonthCost? held = _cost;
    if (!refresh && held != null && now.difference(held.readAt) < const Duration(hours: 24)) {
      return AdminGot<MonthCost>(held);
    }
    costReadings += 1;
    // Each fresh reading is a few cents higher, so a fresh one can be told from a remembered one.
    final MonthCost read = MonthCost(amountUsd: (3.38 + 0.03 * costReadings).toStringAsFixed(2), readAt: now);
    _cost = read;
    return AdminGot<MonthCost>(read);
  }

  @override
  Future<AdminAnswer<SystemHealth>> health() async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<SystemHealth>(no);
    final bool up = _databaseAnswers;
    const String commit = '4f1c2a9d7b3e8a6c5d0f9e1b2a3c4d5e6f708192';
    return AdminGot<SystemHealth>(
      SystemHealth(
        serverStartedAt: _startedAt.subtract(const Duration(days: 2, hours: 3)),
        deployedCommit: commit,
        latestCommit: commit,
        databaseOk: up,
        databaseMs: up ? 4 : null,
        databaseVersion: up ? '18.3' : null,
        databaseSizeBytes: up ? 23068672 : null,
        migrationVersion: up ? '20261130065632039' : null,
        keycloakOk: true,
        keycloakMs: 41,
        certificateExpiresAt: _clock().add(const Duration(days: 88)),
      ),
    );
  }

  // ─── Matching by meaning ────────────────────────────────────────────────────────────────────────────────────────

  @override
  Future<AdminAnswer<MatchingStatus>> matchingStatus() async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<MatchingStatus>(no);
    final Map<MatchingKind, List<String>> searchable = _searchable();
    return AdminGot<MatchingStatus>(
      MatchingStatus(
        configured: embedderSetUp,
        answering: embedderSetUp && embedderAnswers,
        model: demoEmbeddingModel,
        kinds: <MatchingCount>[
          for (final MatchingKind kind in MatchingKind.values)
            MatchingCount(
              kind: kind,
              current: searchable[kind]!.where((String id) => _vectors['${kind.name}:$id'] == true).length,
              outOfDate: searchable[kind]!.where((String id) => _vectors['${kind.name}:$id'] == false).length,
              missing: searchable[kind]!.where((String id) => !_vectors.containsKey('${kind.name}:$id')).length,
            ),
        ],
      ),
    );
  }

  @override
  Future<AdminAnswer<MatchingFill>> runMatchingFill() async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<MatchingFill>(no);
    if (matchingFillTakes > Duration.zero) await Future<void>.delayed(matchingFillTakes);
    final MatchingFill fill;
    if (!embedderSetUp) {
      fill = const MatchingFill(ran: false, kinds: <MatchingFillLine>[], milliseconds: 0);
    } else {
      final Map<MatchingKind, List<String>> searchable = _searchable();
      final List<MatchingFillLine> lines = <MatchingFillLine>[];
      for (final MatchingKind kind in MatchingKind.values) {
        final List<String> due = <String>[
          for (final String id in searchable[kind]!)
            if (_vectors['${kind.name}:$id'] != true) id,
        ];
        if (embedderAnswers) {
          for (final String id in due) {
            _vectors['${kind.name}:$id'] = true;
          }
        }
        lines.add(
          MatchingFillLine(
            kind: kind,
            checked: searchable[kind]!.length,
            embedded: embedderAnswers ? due.length : 0,
            failed: embedderAnswers ? 0 : due.length,
          ),
        );
      }
      final int made = lines.fold(0, (int sum, MatchingFillLine k) => sum + k.embedded);
      // A made-up time: a fifth of a second to look, and about a quarter of a second a vector.
      fill = MatchingFill(ran: true, kinds: lines, milliseconds: 180 + 240 * made);
    }
    _record('matching.fill', matchingFillLogWords(fill));
    return AdminGot<MatchingFill>(fill);
  }

  // ─── Colleges ───────────────────────────────────────────────────────────────────────────────────────────────────

  List<CollegeRow> _collegeRows() => <CollegeRow>[
    for (final _College c in _colleges)
      CollegeRow(
        id: c.id,
        name: c.name,
        shortName: c.shortName,
        emailDomains: c.emailDomains,
        isDemo: c.isDemo,
        students: _students.where((_Student s) => s.collegeId == c.id).length,
        listings: _allListings.where((_Listing l) => l.collegeId == c.id).length,
        createdAt: c.createdAt,
      ),
  ];

  @override
  Future<AdminAnswer<List<CollegeRow>>> colleges() async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<List<CollegeRow>>(no);
    return AdminGot<List<CollegeRow>>(_collegeRows());
  }

  @override
  Future<AdminAnswer<List<CollegeRow>>> addCollege({
    required String name,
    required String shortName,
    required List<String> emailDomains,
  }) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<List<CollegeRow>>(no);
    AdminRefused<List<CollegeRow>> wrong(String field, String sentence) =>
        AdminRefused<List<CollegeRow>>(_invalid(field, sentence));

    final String cleanName = name.trim();
    if (cleanName.length < 3 || cleanName.length > 80) return wrong('name', 'A college name is 3 to 80 characters.');
    final String cleanShort = shortName.trim().toLowerCase();
    if (!RegExp(r'^[a-z][a-z0-9-]{1,23}$').hasMatch(cleanShort)) {
      return wrong(
        'shortName',
        'A short name is 2 to 24 lower-case letters, digits or hyphens, starting with a letter.',
      );
    }
    final Set<String> domains = <String>{};
    for (final String entry in emailDomains) {
      final String domain = entry.trim().toLowerCase();
      if (domain.isEmpty) continue;
      if (!RegExp(r'^([a-z0-9-]+\.)+edu$').hasMatch(domain)) {
        return wrong('emailDomains', '"$domain" is not a school email ending. It must end in .edu.');
      }
      domains.add(domain);
    }
    if (domains.isEmpty) return wrong('emailDomains', 'Give at least one school email ending, such as yu.edu.');
    if (_colleges.any((_College c) => c.shortName == cleanShort)) {
      return wrong('shortName', 'That short name is taken.');
    }
    for (final _College c in _colleges) {
      for (final String domain in domains) {
        if (c.emailDomains.contains(domain)) return wrong('emailDomains', '$domain already belongs to ${c.name}.');
      }
    }
    final List<String> sorted = domains.toList()..sort();
    final _College added = _College(
      id: 'college-${_nextId++}',
      name: cleanName,
      shortName: cleanShort,
      emailDomains: sorted,
      createdAt: _clock(),
    );
    _colleges.add(added);
    _record(
      'college.add',
      'Added $cleanName for ${sorted.join(', ')}.',
      targetKind: 'college',
      targetId: added.id,
      college: added.id,
    );
    return AdminGot<List<CollegeRow>>(_collegeRows());
  }

  @override
  Future<AdminAnswer<CollegeSummary>> collegeSummary({String? collegeId}) async {
    final AdminProblem? no = _refusal(staff: true);
    if (no != null) return AdminRefused<CollegeSummary>(no);
    // Staff get their own college whatever they ask for; a developer may name any.
    final String id = _isDeveloper ? (collegeId ?? this.collegeId) : this.collegeId;
    if (!_colleges.any((_College c) => c.id == id)) return AdminRefused<CollegeSummary>(_no(_notAllowedHere));
    final List<_Student> students = _students.where((_Student s) => s.collegeId == id).toList();
    final List<_Listing> listings = _allListings.where((_Listing l) => l.collegeId == id).toList();
    final int conversations = listings.fold<int>(0, (int sum, _Listing l) => sum + l.conversations);
    final DateTime today = _today();
    return AdminGot<CollegeSummary>(
      CollegeSummary(
        collegeId: id,
        collegeName: _collegeName(id),
        students: students.length,
        onboarded: students.where((_Student s) => s.onboarded).length,
        closedAccounts: students.where((_Student s) => s.closed).length,
        listingsAvailable: listings.where((_Listing l) => l.unlistedAt == null).length,
        listingsUnlisted: listings.where((_Listing l) => l.unlistedAt != null).length,
        auctionsOpen: listings.where((_Listing l) => l.auctionOpen).length,
        conversations: conversations,
        messages: conversations * _messagesPerChat,
        servicesPending: _allServices
            .where((_Service s) => s.collegeId == id && s.state == ServiceState.pendingReview)
            .length,
        servicesAvailable: _allServices
            .where((_Service s) => s.collegeId == id && s.state == ServiceState.available)
            .length,
        requestsOpen: _allRequests.where((_Request r) => r.collegeId == id && r.state == RequestState.open).length,
        daily: <DailyCount>[
          for (int i = 13; i >= 0; i--) _recentDay(id, DateTime(today.year, today.month, today.day - i), i),
        ],
      ),
    );
  }

  DateTime _today() {
    final DateTime now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  /// One of the last 14 days of [collegeId], [daysAgo] days back: counted from the made-up students and listings.
  DailyCount _recentDay(String collegeId, DateTime day, int daysAgo) {
    bool on(DateTime at) => at.year == day.year && at.month == day.month && at.day == day.day;
    final Iterable<_Listing> listings = _listings.where((_Listing l) => l.collegeId == collegeId);
    final bool anyChats = listings.any((_Listing l) => l.conversations > 0);
    final int posted = listings.where((_Listing l) => on(l.createdAt)).length;
    return DailyCount(
      day: day,
      signUps: _students.where((_Student s) => s.collegeId == collegeId && on(s.createdAt)).length,
      listings: posted,
      // No message has a time here, so a day's messages are worked out from its listings: steady, and the same on
      // every run.
      messages: anyChats ? posted * 4 + (daysAgo * 5) % 7 : 0,
    );
  }

  // ─── All-time activity ──────────────────────────────────────────────────────────────────────────────────────────

  /// A made-up count for one day further back than the last 14: the same on every run, uneven from day to day the
  /// way real days are, quiet on Saturdays and over the summer break, busier at Lander than at the small Sample
  /// College, and about as busy in term as the last 14 days are, so the chart does not seem to fall off at its end.
  /// A college added on the dashboard has none.
  static DailyCount _olderDay(String collegeId, DateTime day) {
    final bool lander = collegeId == landerCollegeId;
    if ((!lander && collegeId != sampleCollegeId) || day.weekday == DateTime.saturday) {
      return DailyCount(day: day, signUps: 0, listings: 0, messages: 0);
    }
    // The day's own number, counted in UTC so a clock change never makes two days share one.
    final int n = DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(2026)).inDays;
    // A number that looks random and is not: the same day always gives the same one.
    int pick(int salt, int below) => ((n * 7919 + salt * 104729) ^ ((n ~/ 3) * 31 + salt)) % below;
    // One of seven small numbers: a few sign-ups and listings a week in term, fewer in July and August.
    const List<int> some = <int>[0, 1, 0, 1, 2, 0, 1];
    const List<int> few = <int>[0, 0, 1, 0, 0, 0, 0];
    final bool busy = lander && day.month != DateTime.july && day.month != DateTime.august;
    final int listings = (busy ? some : few)[pick(1, 7)];
    return DailyCount(
      day: day,
      signUps: (busy ? const <int>[0, 1, 0, 0, 1, 0, 1] : few)[pick(2, 7)],
      listings: listings,
      messages: listings * 4 + pick(3, busy ? 7 : 2),
    );
  }

  /// How many days [later] is after [earlier], both at midnight. Rounded, because a day with a clock change in it
  /// is 23 or 25 hours long.
  static int _daysBetween(DateTime earlier, DateTime later) => (later.difference(earlier).inHours / 24).round();

  /// What [collegeId] counted on [day]: nothing up to the day the chart was last emptied, the 14-day chart's own
  /// numbers for the last 14 days, and a made-up count before that.
  DailyCount _activityDay(String collegeId, DateTime day, DateTime today) {
    final DateTime? emptied = _activityResetDay;
    if (emptied != null && !day.isAfter(emptied)) return DailyCount(day: day, signUps: 0, listings: 0, messages: 0);
    final int daysAgo = _daysBetween(day, today);
    return daysAgo < 14 ? _recentDay(collegeId, day, daysAgo) : _olderDay(collegeId, day);
  }

  @override
  Future<AdminAnswer<LifetimeActivity>> lifetimeActivity({String? collegeId}) async {
    final AdminProblem? no = _refusal(staff: true);
    if (no != null) return AdminRefused<LifetimeActivity>(no);
    // Staff get their own college whatever they ask for; a developer may name one, or none for all of them.
    final String? wanted = _isDeveloper ? collegeId : this.collegeId;
    final List<_College> counted;
    if (wanted == null) {
      counted = _colleges.where((_College c) => !c.isDemo).toList();
    } else {
      final _College? college = _colleges.where((_College c) => c.id == wanted).firstOrNull;
      if (college == null) return AdminRefused<LifetimeActivity>(_no('No such college.'));
      if (college.isDemo) {
        return AdminRefused<LifetimeActivity>(
          _no('The test data college is not counted: its posts are dated years back on purpose.'),
        );
      }
      counted = <_College>[college];
    }
    final DateTime today = _today();
    final DateTime first = DateTime(_activitySince.year, _activitySince.month, _activitySince.day);
    final List<DailyCount> days = <DailyCount>[];
    // The day is named by its date (not by adding 24 hours), so a clock change in between never skips or repeats one.
    for (DateTime day = first; !day.isAfter(today); day = DateTime(day.year, day.month, day.day + 1)) {
      int signUps = 0;
      int listings = 0;
      int messages = 0;
      for (final _College c in counted) {
        final DailyCount one = _activityDay(c.id, day, today);
        signUps += one.signUps;
        listings += one.listings;
        messages += one.messages;
      }
      days.add(DailyCount(day: day, signUps: signUps, listings: listings, messages: messages));
    }
    return AdminGot<LifetimeActivity>(
      LifetimeActivity(
        collegeId: wanted,
        collegeName: wanted == null ? null : _collegeName(wanted),
        countingSince: first,
        days: days,
        signUps: days.fold<int>(0, (int sum, DailyCount d) => sum + d.signUps),
        listings: days.fold<int>(0, (int sum, DailyCount d) => sum + d.listings),
        messages: days.fold<int>(0, (int sum, DailyCount d) => sum + d.messages),
      ),
    );
  }

  @override
  Future<AdminProblem?> resetLifetimeActivity(String confirm) async {
    final AdminProblem? no = _refusal(fresh: true);
    if (no != null) return no;
    if (confirm.trim().toLowerCase() != resetActivityWord) {
      return _invalid(confirmField, 'Type "$resetActivityWord" to empty the lifetime chart.');
    }
    final DateTime today = _today();
    final DateTime first = DateTime(_activitySince.year, _activitySince.month, _activitySince.day);
    // The server keeps one saved line per college for each finished day; that many go.
    final int saved = _daysBetween(first, today) * _colleges.where((_College c) => !c.isDemo).length;
    _activitySince = _clock();
    _activityResetDay = today;
    _record(
      'activity.reset',
      'Reset the lifetime activity chart: removed $saved saved days; counting starts again now.',
    );
    return null;
  }

  static const int _messagesPerChat = 6;

  // ─── Students ───────────────────────────────────────────────────────────────────────────────────────────────────

  StudentRow _studentRow(_Student s) => StudentRow(
    id: s.id,
    username: s.username,
    email: s.email,
    collegeId: s.collegeId,
    collegeName: _collegeName(s.collegeId),
    role: s.role,
    onboarded: s.onboarded,
    closed: s.closed,
    seed: s.seed,
    listings: _allListings.where((_Listing l) => l.sellerId == s.id).length,
    createdAt: s.createdAt,
  );

  _Student? _student(String id) {
    for (final _Student s in _students) {
      if (s.id == id) return s;
    }
    return null;
  }

  @override
  Future<AdminAnswer<AdminList<StudentRow>>> findStudents({String? query, String? collegeId}) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<AdminList<StudentRow>>(no);
    final String words = (query ?? '').trim().toLowerCase();
    final List<_Student> found =
        _students
            .where((_Student s) => collegeId == null || s.collegeId == collegeId)
            .where(
              (_Student s) =>
                  words.isEmpty || s.username.toLowerCase().contains(words) || s.email.toLowerCase().contains(words),
            )
            .toList()
          ..sort((_Student a, _Student b) => b.createdAt.compareTo(a.createdAt));
    return AdminGot<AdminList<StudentRow>>(
      AdminList<StudentRow>(<StudentRow>[
        for (final _Student s in found.take(adminListCap)) _studentRow(s),
      ], matching: found.length),
    );
  }

  @override
  Future<AdminProblem?> setStudentRole(String studentId, AccountRole role) async {
    final AdminProblem? no = _refusal(fresh: true);
    if (no != null) return no;
    if (studentId == meId) return _no('Nobody changes their own role.');
    // College staff join only by invitation (2026-12-20), so this door is shut both ways, as on the server.
    if (role == AccountRole.collegeStaff) return _no(staffJoinByInvitationWords);
    final _Student? student = _student(studentId);
    if (student == null) return _no('No such student.');
    if (student.seed) return _no('That is a made-up demo seller, not a person.');
    if (student.role == AccountRole.collegeStaff) return _no('A staff account is closed, not changed.');
    if (student.role == role) return null;
    if (student.role == AccountRole.developer &&
        _students.where((_Student s) => s.role == AccountRole.developer).length <= 1) {
      return _no('LCM must keep at least one developer.');
    }
    final AccountRole before = student.role;
    student.role = role;
    _record(
      'student.role',
      'Changed ${student.username} from ${before.label.toLowerCase()} to ${role.label.toLowerCase()}.',
      targetKind: 'student',
      targetId: student.id,
      college: student.collegeId,
    );
    return null;
  }

  @override
  Future<AdminProblem?> setStudentClosed(String studentId, {required bool closed}) async {
    final AdminProblem? no = _refusal();
    if (no != null) return no;
    if (studentId == meId) return _no('Nobody closes their own account here.');
    final _Student? student = _student(studentId);
    if (student == null) return _no('No such student.');
    if (student.closed == closed) return null;
    student.closed = closed;
    _record(
      closed ? 'student.close' : 'student.reopen',
      '${closed ? 'Closed' : 'Reopened'} the account of ${student.username}.',
      targetKind: 'student',
      targetId: student.id,
      college: student.collegeId,
    );
    // Closing it cancels their open auctions; reopening it brings none of them back.
    if (closed) {
      for (final _Listing l in _allListings) {
        if (l.sellerId == student.id && l.auctionOpen) _cancelAuction(l, _sellerAccountClosed, sellerReads: false);
      }
    }
    return null;
  }

  /// What deleting [student] removes. The preview and the delete both use this, so they can never disagree.
  List<PurgeCount> _studentCounts(_Student student) {
    final List<_Listing> own = _allListings.where((_Listing l) => l.sellerId == student.id).toList();
    final List<_Request> requests = _allRequests.where((_Request r) => r.requesterId == student.id).toList();
    final List<_Service> services = _allServices.where((_Service s) => s.ownerId == student.id).toList();
    // The chats about an invented Looking For post are not counted, and its claims are not either.
    final Iterable<_Request> real = requests.where((_Request r) => r.portId != null);
    final int claims = real.fold<int>(0, (int sum, _Request r) => sum + r.claims);
    final int chats = own.fold<int>(0, (int sum, _Listing l) => sum + l.conversations) +
        services.fold<int>(0, (int sum, _Service s) => sum + s.conversations) +
        real.fold<int>(0, (int sum, _Request r) => sum + r.conversations);
    return <PurgeCount>[
      if (own.isNotEmpty) PurgeCount('listing views', own.length * 4),
      if (own.isNotEmpty) PurgeCount('listings', own.length),
      if (services.isNotEmpty) PurgeCount('services', services.length),
      if (chats > 0) PurgeCount('messages', chats * _messagesPerChat),
      if (chats > 0) PurgeCount('conversations', chats),
      if (claims > 0) PurgeCount('bounty claims', claims),
      if (requests.isNotEmpty) PurgeCount('requests', requests.length),
      if (!student.seed) const PurgeCount('notification settings', 1),
      const PurgeCount('students', 1),
    ];
  }

  AdminProblem? _cannotDelete(String studentId, _Student? student) {
    if (studentId == meId) return _no('Nobody deletes their own account here.');
    if (student == null) return _no('No such student.');
    if (_bidders.contains(studentId)) {
      return _no(
        "This student has bid on another student's auction. Deleting them would rewrite that auction, so close the "
        'account instead.',
      );
    }
    if (_allListings.any((_Listing l) => l.sellerId == studentId && l.auctionOpen && l.hasBids)) {
      return _no(studentHasOpenAuctionWords);
    }
    return null;
  }

  @override
  Future<AdminAnswer<PurgeReport>> previewDeleteStudent(String studentId) async {
    final AdminProblem? no = _refusal() ?? _cannotDelete(studentId, _student(studentId));
    if (no != null) return AdminRefused<PurgeReport>(no);
    return AdminGot<PurgeReport>(PurgeReport(counts: _studentCounts(_student(studentId)!), preview: true));
  }

  @override
  Future<AdminAnswer<PurgeReport>> deleteStudent(String studentId, String confirm) async {
    final _Student? student = _student(studentId);
    final AdminProblem? no = _refusal(fresh: true) ?? _cannotDelete(studentId, student);
    if (no != null) return AdminRefused<PurgeReport>(no);
    if (confirm.trim() != student!.username) {
      return AdminRefused<PurgeReport>(_invalid(confirmField, "Type the student's username exactly to delete them."));
    }
    final List<PurgeCount> counts = _studentCounts(student);
    final int rows = counts.fold<int>(0, (int sum, PurgeCount c) => sum + c.rows);
    // The student's real posts, for one who can sign in to the practice copy, go through the port. Named as the one who
    // deletes them, the student is told nothing of it: on the server their bell goes with the account.
    final List<(StudentPostKind, String?)> own = <(StudentPostKind, String?)>[
      for (final _Listing l in _allListings)
        if (l.sellerId == student.id) (StudentPostKind.listing, l.portId),
      for (final _Service s in _allServices)
        if (s.ownerId == student.id) (StudentPostKind.service, s.portId),
      for (final _Request r in _allRequests)
        if (r.requesterId == student.id) (StudentPostKind.request, r.portId),
    ];
    for (final (StudentPostKind kind, String? id) in own) {
      if (id != null) postsPort!.delete(kind, id, byId: student.id);
    }
    _listings.removeWhere((_Listing l) => l.sellerId == student.id);
    _requests.removeWhere((_Request r) => r.requesterId == student.id);
    _students.remove(student);
    _deletedStudents.add(student.id);
    _record(
      'student.delete',
      'Deleted ${student.username} and $rows rows of theirs.',
      targetKind: 'student',
      targetId: student.id,
      college: student.collegeId,
    );
    // A made-up seller has no sign-in, so nothing is said about one.
    if (student.seed) return AdminGot<PurgeReport>(PurgeReport(counts: counts, preview: false));
    if (failNextLoginRemoval) {
      failNextLoginRemoval = false;
      return AdminGot<PurgeReport>(
        PurgeReport(
          counts: counts,
          preview: false,
          loginRemoved: false,
          note:
              'Their LCM records are gone, but the sign-in was not removed: Keycloak did not answer. Remove it from '
              'the Sign-ins list.',
        ),
      );
    }
    _logins.removeWhere((_Login l) => l.id == 'kc-${student.id}');
    return AdminGot<PurgeReport>(PurgeReport(counts: counts, preview: false, loginRemoved: true));
  }

  // ─── Listings ───────────────────────────────────────────────────────────────────────────────────────────────────

  ListingRow _listingRow(_Listing l) => ListingRow(
    id: l.id,
    title: l.title,
    collegeId: l.collegeId,
    collegeName: _collegeName(l.collegeId),
    sellerId: l.sellerId,
    sellerUsername: l.sellerUsername ?? _student(l.sellerId)?.username ?? '',
    listed: l.unlistedAt == null,
    sale: l.sale,
    priceCents: l.priceCents,
    conversations: l.conversations,
    unlistedAt: l.unlistedAt,
    createdAt: l.createdAt,
    auctionOpen: l.auctionOpen,
    bidCount: l.bidCount,
  );

  _Listing? _listing(String id) {
    for (final _Listing l in _allListings) {
      if (l.id == id) return l;
    }
    return null;
  }

  @override
  Future<AdminAnswer<AdminList<ListingRow>>> findListings({String? query, String? collegeId, bool? listed}) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<AdminList<ListingRow>>(no);
    final String words = (query ?? '').trim().toLowerCase();
    final List<_Listing> found =
        _allListings
            .where((_Listing l) => collegeId == null || l.collegeId == collegeId)
            .where((_Listing l) => listed == null || (l.unlistedAt == null) == listed)
            .where((_Listing l) => words.isEmpty || l.title.toLowerCase().contains(words))
            .toList()
          ..sort((_Listing a, _Listing b) => b.createdAt.compareTo(a.createdAt));
    return AdminGot<AdminList<ListingRow>>(
      AdminList<ListingRow>(<ListingRow>[
        for (final _Listing l in found.take(adminListCap)) _listingRow(l),
      ], matching: found.length),
    );
  }

  @override
  Future<AdminProblem?> setListingListed(String listingId, {required bool listed, String? reason}) async {
    final AdminProblem? no = _refusal();
    if (no != null) return no;
    final _Listing? listing = _listing(listingId);
    if (listing == null) return _no('No such listing.');
    if ((listing.unlistedAt == null) == listed) return null;
    if (listed && listing.sale == AdminSaleKind.auction) return _no(_unlistedAuctionStays);
    // Everyone who bid has to be told, and only "Cancel auction" tells them.
    if (!listed && listing.auctionOpen && listing.hasBids) return _no(auctionHasBidsDashboardWords);
    final String note = _tidy(reason);
    final AdminProblem? unsaid = listed ? null : _reasonProblem(reason, StudentPostKind.listing);
    if (unsaid != null) return unsaid;
    final String? own = listing.portId;
    if (own == null) {
      listing.unlistedAt = listed ? null : _clock();
    } else if (listed) {
      postsPort!.putBack(StudentPostKind.listing, own);
    } else {
      postsPort!.takeDown(StudentPostKind.listing, own, byId: meId, reason: note);
    }
    _record(
      listed ? 'listing.restore' : 'listing.unlist',
      '${listed ? 'Restored' : 'Unlisted'} "${listing.title}".${listed ? '' : ' Reason: $note'}',
      targetKind: 'listing',
      targetId: listing.id,
      college: listing.collegeId,
    );
    return null;
  }

  /// The server's sentences, word for word.
  static const String _sellerAccountClosed = "The seller's account was closed.";
  static const String _unlistedAuctionStays = unlistedAuctionStaysWords;

  /// A reason as the server measures it: its ends cut, each run of spaces made one.
  static String _tidy(String? reason) => (reason ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');

  static bool _reasonFits(String note) => note.length >= reviewReasonMin && note.length <= reviewReasonMax;

  /// Why the server would refuse this [reason] for taking a student's post away ([deleted], or only taken down or
  /// closed), or null. None at all is what a dashboard page from before LCM asked for one sends.
  static AdminProblem? _reasonProblem(String? reason, StudentPostKind kind, {bool deleted = false}) {
    if (reason == null) {
      return _invalid(reasonField, 'LCM now asks for a reason here. Reload the dashboard and try again.');
    }
    return _reasonFits(_tidy(reason)) ? null : _invalid(reasonField, postReasonRule(kind, deleted: deleted));
  }

  /// Takes [listing] off the board for good and writes the activity log's line, as the server does. [sellerReads]:
  /// its seller's notice holds the [reason] too. Its bidders are never shown it.
  void _cancelAuction(_Listing listing, String reason, {required bool sellerReads}) {
    listing.unlistedAt = _clock();
    if (listing.portId case final String own) postsPort!.cancelAuction(own, sellerReason: sellerReads ? reason : null);
    final int bids = listing.bidCount ?? 0;
    _record(
      'auction.cancel',
      'Canceled the auction "${listing.title}" with $bids ${bids == 1 ? 'bid' : 'bids'}. Reason: $reason',
      targetKind: 'listing',
      targetId: listing.id,
      college: listing.collegeId,
    );
  }

  @override
  Future<AdminProblem?> cancelAuction(String listingId, String reason, {required bool sellerReadsReason}) async {
    final AdminProblem? no = _refusal();
    if (no != null) return no;
    final String note = _tidy(reason);
    if (!_reasonFits(note)) {
      return _invalid(
        reasonField,
        'Say in $reviewReasonMin to $reviewReasonMax characters why the auction is canceled. '
        '${sellerReadsReason ? 'Its seller will read it; bidders are not shown it.' : 'Students are not shown it.'}',
      );
    }
    final _Listing? listing = _listing(listingId);
    if (listing == null) return _no(_notAllowedHere);
    if (listing.sale != AdminSaleKind.auction) return _no('This listing is not an auction.');
    if (!listing.auctionOpen) return _no('This auction has already ended.');
    _cancelAuction(listing, note, sellerReads: sellerReadsReason);
    return null;
  }

  List<PurgeCount> _listingCounts(_Listing l) => <PurgeCount>[
    if (l.conversations > 0) PurgeCount('messages', l.conversations * _messagesPerChat),
    if (l.conversations > 0) PurgeCount('conversations', l.conversations),
    const PurgeCount('listing views', 4),
    const PurgeCount('listings', 1),
  ];

  @override
  Future<AdminAnswer<PurgeReport>> previewDeleteListing(String listingId) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<PurgeReport>(no);
    final _Listing? listing = _listing(listingId);
    if (listing == null) return AdminRefused<PurgeReport>(_no('No such listing.'));
    if (listing.auctionOpen && listing.hasBids) return AdminRefused<PurgeReport>(_no(openAuctionHasBidsWords));
    return AdminGot<PurgeReport>(PurgeReport(counts: _listingCounts(listing), preview: true));
  }

  @override
  Future<AdminAnswer<PurgeReport>> deleteListing(String listingId, String confirm, {String? reason}) async {
    final AdminProblem? no = _refusal(fresh: true);
    if (no != null) return AdminRefused<PurgeReport>(no);
    final _Listing? listing = _listing(listingId);
    if (listing == null) return AdminRefused<PurgeReport>(_no('No such listing.'));
    if (listing.auctionOpen && listing.hasBids) return AdminRefused<PurgeReport>(_no(openAuctionHasBidsWords));
    if (confirm.trim() != listing.title) {
      return AdminRefused<PurgeReport>(_invalid(confirmField, "Type the listing's title exactly to delete it."));
    }
    final AdminProblem? unsaid = _reasonProblem(reason, StudentPostKind.listing, deleted: true);
    if (unsaid != null) return AdminRefused<PurgeReport>(unsaid);
    final String note = _tidy(reason);
    final List<PurgeCount> counts = _listingCounts(listing);
    _listings.remove(listing);
    if (listing.portId case final String own) {
      postsPort!.delete(StudentPostKind.listing, own, byId: meId, reason: note);
    }
    _record(
      'listing.delete',
      'Deleted "${listing.title}" for good. Reason: $note',
      targetKind: 'listing',
      targetId: listing.id,
      college: listing.collegeId,
    );
    return AdminGot<PurgeReport>(PurgeReport(counts: counts, preview: false));
  }

  // ─── Services ───────────────────────────────────────────────────────────────────────────────────────────────────

  /// A name as its category's slug, the server's way: "Tutoring & lessons" is "tutoring-lessons".
  static String _slugOf(String name) =>
      name.toLowerCase().replaceAll(RegExp(r'[^0-9a-z]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');

  /// A category's name as it is now (it may have been renamed on the Categories page), or [fallback] when the
  /// category list was not handed in.
  String _categoryNow(String slug, String fallback) => categoryPort?.bySlug(slug)?.name ?? fallback;

  ServiceRow _serviceRow(_Service s) => ServiceRow(
    id: s.id,
    name: s.name,
    collegeId: s.collegeId,
    collegeName: _collegeName(s.collegeId),
    ownerId: s.ownerId,
    ownerUsername: s.ownerUsername,
    categoryName: _categoryNow(s.categorySlug, s.categoryName),
    state: s.state,
    conversations: s.conversations,
    reviewNote: s.reviewNote,
    unlistedAt: s.unlistedAt,
    createdAt: s.createdAt,
  );

  _Service? _service(String id) {
    for (final _Service s in _allServices) {
      if (s.id == id) return s;
    }
    return null;
  }

  @override
  Future<AdminAnswer<AdminList<ServiceRow>>> findServices({
    String? query,
    String? collegeId,
    ServiceState? state,
  }) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<AdminList<ServiceRow>>(no);
    final String words = (query ?? '').trim().toLowerCase();
    final List<_Service> found =
        _allServices
            .where((_Service s) => collegeId == null || s.collegeId == collegeId)
            .where((_Service s) => state == null || s.state == state)
            .where((_Service s) => words.isEmpty || s.name.toLowerCase().contains(words))
            .toList()
          ..sort((_Service a, _Service b) => b.createdAt.compareTo(a.createdAt));
    return AdminGot<AdminList<ServiceRow>>(
      AdminList<ServiceRow>(<ServiceRow>[
        for (final _Service s in found.take(adminListCap)) _serviceRow(s),
      ], matching: found.length),
    );
  }

  @override
  Future<AdminProblem?> setServiceListed(String serviceId, {required bool listed, String? reason}) async {
    final AdminProblem? no = _refusal();
    if (no != null) return no;
    final _Service? service = _service(serviceId);
    if (service == null) return _no('No such service.');
    final ServiceState from = listed ? ServiceState.unlisted : ServiceState.available;
    final ServiceState to = listed ? ServiceState.available : ServiceState.unlisted;
    if (service.state == to) return null;
    if (service.state != from) {
      return _no(
        service.state == ServiceState.rejected
            ? 'Only an approved service can be taken down or put back; this one is turned down.'
            : 'Only an approved service can be taken down or put back; this one is waiting for review.',
      );
    }
    final String note = _tidy(reason);
    final AdminProblem? unsaid = listed ? null : _reasonProblem(reason, StudentPostKind.service);
    if (unsaid != null) return unsaid;
    service
      ..state = to
      ..unlistedAt = listed ? null : _clock();
    if (service.portId case final String own) {
      listed
          ? postsPort!.putBack(StudentPostKind.service, own)
          : postsPort!.takeDown(StudentPostKind.service, own, byId: meId, reason: note);
    }
    _record(
      listed ? 'service.restore' : 'service.unlist',
      '${listed ? 'Restored' : 'Took down'} "${service.name}".${listed ? '' : ' Reason: $note'}',
      targetKind: 'service',
      targetId: service.id,
      college: service.collegeId,
    );
    return null;
  }

  List<PurgeCount> _serviceCounts(_Service s) => <PurgeCount>[
    if (s.conversations > 0) PurgeCount('messages', s.conversations * _messagesPerChat),
    if (s.conversations > 0) PurgeCount('conversations', s.conversations),
    if (s.bookmarks > 0) PurgeCount('bookmarks', s.bookmarks),
    if (s.ratings > 0) PurgeCount('ratings', s.ratings),
    const PurgeCount('services', 1),
  ];

  @override
  Future<AdminAnswer<PurgeReport>> previewDeleteService(String serviceId) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<PurgeReport>(no);
    final _Service? service = _service(serviceId);
    if (service == null) return AdminRefused<PurgeReport>(_no('No such service.'));
    return AdminGot<PurgeReport>(PurgeReport(counts: _serviceCounts(service), preview: true));
  }

  @override
  Future<AdminAnswer<PurgeReport>> deleteService(String serviceId, String confirm, {String? reason}) async {
    final AdminProblem? no = _refusal(fresh: true);
    if (no != null) return AdminRefused<PurgeReport>(no);
    final _Service? service = _service(serviceId);
    if (service == null) return AdminRefused<PurgeReport>(_no('No such service.'));
    if (confirm.trim() != service.name) {
      return AdminRefused<PurgeReport>(_invalid(confirmField, "Type the service's name exactly to delete it."));
    }
    final AdminProblem? unsaid = _reasonProblem(reason, StudentPostKind.service, deleted: true);
    if (unsaid != null) return AdminRefused<PurgeReport>(unsaid);
    final String note = _tidy(reason);
    final List<PurgeCount> counts = _serviceCounts(service);
    _services.remove(service);
    if (service.portId case final String own) {
      postsPort!.delete(StudentPostKind.service, own, byId: meId, reason: note);
    }
    _record(
      'service.delete',
      'Deleted "${service.name}" for good. Reason: $note',
      targetKind: 'service',
      targetId: service.id,
      college: service.collegeId,
    );
    return AdminGot<PurgeReport>(PurgeReport(counts: counts, preview: false));
  }

  // ─── Looking For posts ──────────────────────────────────────────────────────────────────────────────────────────

  RequestRow _requestRow(_Request r) => RequestRow(
    id: r.id,
    title: r.title,
    collegeId: r.collegeId,
    collegeName: _collegeName(r.collegeId),
    requesterId: r.requesterId,
    requesterUsername: r.requesterUsername ?? _student(r.requesterId)?.username ?? '',
    categoryName: _categoryNow(r.categorySlug, r.categoryName),
    state: r.state,
    budgetCents: r.budgetCents,
    claims: r.claims,
    conversations: r.conversations,
    expiresAt: r.expiresAt,
    createdAt: r.createdAt,
  );

  _Request? _request(String id) {
    for (final _Request r in _allRequests) {
      if (r.id == id) return r;
    }
    return null;
  }

  @override
  Future<AdminAnswer<AdminList<RequestRow>>> findRequests({
    String? query,
    String? collegeId,
    RequestState? state,
  }) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<AdminList<RequestRow>>(no);
    final String words = (query ?? '').trim().toLowerCase();
    final List<_Request> found =
        _allRequests
            .where((_Request r) => collegeId == null || r.collegeId == collegeId)
            .where((_Request r) => state == null || r.state == state)
            .where((_Request r) => words.isEmpty || r.title.toLowerCase().contains(words))
            .toList()
          ..sort((_Request a, _Request b) => b.createdAt.compareTo(a.createdAt));
    return AdminGot<AdminList<RequestRow>>(
      AdminList<RequestRow>(<RequestRow>[
        for (final _Request r in found.take(adminListCap)) _requestRow(r),
      ], matching: found.length),
    );
  }

  @override
  Future<AdminProblem?> closeRequest(String requestId, {String? reason}) async {
    final AdminProblem? no = _refusal();
    if (no != null) return no;
    final _Request? post = _request(requestId);
    if (post == null) return _no('No such request.');
    if (post.state != RequestState.open) return _no('Only an open request can be closed.');
    final AdminProblem? unsaid = _reasonProblem(reason, StudentPostKind.request);
    if (unsaid != null) return unsaid;
    final String note = _tidy(reason);
    post
      ..state = RequestState.expired
      ..expiresAt = _clock();
    if (post.portId case final String own) {
      postsPort!.takeDown(StudentPostKind.request, own, byId: meId, reason: note);
    }
    _record(
      'request.close',
      'Closed the request "${post.title}". Reason: $note',
      targetKind: 'looking_for',
      targetId: post.id,
      college: post.collegeId,
    );
    return null;
  }

  List<PurgeCount> _requestCounts(_Request r) => <PurgeCount>[
    if (r.claims > 0) PurgeCount('bounty claims', r.claims),
    if (r.conversations > 0) PurgeCount('messages', r.conversations * _messagesPerChat),
    if (r.conversations > 0) PurgeCount('conversations', r.conversations),
    const PurgeCount('requests', 1),
  ];

  @override
  Future<AdminAnswer<PurgeReport>> previewDeleteRequest(String requestId) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<PurgeReport>(no);
    final _Request? post = _request(requestId);
    if (post == null) return AdminRefused<PurgeReport>(_no('No such request.'));
    return AdminGot<PurgeReport>(PurgeReport(counts: _requestCounts(post), preview: true));
  }

  @override
  Future<AdminAnswer<PurgeReport>> deleteRequest(String requestId, String confirm, {String? reason}) async {
    final AdminProblem? no = _refusal(fresh: true);
    if (no != null) return AdminRefused<PurgeReport>(no);
    final _Request? post = _request(requestId);
    if (post == null) return AdminRefused<PurgeReport>(_no('No such request.'));
    if (confirm.trim() != post.title) {
      return AdminRefused<PurgeReport>(_invalid(confirmField, "Type the request's title exactly to delete it."));
    }
    final AdminProblem? unsaid = _reasonProblem(reason, StudentPostKind.request, deleted: true);
    if (unsaid != null) return AdminRefused<PurgeReport>(unsaid);
    final String note = _tidy(reason);
    final List<PurgeCount> counts = _requestCounts(post);
    _requests.remove(post);
    if (post.portId case final String own) {
      postsPort!.delete(StudentPostKind.request, own, byId: meId, reason: note);
    }
    _record(
      'request.delete',
      'Deleted the request "${post.title}" for good. Reason: $note',
      targetKind: 'looking_for',
      targetId: post.id,
      college: post.collegeId,
    );
    return AdminGot<PurgeReport>(PurgeReport(counts: counts, preview: false));
  }

  // ─── The service review queue ───────────────────────────────────────────────────────────────────────────────────

  @override
  Future<AdminAnswer<AdminList<ReviewService>>> reviewQueue({String? collegeId}) async {
    final AdminProblem? no = _refusal(staff: true);
    if (no != null) return AdminRefused<AdminList<ReviewService>>(no);
    // Staff see their own college; a developer sees every college, or the one named.
    final String? only = _isDeveloper ? collegeId : this.collegeId;
    final List<_Service> waiting = <_Service>[
      for (final _Service s in _services)
        if (s.state == ServiceState.pendingReview && (only == null || s.collegeId == only)) s,
    ];
    return AdminGot<AdminList<ReviewService>>(
      AdminList<ReviewService>(<ReviewService>[
        for (final _Service s in waiting.take(adminListCap))
          ReviewService(
            id: s.id,
            name: s.name,
            description: s.description,
            ownerUsername: s.ownerUsername,
            collegeId: s.collegeId,
            collegeName: _collegeName(s.collegeId),
            categoryName: _categoryNow(s.categorySlug, s.categoryName),
            createdAt: s.createdAt,
            priceNote: s.priceNote,
            hours: s.hours,
            area: s.area,
            contactNote: s.contactNote,
          ),
      ], matching: waiting.length),
    );
  }

  @override
  Future<AdminProblem?> decideService(String serviceId, {required bool approve, String? reason}) async {
    final AdminProblem? no = _refusal(staff: true);
    if (no != null) return no;
    final _Service? service = _service(serviceId);
    if (service == null || (!_isDeveloper && service.collegeId != collegeId)) return _no(_notAllowedHere);
    // Decided already (by someone else, a moment ago): the server says so.
    if (service.state != ServiceState.pendingReview) return _no('This service was already reviewed.');
    String? note;
    if (!approve) {
      // The reason is tidied the server's way before it is measured: its ends cut, each run of spaces made one.
      note = (reason ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
      if (note.length < reviewReasonMin || note.length > reviewReasonMax) {
        return _invalid(
          reasonField,
          'Say in $reviewReasonMin to $reviewReasonMax characters why the service is turned down. Its owner will '
          'read it.',
        );
      }
    }
    service
      ..state = approve ? ServiceState.available : ServiceState.rejected
      ..reviewNote = note;
    _record(
      approve ? 'service.approve' : 'service.reject',
      approve ? 'Approved "${service.name}".' : 'Turned down "${service.name}": $note',
      targetKind: 'service',
      targetId: service.id,
      college: service.collegeId,
    );
    return null;
  }

  // ─── Ratings ────────────────────────────────────────────────────────────────────────────────────────────────────

  static const AdminProblem _noRatingsList = AdminProblem(
    AdminProblemKind.failed,
    'The practice ratings are not connected here.',
  );

  /// The server's sentences, word for word.
  static const String _noSuchRating = 'No such rating.';

  AdminProblem? _ratingsRefusal() => _refusal(staff: true) ?? (ratingsPort == null ? _noRatingsList : null);

  /// The rating [id], when this person may act on it (staff only in their own college), or null.
  RatingRow? _rating(String id) {
    for (final RatingRow r in ratingsPort!.rows()) {
      if (r.id == id) return (_isDeveloper || r.collegeId == collegeId) ? r : null;
    }
    return null;
  }

  /// What a rating is about, for the log: the service by name or the student by username, never the text.
  static String _ratingTarget(RatingRow r) =>
      r.aboutService ? 'the service "${r.serviceName}"' : 'the student ${r.ratedUsername ?? ''}';

  @override
  Future<AdminAnswer<AdminList<RatingRow>>> findRatings({
    String? collegeId,
    RatingFilter filter = RatingFilter.all,
    int offset = 0,
  }) async {
    final AdminProblem? no = _ratingsRefusal();
    if (no != null) return AdminRefused<AdminList<RatingRow>>(no);
    // Staff see their own college; a developer sees every college, or the one named.
    final String? only = _isDeveloper ? collegeId : this.collegeId;
    final List<RatingRow> found = <RatingRow>[
      for (final RatingRow r in ratingsPort!.rows())
        if ((only == null || r.collegeId == only) &&
            switch (filter) {
              RatingFilter.all => true,
              RatingFilter.reported => r.state == RatingState.reported,
              RatingFilter.removed => r.state == RatingState.removed,
            })
          r,
    ]
      // Open reports first, then the newest.
      ..sort((RatingRow a, RatingRow b) {
        final bool x = a.state == RatingState.reported;
        final bool y = b.state == RatingState.reported;
        if (x != y) return x ? -1 : 1;
        return b.createdAt.compareTo(a.createdAt);
      });
    return AdminGot<AdminList<RatingRow>>(
      AdminList<RatingRow>(found.skip(offset < 0 ? 0 : offset).take(adminListCap).toList(), matching: found.length),
    );
  }

  @override
  Future<AdminProblem?> removeRating(String ratingId, String reason) async {
    final AdminProblem? no = _ratingsRefusal();
    if (no != null) return no;
    final RatingRow? r = _rating(ratingId);
    if (r == null) return _no(_noSuchRating);
    if (r.state == RatingState.removed) return _no('This rating was already removed.');
    // Tidied the server's way before it is measured: its ends cut, each run of spaces made one.
    final String note = reason.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (note.length < reviewReasonMin || note.length > reviewReasonMax) {
      return _invalid(
        reasonField,
        'Say in $reviewReasonMin to $reviewReasonMax characters why the rating is removed. Its writer will be told '
        'it was removed.',
      );
    }
    ratingsPort!.remove(r.id, reason: note, byUsername: username);
    _record(
      'rating.remove',
      'Removed a ${r.stars}-star rating of ${_ratingTarget(r)}: $note',
      targetKind: 'rating',
      targetId: r.id,
      college: r.collegeId,
    );
    return null;
  }

  @override
  Future<AdminProblem?> restoreRating(String ratingId) async {
    final AdminProblem? no = _ratingsRefusal();
    if (no != null) return no;
    final RatingRow? r = _rating(ratingId);
    if (r == null) return _no(_noSuchRating);
    if (r.state != RatingState.removed) return _no('This rating is not removed.');
    ratingsPort!.restore(r.id);
    _record(
      'rating.restore',
      'Restored a ${r.stars}-star rating of ${_ratingTarget(r)}.',
      targetKind: 'rating',
      targetId: r.id,
      college: r.collegeId,
    );
    return null;
  }

  @override
  Future<AdminProblem?> keepRating(String ratingId) async {
    final AdminProblem? no = _ratingsRefusal();
    if (no != null) return no;
    final RatingRow? r = _rating(ratingId);
    if (r == null) return _no(_noSuchRating);
    if (r.state != RatingState.reported) return _no('This rating has no open report.');
    ratingsPort!.keep(r.id);
    _record(
      'rating.keep',
      'Kept a reported ${r.stars}-star rating of ${_ratingTarget(r)}.',
      targetKind: 'rating',
      targetId: r.id,
      college: r.collegeId,
    );
    return null;
  }

  // ─── Sign-ins ───────────────────────────────────────────────────────────────────────────────────────────────────

  static const int _loginsCap = 100;

  bool _hasProfile(_Login login) => _students.any((_Student s) => 'kc-${s.id}' == login.id);

  @override
  Future<AdminAnswer<LoginsList>> logins({String? query}) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<LoginsList>(no);
    if (!keycloakConfigured) return const AdminGot<LoginsList>(LoginsList(configured: false, logins: <LoginRow>[]));
    final String words = (query ?? '').trim().toLowerCase();
    final List<LoginRow> found = <LoginRow>[
      for (final _Login l in _logins)
        if (words.isEmpty || l.username.toLowerCase().contains(words) || l.email.toLowerCase().contains(words))
          LoginRow(
            id: l.id,
            username: l.username,
            email: l.email,
            emailVerified: l.verified,
            createdAt: l.createdAt,
            hasProfile: _hasProfile(l),
          ),
    ];
    // Keycloak sends 100 sign-ins at most, and its own count of all that match.
    return AdminGot<LoginsList>(
      LoginsList(configured: true, logins: found.take(_loginsCap).toList(), total: found.length),
    );
  }

  @override
  Future<AdminProblem?> deleteLogin(String loginId) async {
    final AdminProblem? no = _refusal(fresh: true);
    if (no != null) return no;
    _Login? login;
    for (final _Login l in _logins) {
      if (l.id == loginId) login = l;
    }
    if (login == null) return _invalid('keycloakUserId', 'That is not a sign-in ID.');
    if (_hasProfile(login)) {
      return _no('This sign-in has an LCM profile (${login.username}). Delete the student instead; that removes both.');
    }
    _logins.remove(login);
    _record('login.delete', 'Removed a sign-in that had no LCM profile.');
    return null;
  }

  @override
  Future<AdminProblem?> resendVerification(String loginId) async {
    final AdminProblem? no = _refusal();
    if (no != null) return no;
    if (!_logins.any((_Login l) => l.id == loginId)) return _invalid('keycloakUserId', 'That is not a sign-in ID.');
    _record('login.resend_verification', 'Sent one verification email again.');
    return null;
  }

  // ─── College staff invitations ──────────────────────────────────────────────────────────────────────────────────
  //
  // The server's rules (lcm_server .../admin/staff_invite_service.dart), in its own sentences: one live invitation
  // per email, none for an email that already has an account, none for the test-data college. Nothing is emailed:
  // "sent" only notes the moment, unless [failNextInviteEmail] plays a mail server that did not answer.

  static final RegExp _emailShape = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  StaffInviteState _inviteState(_Invite i, DateTime now) {
    if (i.acceptedAt != null) return StaffInviteState.accepted;
    if (i.withdrawnAt != null) return StaffInviteState.withdrawn;
    if (!i.expiresAt.isAfter(now)) return StaffInviteState.expired;
    return StaffInviteState.waiting;
  }

  StaffInviteRow _inviteRow(_Invite i) => StaffInviteRow(
    id: i.id,
    collegeId: i.collegeId,
    collegeName: _collegeName(i.collegeId),
    name: i.name,
    email: i.email,
    state: _inviteState(i, _clock()),
    invitedByName: i.invitedBy,
    createdAt: i.createdAt,
    expiresAt: i.expiresAt,
    lastSentAt: i.lastSentAt,
    sendCount: i.sendCount,
    acceptedAt: i.acceptedAt,
    withdrawnAt: i.withdrawnAt,
  );

  /// How long a new or re-sent invitation lasts: the Rules page's value.
  Duration get _inviteLasts {
    final SeedRule rule = _rule(staffInviteDaysKey)!;
    final String value = _ruleChanges[rule.key]?.value ?? rule.format(rule.defaultValue);
    return Duration(days: int.parse(value));
  }

  _Invite? _invite(String id) => _invites.where((_Invite i) => i.id == id).firstOrNull;

  /// The live invitation of [email], if any.
  _Invite? _liveInvite(String email) => _invites
      .where((_Invite i) => i.email == email && _inviteState(i, _clock()) == StaffInviteState.waiting)
      .firstOrNull;

  /// "Sends" the email of [invite]: notes the moment, or answers false when the mail did not go.
  bool _sendInvite(_Invite invite) {
    if (failNextInviteEmail) {
      failNextInviteEmail = false;
      return false;
    }
    invite
      ..lastSentAt = _clock()
      ..sendCount += 1;
    return true;
  }

  @override
  Future<AdminAnswer<List<StaffInviteRow>>> staffInvites({String? collegeId}) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<List<StaffInviteRow>>(no);
    return AdminGot<List<StaffInviteRow>>(<StaffInviteRow>[
      for (final _Invite i in _invites.reversed)
        if (collegeId == null || i.collegeId == collegeId) _inviteRow(i),
    ]);
  }

  @override
  Future<AdminAnswer<StaffInviteDone>> inviteStaff({
    required String collegeId,
    required String name,
    required String email,
  }) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<StaffInviteDone>(no);
    final String cleanName = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleanName.length < 2 || cleanName.length > 80) {
      return AdminRefused<StaffInviteDone>(_invalid('name', "Give the person's name, 2 to 80 characters."));
    }
    // Keycloak's profile needs a last name: a one-word name is refused (the server's rule, 2026-12-20).
    if (!cleanName.contains(' ')) {
      return AdminRefused<StaffInviteDone>(_invalid('name', "Give the person's first and last name."));
    }
    final String cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.length > 254 || !_emailShape.hasMatch(cleanEmail)) {
      return AdminRefused<StaffInviteDone>(_invalid('email', 'That is not an email address.'));
    }
    final _College? college = _colleges.where((_College c) => c.id == collegeId).firstOrNull;
    if (college == null) return AdminRefused<StaffInviteDone>(_invalid('collegeId', 'No such college.'));
    if (college.isDemo) {
      return AdminRefused<StaffInviteDone>(_invalid('collegeId', 'Staff join a real college, not the demo college.'));
    }
    if (_students.any((_Student s) => s.email.toLowerCase() == cleanEmail)) {
      return AdminRefused<StaffInviteDone>(_invalid('email', 'This email already has an LCM account.'));
    }
    if (_liveInvite(cleanEmail) != null) {
      return AdminRefused<StaffInviteDone>(
        _invalid('email', 'This email already has a waiting invitation. Send it again from the list instead.'),
      );
    }
    // An expired invitation keeps the sign-in it made, so the email cannot be invited afresh (a withdrawn one's was
    // removed).
    if (_invites.any((_Invite i) => i.email == cleanEmail && _inviteState(i, _clock()) == StaffInviteState.expired)) {
      return AdminRefused<StaffInviteDone>(
        _invalid('email', 'This email has an expired invitation. Send it again from the list instead.'),
      );
    }
    final DateTime now = _clock();
    final _Invite invite = _Invite(
      id: 'invite-${_invites.length + 1}',
      collegeId: college.id,
      name: cleanName,
      email: cleanEmail,
      invitedBy: username,
      createdAt: now,
      expiresAt: now.add(_inviteLasts),
    );
    _invites.add(invite);
    _record(
      staffInviteAction,
      'Invited $cleanName to be staff of ${college.name}.',
      targetKind: 'staff_invite',
      targetId: invite.id,
      college: college.id,
    );
    final String? refused = keycloakRefusesNextInvite;
    keycloakRefusesNextInvite = null;
    final bool sent = refused == null && _sendInvite(invite);
    return AdminGot<StaffInviteDone>(
      StaffInviteDone(
        _inviteRow(invite),
        note: refused != null
            ? keycloakInviteNote(refused)
            : sent
                ? null
                : 'The invitation is saved, but the email could not be sent.',
      ),
    );
  }

  /// Why [invite] can no longer be sent or withdrawn, or null.
  AdminProblem? _inviteClosed(_Invite invite) => switch (_inviteState(invite, _clock())) {
    StaffInviteState.accepted => _no('This invitation was already accepted.'),
    StaffInviteState.withdrawn => _no('This invitation was withdrawn. Invite the person again instead.'),
    StaffInviteState.waiting || StaffInviteState.expired => null,
  };

  @override
  Future<AdminAnswer<StaffInviteDone>> resendStaffInvite(String inviteId) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<StaffInviteDone>(no);
    final _Invite? invite = _invite(inviteId);
    if (invite == null) return AdminRefused<StaffInviteDone>(_no('No such invitation.'));
    final AdminProblem? closed = _inviteClosed(invite);
    if (closed != null) return AdminRefused<StaffInviteDone>(closed);
    final _Invite? live = _liveInvite(invite.email);
    if (live != null && live != invite) {
      return AdminRefused<StaffInviteDone>(
        _invalid('email', 'This email has a newer waiting invitation. Send that one again.'),
      );
    }
    final String? refused = keycloakRefusesNextInvite;
    keycloakRefusesNextInvite = null;
    if (refused != null) return AdminRefused<StaffInviteDone>(_no(keycloakResendRefusal(refused)));
    if (!_sendInvite(invite)) {
      return AdminRefused<StaffInviteDone>(
        const AdminProblem(AdminProblemKind.failed, 'The email could not be sent. Try again in a minute.'),
      );
    }
    invite.expiresAt = _clock().add(_inviteLasts);
    _record(
      staffInviteResendAction,
      'Sent the staff invitation of ${invite.name} again.',
      targetKind: 'staff_invite',
      targetId: invite.id,
      college: invite.collegeId,
    );
    return AdminGot<StaffInviteDone>(StaffInviteDone(_inviteRow(invite)));
  }

  @override
  Future<AdminAnswer<StaffInviteDone>> withdrawStaffInvite(String inviteId) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<StaffInviteDone>(no);
    final _Invite? invite = _invite(inviteId);
    if (invite == null) return AdminRefused<StaffInviteDone>(_no('No such invitation.'));
    if (invite.acceptedAt != null) {
      return AdminRefused<StaffInviteDone>(_no('This invitation was accepted. Close the staff account instead.'));
    }
    // Withdrawing one already withdrawn changes nothing and adds no line, as on the server.
    if (invite.withdrawnAt == null) {
      invite.withdrawnAt = _clock();
      _record(
        staffInviteWithdrawAction,
        'Withdrew the staff invitation of ${invite.name}.',
        targetKind: 'staff_invite',
        targetId: invite.id,
        college: invite.collegeId,
      );
    }
    return AdminGot<StaffInviteDone>(StaffInviteDone(_inviteRow(invite)));
  }

  // ─── The test-data college ──────────────────────────────────────────────────────────────────────────────────────

  bool get _demoCollegeExists => _colleges.any((_College c) => c.id == _demoCollegeId);

  DemoCollegeStatus _demoStatus() => DemoCollegeStatus(
    collegeId: _demoCollegeExists ? _demoCollegeId : null,
    collegeName: _demoCollegeExists ? _collegeName(_demoCollegeId) : null,
    sellers: _students.where((_Student s) => s.collegeId == _demoCollegeId).length,
    listings: _listings.where((_Listing l) => l.collegeId == _demoCollegeId).length,
    seedListings: _seed.length,
    seedVersion: _seedVersion,
    viewing: _demoCollegeExists && _viewingCollegeId == _demoCollegeId,
  );

  @override
  Future<AdminAnswer<DemoCollegeStatus>> demoStatus() async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<DemoCollegeStatus>(no);
    return AdminGot<DemoCollegeStatus>(_demoStatus());
  }

  @override
  Future<AdminAnswer<DemoCollegeStatus>> populateDemo() async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<DemoCollegeStatus>(no);
    if (_listings.any((_Listing l) => l.collegeId == _demoCollegeId)) {
      return AdminRefused<DemoCollegeStatus>(
        _no('The test data college is already loaded. Clear it first to load it again.'),
      );
    }
    final DateTime now = _clock();
    if (!_demoCollegeExists) {
      _colleges.add(
        _College(
          id: _demoCollegeId,
          name: demoCollegeName,
          shortName: 'test-data',
          // No school email ending, so nobody can sign up into it.
          emailDomains: const <String>[],
          createdAt: now,
          isDemo: true,
        ),
      );
    }
    final int oldest = _seed.fold<int>(0, (int days, (String, int?, int, int) row) => row.$3 > days ? row.$3 : days);
    final List<String> sellerIds = <String>[];
    for (int i = 1; i <= 4; i++) {
      final String handle = 'seller0$i';
      sellerIds.add('seed-$i');
      _students.add(
        _Student(
          id: 'seed-$i',
          username: handle,
          email: '$handle@$seedEmailDomain',
          collegeId: _demoCollegeId,
          createdAt: now.subtract(Duration(days: oldest + 1)),
          seed: true,
        ),
      );
    }
    for (final (String title, int? cents, int days, int seller) in _seed) {
      _listings.add(
        _Listing(
          id: 'seed-item-${_nextId++}',
          title: title,
          sellerId: sellerIds[seller],
          collegeId: _demoCollegeId,
          sale: cents == null ? AdminSaleKind.free : AdminSaleKind.priced,
          priceCents: cents,
          createdAt: now.subtract(Duration(days: days)),
        ),
      );
    }
    _record(
      'demo.populate',
      'Loaded ${_seed.length} listings from 4 made-up sellers (seed $_seedVersion).',
      targetKind: 'college',
      targetId: _demoCollegeId,
      college: _demoCollegeId,
    );
    return AdminGot<DemoCollegeStatus>(_demoStatus());
  }

  @override
  Future<AdminAnswer<DemoCollegeStatus>> clearDemo(String confirm) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<DemoCollegeStatus>(no);
    if (confirm.trim().toLowerCase() != clearDemoWord) {
      return AdminRefused<DemoCollegeStatus>(
        _invalid(confirmField, 'Type "$clearDemoWord" to empty the test data college.'),
      );
    }
    if (_demoCollegeExists) {
      final int rows =
          <_Student>[
            for (final _Student s in _students)
              if (s.collegeId == _demoCollegeId) s,
          ].fold<int>(
            0,
            (int sum, _Student s) => sum + _studentCounts(s).fold<int>(0, (int n, PurgeCount c) => n + c.rows),
          );
      _listings.removeWhere((_Listing l) => l.collegeId == _demoCollegeId);
      _students.removeWhere((_Student s) => s.collegeId == _demoCollegeId);
      _record(
        'demo.clear',
        'Emptied the test data college: $rows rows.',
        targetKind: 'college',
        targetId: _demoCollegeId,
        college: _demoCollegeId,
      );
    }
    return AdminGot<DemoCollegeStatus>(_demoStatus());
  }

  @override
  Future<AdminAnswer<DemoCollegeStatus>> setViewingCollege(String? collegeId) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<DemoCollegeStatus>(no);
    // Asking to browse your own college is the same as going back.
    final String? target = collegeId == this.collegeId ? null : collegeId;
    if (target != null && !_colleges.any((_College c) => c.id == target)) {
      return AdminRefused<DemoCollegeStatus>(_no('No such college.'));
    }
    _viewingCollegeId = target;
    _record(
      'college.view',
      target == null ? 'Went back to their own college.' : 'Started browsing another college (read only).',
      targetKind: 'college',
      targetId: target ?? this.collegeId,
      college: target ?? this.collegeId,
    );
    return AdminGot<DemoCollegeStatus>(_demoStatus());
  }

  // ─── Categories ─────────────────────────────────────────────────────────────────────────────────────────────────

  static const AdminProblem _noCategoryList = AdminProblem(
    AdminProblemKind.failed,
    'The practice category list is not connected here.',
  );

  /// The rows of [board] as the Categories page lists them. The category list counts the practice Home's listings
  /// under the item categories; the services and Looking For posts are this dashboard's own made-up ones, so their
  /// counts are added here.
  List<CategoryRow> _categoryRows(DemoCategoryPort port, CategoryBoardKind board) => <CategoryRow>[
    for (final CategoryRow c in port.rows(board))
      CategoryRow(
        id: c.id,
        parentId: c.parentId,
        board: c.board,
        slug: c.slug,
        name: c.name,
        sortOrder: c.sortOrder,
        freeOnly: c.freeOnly,
        retired: c.retired,
        retiredAt: c.retiredAt,
        uses:
            c.uses +
            _services.where((_Service s) => s.categorySlug == c.slug).length +
            _requests.where((_Request r) => r.categorySlug == c.slug).length,
        protected: c.protected,
      ),
  ];

  /// Why a category call cannot go ahead, or null: the usual questions, then whether the list was handed in.
  AdminProblem? _categoryRefusal() => _refusal() ?? (categoryPort == null ? _noCategoryList : null);

  /// The dashboard's problem for a change the category list refused: an entry at fault when it named one, a plain
  /// "no" otherwise (the server's two kinds of refusal).
  static AdminProblem _categoryProblem(CategoryPortAnswer answer) =>
      answer.field == null ? _no(answer.sentence!) : _invalid(answer.field!, answer.sentence!);

  @override
  Future<AdminAnswer<List<CategoryRow>>> categories(CategoryBoardKind board) async {
    final AdminProblem? no = _categoryRefusal();
    if (no != null) return AdminRefused<List<CategoryRow>>(no);
    return AdminGot<List<CategoryRow>>(_categoryRows(categoryPort!, board));
  }

  @override
  Future<AdminAnswer<List<CategoryRow>>> addCategory({
    required CategoryBoardKind board,
    required String name,
    String? parentId,
    bool freeOnly = false,
  }) async {
    final AdminProblem? no = _categoryRefusal();
    if (no != null) return AdminRefused<List<CategoryRow>>(no);
    final DemoCategoryPort port = categoryPort!;
    final CategoryPortAnswer answer = port.add(board: board, name: name, freeOnly: freeOnly, parentSlug: parentId);
    if (!answer.done) return AdminRefused<List<CategoryRow>>(_categoryProblem(answer));
    final CategoryRow? added = answer.slug == null ? null : port.bySlug(answer.slug!);
    if (added != null) {
      _record(
        'category.add',
        'Added the ${board.name} category "${added.name}" (${added.slug})${freeOnly ? ', free items only' : ''}.',
        targetKind: 'category',
        targetId: added.id,
      );
    }
    return AdminGot<List<CategoryRow>>(_categoryRows(port, board));
  }

  @override
  Future<AdminAnswer<List<CategoryRow>>> updateCategory(
    String id, {
    required String name,
    required bool freeOnly,
  }) async {
    final AdminProblem? no = _categoryRefusal();
    if (no != null) return AdminRefused<List<CategoryRow>>(no);
    final DemoCategoryPort port = categoryPort!;
    final CategoryRow? before = port.bySlug(id);
    if (before == null) return AdminRefused<List<CategoryRow>>(_no('No such category.'));
    final CategoryPortAnswer answer = port.update(id, name: name, freeOnly: freeOnly);
    if (!answer.done) return AdminRefused<List<CategoryRow>>(_categoryProblem(answer));
    final CategoryRow after = port.bySlug(id) ?? before;
    final List<String> changes = <String>[
      if (before.name != after.name) 'renamed "${before.name}" to "${after.name}"',
      if (before.freeOnly != after.freeOnly) after.freeOnly ? 'made it free items only' : 'allowed priced items',
    ];
    if (changes.isNotEmpty) {
      _record(
        'category.update',
        'Category ${before.slug}: ${changes.join(' and ')}.',
        targetKind: 'category',
        targetId: id,
      );
    }
    return AdminGot<List<CategoryRow>>(_categoryRows(port, before.board));
  }

  @override
  Future<AdminAnswer<List<CategoryRow>>> reorderCategories({
    required CategoryBoardKind board,
    required List<String> orderedIds,
    String? parentId,
  }) async {
    final AdminProblem? no = _categoryRefusal();
    if (no != null) return AdminRefused<List<CategoryRow>>(no);
    final DemoCategoryPort port = categoryPort!;
    final CategoryPortAnswer answer = port.reorder(board: board, orderedSlugs: orderedIds, parentSlug: parentId);
    if (!answer.done) return AdminRefused<List<CategoryRow>>(_categoryProblem(answer));
    _record(
      'category.reorder',
      'Reordered ${orderedIds.length} ${board.name} categories: ${orderedIds.join(', ')}.',
      targetKind: 'category',
      targetId: parentId,
    );
    return AdminGot<List<CategoryRow>>(_categoryRows(port, board));
  }

  @override
  Future<AdminAnswer<List<CategoryRow>>> setCategoryRetired(String id, {required bool retired}) async {
    final AdminProblem? no = _categoryRefusal();
    if (no != null) return AdminRefused<List<CategoryRow>>(no);
    final DemoCategoryPort port = categoryPort!;
    final CategoryRow? row = port.bySlug(id);
    if (row == null) return AdminRefused<List<CategoryRow>>(_no('No such category.'));
    if (row.retired != retired) {
      final CategoryPortAnswer answer = port.setRetired(id, retired: retired);
      if (!answer.done) return AdminRefused<List<CategoryRow>>(_categoryProblem(answer));
      _record(
        retired ? 'category.retire' : 'category.reopen',
        '${retired ? 'Retired' : 'Offered again'} the ${row.board.name} category "${row.name}" (${row.slug}).',
        targetKind: 'category',
        targetId: id,
      );
    }
    return AdminGot<List<CategoryRow>>(_categoryRows(port, row.board));
  }

  // ─── Majors ─────────────────────────────────────────────────────────────────────────────────────────────────────

  static const AdminProblem _noMajorList = AdminProblem(
    AdminProblemKind.failed,
    'The practice list of majors is not connected here.',
  );

  List<MajorRow> _majorRows() => majorPort!.rows(deleted: _deletedStudents);

  MajorRow? _major(String id) {
    for (final MajorRow m in majorPort?.rows(deleted: _deletedStudents) ?? const <MajorRow>[]) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// "3 students and 1 listing rewritten", the server's words for what a rename or a merge touched: whoever had [m].
  static String _rewritten(MajorRow m) =>
      '${plural(m.students, 'student')} and ${plural(m.listings, 'listing')} rewritten';

  /// Runs one change of the list, writes its line in the log when it changed anything, and answers with all of it.
  /// [log] gives the line: the action, its words, and the id of the major it is about.
  Future<AdminAnswer<List<MajorRow>>> _changeMajors(
    MajorChange Function(DemoMajorStore list) change, {
    required (String action, String words, String? id)? Function(MajorChange done) log,
  }) async {
    final AdminProblem? no = _refusal() ?? (majorPort == null ? _noMajorList : null);
    if (no != null) return AdminRefused<List<MajorRow>>(no);
    final MajorChange done = change(majorPort!.list);
    if (!done.done) {
      return AdminRefused<List<MajorRow>>(
        done.field == null ? _no(done.sentence!) : _invalid(done.field!, done.sentence!),
      );
    }
    if (log(done) case (final String action, final String words, final String? id)) {
      _record(action, words, targetKind: 'major', targetId: id);
    }
    return AdminGot<List<MajorRow>>(_majorRows());
  }

  @override
  Future<AdminAnswer<List<MajorRow>>> majors() async {
    final AdminProblem? no = _refusal() ?? (majorPort == null ? _noMajorList : null);
    return no != null ? AdminRefused<List<MajorRow>>(no) : AdminGot<List<MajorRow>>(_majorRows());
  }

  @override
  Future<AdminAnswer<List<MajorRow>>> addMajor(String name) => _changeMajors(
    (DemoMajorStore list) => list.add(name),
    log: (MajorChange c) => (majorAddAction, 'Added the major "${_major(c.id!)!.name}".', c.id),
  );

  @override
  Future<AdminAnswer<List<MajorRow>>> updateMajor(String id, {required String name}) {
    final MajorRow? before = _major(id);
    return _changeMajors(
      (DemoMajorStore list) => list.rename(id, name),
      log: (MajorChange _) {
        final String after = _major(id)!.name;
        return after == before!.name
            ? null
            : (majorUpdateAction, 'Renamed the major "${before.name}" to "$after": ${_rewritten(before)}.', id);
      },
    );
  }

  @override
  Future<AdminAnswer<List<MajorRow>>> reorderMajors(List<String> orderedIds) => _changeMajors(
    (DemoMajorStore list) => list.reorder(orderedIds),
    log: (MajorChange _) {
      final List<String> names = <String>[for (final MajorRow m in _majorRows()) m.name];
      return (majorReorderAction, 'Reordered ${names.length} majors: ${names.join(', ')}.', null);
    },
  );

  @override
  Future<AdminAnswer<List<MajorRow>>> setMajorRetired(String id, {required bool retired}) {
    final MajorRow? before = _major(id);
    return _changeMajors(
      (DemoMajorStore list) => list.setRetired(id, retired: retired),
      log: (MajorChange _) => before!.retired == retired
          ? null
          : (
              retired ? majorRetireAction : majorReopenAction,
              '${retired ? 'Retired' : 'Offered again'} the major "${before.name}".',
              id,
            ),
    );
  }

  @override
  Future<AdminAnswer<List<MajorRow>>> mergeMajor(String id, {required String intoId}) {
    final MajorRow? from = _major(id);
    return _changeMajors(
      (DemoMajorStore list) => list.merge(id, intoId: intoId),
      log: (MajorChange _) => (
        majorMergeAction,
        'Merged the major "${from!.name}" into "${_major(intoId)!.name}": ${_rewritten(from)}.',
        intoId,
      ),
    );
  }

  // ─── Meal menu ──────────────────────────────────────────────────────────────────────────────────────────────────

  static const AdminProblem _noMealMenu = AdminProblem(AdminProblemKind.failed, 'The meal menu is not loaded yet.');

  /// Why a menu call cannot go ahead, or null: the usual questions, developers only, then whether the menu was handed
  /// in.
  AdminProblem? _menuRefusal() => _refusal() ?? (mealMenuPort == null ? _noMealMenu : null);

  static AdminProblem _menuProblem(MealMenuPortAnswer answer) =>
      answer.field == null ? _no(answer.sentence!) : _invalid(answer.field!, answer.sentence!);

  static String _days(List<int> days) => weekdaysWords(days);

  @override
  Future<AdminAnswer<List<MealDishRow>>> mealDishes(String collegeId) async {
    final AdminProblem? no = _menuRefusal();
    if (no != null) return AdminRefused<List<MealDishRow>>(no);
    return AdminGot<List<MealDishRow>>(mealMenuPort!.rows(collegeId));
  }

  @override
  Future<AdminAnswer<List<MealDishRow>>> addMealDish({
    required String collegeId,
    required MealDishMeal meal,
    required String name,
    required List<int> weekdays,
  }) async {
    final AdminProblem? no = _menuRefusal();
    if (no != null) return AdminRefused<List<MealDishRow>>(no);
    final DemoMealMenuPort port = mealMenuPort!;
    final MealMenuPortAnswer answer = port.add(collegeId: collegeId, meal: meal, name: name, weekdays: weekdays);
    if (!answer.done) return AdminRefused<List<MealDishRow>>(_menuProblem(answer));
    final MealDishRow? added = answer.id == null ? null : port.byId(answer.id!);
    if (added != null) {
      _record(
        'meal_dish.add',
        'Added "${added.name}" to the ${meal.label.toLowerCase()} menu, served ${_days(added.weekdays)}.',
        targetKind: 'meal_dish',
        targetId: added.id,
        college: collegeId,
      );
    }
    return AdminGot<List<MealDishRow>>(port.rows(collegeId));
  }

  @override
  Future<AdminAnswer<List<MealDishRow>>> updateMealDish(
    String id, {
    required String name,
    required List<int> weekdays,
  }) async {
    final AdminProblem? no = _menuRefusal();
    if (no != null) return AdminRefused<List<MealDishRow>>(no);
    final DemoMealMenuPort port = mealMenuPort!;
    final MealDishRow? before = port.byId(id);
    if (before == null) return AdminRefused<List<MealDishRow>>(_no('No such dish.'));
    final MealMenuPortAnswer answer = port.update(id, name: name, weekdays: weekdays);
    if (!answer.done) return AdminRefused<List<MealDishRow>>(_menuProblem(answer));
    final MealDishRow after = port.byId(id) ?? before;
    // The dish by its name, never its id, and what changed: the server's words (meal_menu_service.dart).
    final String word = before.meal.label.toLowerCase();
    final bool renamed = before.name != after.name;
    final bool newDays = _days(before.weekdays) != _days(after.weekdays);
    if (renamed || newDays) {
      _record(
        'meal_dish.update',
        renamed && newDays
            ? 'Renamed the $word dish "${before.name}" to "${after.name}" and changed its days to '
                '${_days(after.weekdays)}.'
            : renamed
                ? 'Renamed the $word dish "${before.name}" to "${after.name}".'
                : 'Changed the days of the $word dish "${before.name}" to ${_days(after.weekdays)}.',
        targetKind: 'meal_dish',
        targetId: id,
        college: before.collegeId,
      );
    }
    return AdminGot<List<MealDishRow>>(port.rows(before.collegeId));
  }

  @override
  Future<AdminAnswer<List<MealDishRow>>> setMealDishActive(String id, {required bool active}) async {
    final AdminProblem? no = _menuRefusal();
    if (no != null) return AdminRefused<List<MealDishRow>>(no);
    final DemoMealMenuPort port = mealMenuPort!;
    final MealDishRow? row = port.byId(id);
    if (row == null) return AdminRefused<List<MealDishRow>>(_no('No such dish.'));
    if (row.active != active) {
      final MealMenuPortAnswer answer = port.setActive(id, active: active);
      if (!answer.done) return AdminRefused<List<MealDishRow>>(_menuProblem(answer));
      _record(
        active ? 'meal_dish.on' : 'meal_dish.off',
        active
            ? 'Switched "${row.name}" back on for ${row.meal.label.toLowerCase()}.'
            : 'Switched "${row.name}" off for ${row.meal.label.toLowerCase()}.',
        targetKind: 'meal_dish',
        targetId: id,
        college: row.collegeId,
      );
    }
    return AdminGot<List<MealDishRow>>(port.rows(row.collegeId));
  }

  @override
  Future<AdminAnswer<List<MealDishRow>>> reorderMealDishes({
    required String collegeId,
    required MealDishMeal meal,
    required List<String> orderedIds,
  }) async {
    final AdminProblem? no = _menuRefusal();
    if (no != null) return AdminRefused<List<MealDishRow>>(no);
    final DemoMealMenuPort port = mealMenuPort!;
    List<String> names() => <String>[
          for (final MealDishRow r in port.rows(collegeId))
            if (r.meal == meal) r.name,
        ];
    final List<String> before = names();
    final MealMenuPortAnswer answer = port.reorder(collegeId: collegeId, meal: meal, orderedIds: orderedIds);
    if (!answer.done) return AdminRefused<List<MealDishRow>>(_menuProblem(answer));
    final List<String> after = names();
    if (!listEquals(before, after)) {
      _record(
        'meal_dish.reorder',
        mealDishReorderWords(meal, before: before, after: after),
        targetKind: 'meal_dish',
        college: collegeId,
      );
    }
    return AdminGot<List<MealDishRow>>(port.rows(collegeId));
  }

  // ─── Rules ──────────────────────────────────────────────────────────────────────────────────────────────────────

  List<RuleRow> _ruleRows() => <RuleRow>[
    for (final SeedRule rule in seedRules)
      () {
        final ({String value, String by, DateTime at})? set = _ruleChanges[rule.key];
        return RuleRow(
          key: rule.key,
          group: rule.group,
          label: rule.label,
          help: rule.help,
          kind: rule.kind,
          unit: rule.unit,
          value: set?.value ?? rule.format(rule.defaultValue),
          defaultValue: rule.format(rule.defaultValue),
          min: rule.min.toDouble(),
          max: rule.max.toDouble(),
          changed: set != null,
          updatedByUsername: set?.by,
          updatedAt: set?.at,
        );
      }(),
  ];

  static SeedRule? _rule(String key) => seedRules.where((SeedRule r) => r.key == key.trim()).firstOrNull;

  static final AdminRefused<List<RuleRow>> _noSuchRule = AdminRefused<List<RuleRow>>(
    _invalid('key', 'There is no rule by that name.'),
  );

  /// The number in [text] if it is of the rule's kind, or null. A whole number or a number of days takes no decimal
  /// point; a decimal takes either.
  static num? _ruleNumber(SeedRule rule, String text) {
    final String clean = text.trim();
    if (clean.isEmpty || clean.length > 20) return null;
    if (rule.kind != RuleKind.decimal) return int.tryParse(clean);
    final double? value = double.tryParse(clean);
    return value == null || !value.isFinite ? null : value;
  }

  @override
  Future<AdminAnswer<List<RuleRow>>> rules() async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<List<RuleRow>>(no);
    return AdminGot<List<RuleRow>>(_ruleRows());
  }

  @override
  Future<AdminAnswer<List<RuleRow>>> setRule(String key, String value) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<List<RuleRow>>(no);
    final SeedRule? rule = _rule(key);
    if (rule == null) return _noSuchRule;
    final num? number = _ruleNumber(rule, value);
    if (number == null || number < rule.min || number > rule.max) {
      return AdminRefused<List<RuleRow>>(
        _invalid(
          rule.key,
          '${rule.label} takes ${ruleKindWords(rule.kind)} from ${rule.format(rule.min)} to ${rule.format(rule.max)}.',
        ),
      );
    }
    final String text = rule.format(number);
    final String old = _ruleChanges[rule.key]?.value ?? rule.format(rule.defaultValue);
    // Saving the value it already has changes nothing and adds no line.
    if (_ruleChanges[rule.key]?.value != text) {
      _ruleChanges[rule.key] = (value: text, by: username, at: _clock());
      if (rule.key == spotlightRuleKey) ratingsPort?.spotlightRuleChanged(number.toInt());
      if (rule.key == expiryWarningRuleKey) postsPort?.expiryWarningChanged(number.toInt());
      _record(
        'setting.change',
        'Changed "${rule.label}" (${rule.key}) from $old to $text ${rule.unit}.',
        targetKind: 'setting',
      );
    }
    return AdminGot<List<RuleRow>>(_ruleRows());
  }

  @override
  Future<AdminAnswer<List<RuleRow>>> resetRule(String key) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<List<RuleRow>>(no);
    final SeedRule? rule = _rule(key);
    if (rule == null) return _noSuchRule;
    final ({String value, String by, DateTime at})? removed = _ruleChanges.remove(rule.key);
    if (removed != null && rule.key == spotlightRuleKey) ratingsPort?.spotlightRuleChanged(rule.defaultValue.toInt());
    if (removed != null && rule.key == expiryWarningRuleKey) {
      postsPort?.expiryWarningChanged(rule.defaultValue.toInt());
    }
    if (removed != null) {
      _record(
        'setting.reset',
        'Reset "${rule.label}" (${rule.key}) from ${removed.value} to its default, '
            '${rule.format(rule.defaultValue)} ${rule.unit}.',
        targetKind: 'setting',
      );
    }
    return AdminGot<List<RuleRow>>(_ruleRows());
  }

  // ─── The log ────────────────────────────────────────────────────────────────────────────────────────────────────

  @override
  Future<AdminAnswer<List<AuditEntry>>> auditLog({String? beforeId}) async {
    final AdminProblem? no = _refusal();
    if (no != null) return AdminRefused<List<AuditEntry>>(no);
    final int? before = beforeId == null ? null : int.tryParse(beforeId);
    return AdminGot<List<AuditEntry>>(
      <AuditEntry>[
        for (final AuditEntry e in _log)
          if (before == null || int.parse(e.id) < before) e,
      ].take(50).toList(),
    );
  }

  // ─── Public ─────────────────────────────────────────────────────────────────────────────────────────────────────

  @override
  Future<AdminAnswer<SystemStatus>> systemStatus() async {
    final AdminProblem? no = _refusal(public: true);
    if (no != null) return AdminRefused<SystemStatus>(no);
    return AdminGot<SystemStatus>(SystemStatus(apiOk: true, databaseOk: _databaseAnswers, checkedAt: _clock()));
  }

  @override
  Future<AdminAnswer<String>> startDatabase(String passphrase) async {
    final AdminProblem? no = _refusal(public: true);
    if (no != null) return AdminRefused<String>(no);
    final DateTime now = _clock();
    // A handful of wrong tries, then every try is refused for a while: the server's own rule.
    _wrongPassphrases.removeWhere((DateTime t) => now.difference(t) > const Duration(minutes: 15));
    if (_wrongPassphrases.length >= 8) {
      return const AdminRefused<String>(
        AdminProblem(
          AdminProblemKind.failed,
          'Too many wrong passphrases. Wait fifteen minutes, or start the database from the AWS console.',
        ),
      );
    }
    if (passphrase != demoStartPassphrase) {
      _wrongPassphrases.add(now);
      return AdminRefused<String>(_no('That passphrase is not right.'));
    }
    final String status = databaseStatus;
    // Starting a server that is not stopped changes nothing and answers where it stands.
    if (status != 'stopped') return AdminGot<String>(status);
    _stopSentAt = null;
    _startSentAt = now;
    _record(
      'database.start',
      'Started $demoDatabaseName from the status page with the passphrase.',
      actor: 'status page',
    );
    databaseMoves.value += 1;
    return const AdminGot<String>('starting');
  }
}
