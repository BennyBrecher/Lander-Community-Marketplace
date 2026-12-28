// Everything the staff and developer dashboards, and the public status page, can ask for: ONE interface.
//
// An interface is a list of what can be asked, with nothing about HOW. Two classes fill it in:
// - serverpod_admin_api.dart, for the SERVER build: each method is one call to LCM's server (the `admin` and
//   `operations` endpoints) through the generated client;
// - demo_admin_api.dart, for the DEMO build: the same answers from made-up data kept in memory, so the whole
//   dashboard can be clicked through with no server.
// A test hands in whichever it needs. admin_providers.dart says which one the running app uses.
//
// The server is the lock: it checks who is asking on EVERY call (the role in LCM's own table, the developer role
// inside the sign-in token, and for the dangerous actions a password typed in the last few minutes). The app only
// decides what to show.
//
// A method that FETCHES answers with an [AdminAnswer]: the thing, or the problem. A method that only CHANGES
// something answers with the problem, or null when it worked.
import '../../auth/data/account.dart';
import 'admin_models.dart';
import 'meal_menu_port.dart';

/// The words the server expects, typed, before it empties the test-data college.
const String clearDemoWord = 'clear test data';

/// The words the server expects, typed, before it empties the all-time activity chart.
const String resetActivityWord = 'reset activity';

/// How short and how long the reason for turning a service down may be, and for removing a rating or canceling an
/// auction. The server checks the same two numbers.
const int reviewReasonMin = 3;
const int reviewReasonMax = 300;

/// The entry name the server files a refused reason under.
const String reasonField = 'reason';

/// The entry name the server files a wrong typed confirmation under.
const String confirmField = 'confirm';

abstract interface class AdminApi {
  // ─── Who am I ───────────────────────────────────────────────────────────────────────────────────────────────────

  /// What the signed-in person may open. Anyone signed in may ask; a plain student is told they are one.
  Future<AdminAnswer<AdminAccess>> access();

  // ─── AWS (developers) ───────────────────────────────────────────────────────────────────────────────────────────

  /// The database server, email, the machine, the alarms and the photo bucket. The server answers from its memory
  /// for half a minute unless [refresh].
  Future<AdminAnswer<CloudOverview>> cloudOverview({bool refresh = false});

  /// Stops the database server. [confirm] must be the server's name, typed. Needs a fresh sign-in. Answers AWS's
  /// status word afterwards ("stopping").
  Future<AdminAnswer<String>> stopDatabase(String confirm);

  /// Saves a copy of the whole database now. Answers AWS's status word afterwards.
  Future<AdminAnswer<String>> snapshotDatabase();

  /// Asks the email service to send [address] a confirmation link, so mail can reach it while in the sandbox.
  Future<AdminProblem?> addTesterEmail(String address);

  /// This month's AWS charges so far. NEVER called by itself: AWS bills one cent per fresh reading. The server
  /// answers from a reading up to a day old unless [refresh].
  Future<AdminAnswer<MonthCost>> monthCost({required bool refresh});

  Future<AdminAnswer<SystemHealth>> health();

  // ─── Matching by meaning (developers) ───────────────────────────────────────────────────────────────────────────

  /// Whether an embedder is set up and answers, its model, and for listings, services and Looking For posts how many
  /// have a current vector, an out-of-date one, or none.
  Future<AdminAnswer<MatchingStatus>> matchingStatus();

  /// Embeds, now, everything matching can search that lacks a current vector, and answers with what it did. The
  /// server waits for the run to finish, so the answer can take a while. The run is written to the activity log.
  Future<AdminAnswer<MatchingFill>> runMatchingFill();

  // ─── Colleges ───────────────────────────────────────────────────────────────────────────────────────────────────

  Future<AdminAnswer<List<CollegeRow>>> colleges();

  /// Adds a college and the school email endings that belong to it. Answers the new list.
  Future<AdminAnswer<List<CollegeRow>>> addCollege({
    required String name,
    required String shortName,
    required List<String> emailDomains,
  });

  /// One college's figures. Staff get their own college whatever they ask for; a developer may name any.
  Future<AdminAnswer<CollegeSummary>> collegeSummary({String? collegeId});

  /// Sign-ups, listings and messages for every day since counting started. Staff get their own college whatever
  /// they ask for. A developer may name a college, or pass null for every real college added together. The
  /// test-data college is never counted, and asking for it is refused.
  Future<AdminAnswer<LifetimeActivity>> lifetimeActivity({String? collegeId});

  /// Empties the all-time chart for every college and starts counting again from now. [confirm] must be the words
  /// [resetActivityWord], typed. Developers only. Needs a fresh sign-in.
  Future<AdminProblem?> resetLifetimeActivity(String confirm);

  // ─── Students (developers) ──────────────────────────────────────────────────────────────────────────────────────

  /// Students whose username or email holds [query], newest first, 50 at most, and how many match in all.
  Future<AdminAnswer<AdminList<StudentRow>>> findStudents({String? query, String? collegeId});

  /// Needs a fresh sign-in. The server refuses changing your own role and demoting the last developer.
  Future<AdminProblem?> setStudentRole(String studentId, AccountRole role);

  /// Closes an account or opens it again. Closing it: the student can no longer use LCM, and their open auctions are
  /// canceled and the bidders told; nothing else is removed. Reopening does not bring a canceled auction back.
  Future<AdminProblem?> setStudentClosed(String studentId, {required bool closed});

  /// What deleting this student would remove. Nothing is changed.
  Future<AdminAnswer<PurgeReport>> previewDeleteStudent(String studentId);

  /// Deletes a student, everything of theirs, and their sign-in. [confirm] must be their username, typed. Needs a
  /// fresh sign-in.
  Future<AdminAnswer<PurgeReport>> deleteStudent(String studentId, String confirm);

  // ─── Listings (developers) ──────────────────────────────────────────────────────────────────────────────────────

  /// Listings whose title holds [query], newest first, 50 at most, and how many match in all. [listed] null means
  /// both kinds.
  Future<AdminAnswer<AdminList<ListingRow>>> findListings({String? query, String? collegeId, bool? listed});

  // THE REASON (export F, 2026-12-28). Whoever takes down, closes or deletes a student's post types why, in
  // [reviewReasonMin] to [reviewReasonMax] characters, and the post's owner reads it in their notice. It is asked for
  // by the six calls below that take a post away ([setListingListed] and [setServiceListed] with listed false,
  // [closeRequest] and the three deletes); a refused one names the entry [reasonField]. Putting a post back needs none.

  /// Takes a listing off the board (it can be put back for 30 days), or puts it back.
  Future<AdminProblem?> setListingListed(String listingId, {required bool listed, String? reason});

  /// Cancels the open auction of the listing [listingId], for good: its listing leaves the board, and its bidders and
  /// its seller are told. [reason] is [reviewReasonMin] to [reviewReasonMax] characters, kept in the activity log and
  /// never shown to bidders; a refused one names the entry [reasonField]. [sellerReadsReason] says that whoever typed
  /// it was told the seller reads it: the seller's notice then holds it. False keeps it in the activity log alone.
  Future<AdminProblem?> cancelAuction(String listingId, String reason, {required bool sellerReadsReason});

  Future<AdminAnswer<PurgeReport>> previewDeleteListing(String listingId);

  /// Deletes a listing for good. [confirm] must be its title, typed. Needs a fresh sign-in.
  Future<AdminAnswer<PurgeReport>> deleteListing(String listingId, String confirm, {String? reason});

  // ─── Services (developers) ──────────────────────────────────────────────────────────────────────────────────────

  /// Services whose name holds [query], newest first, 50 at most, and how many match in all. [state] null means
  /// every kind.
  Future<AdminAnswer<AdminList<ServiceRow>>> findServices({String? query, String? collegeId, ServiceState? state});

  /// Takes an approved service off the Service Hub (it can be put back for a while), or puts it back. A service
  /// that is waiting for review or was turned down is refused.
  Future<AdminProblem?> setServiceListed(String serviceId, {required bool listed, String? reason});

  Future<AdminAnswer<PurgeReport>> previewDeleteService(String serviceId);

  /// Deletes a service for good. [confirm] must be its name, typed. Needs a fresh sign-in.
  Future<AdminAnswer<PurgeReport>> deleteService(String serviceId, String confirm, {String? reason});

  // ─── Looking For posts (developers) ─────────────────────────────────────────────────────────────────────────────

  /// Looking For posts whose title holds [query], newest first, 50 at most, and how many match in all. [state]
  /// null means every kind.
  Future<AdminAnswer<AdminList<RequestRow>>> findRequests({String? query, String? collegeId, RequestState? state});

  /// Takes an open post off the board. One that is settled or closed already is refused.
  Future<AdminProblem?> closeRequest(String requestId, {String? reason});

  Future<AdminAnswer<PurgeReport>> previewDeleteRequest(String requestId);

  /// Deletes a Looking For post for good. [confirm] must be its title, typed. Needs a fresh sign-in.
  Future<AdminAnswer<PurgeReport>> deleteRequest(String requestId, String confirm, {String? reason});

  // ─── The service review queue (staff and developers) ────────────────────────────────────────────────────────────

  /// The services waiting for review, 50 at most, and how many wait in all.
  Future<AdminAnswer<AdminList<ReviewService>>> reviewQueue({String? collegeId});

  /// Approves a waiting service, or turns it down. Turning down needs a [reason] of [reviewReasonMin] to
  /// [reviewReasonMax] characters: its owner reads it on their service, and can edit the service and send it
  /// again. A refused reason names the entry [reasonField].
  Future<AdminProblem?> decideService(String serviceId, {required bool approve, String? reason});

  // ─── Ratings (staff and developers) ─────────────────────────────────────────────────────────────────────────────
  //
  // Rules approved 2026-12-14: staff see every rating, who wrote it included, and may remove one (with a reason of
  // [reviewReasonMin] to [reviewReasonMax] characters, which its writer is told), restore it, or keep a reported one
  // (the report is cleared). A student whose rating was removed cannot rate that service or student again.

  /// Ratings, open reports first, then the newest: one page of [adminListCap] at most, starting [offset] rows in
  /// (0 for the first page, 50 for the next), and how many match in all. Staff get their own college whatever they
  /// ask for; a developer may name a college, or pass null for every college.
  Future<AdminAnswer<AdminList<RatingRow>>> findRatings({
    String? collegeId,
    RatingFilter filter = RatingFilter.all,
    int offset = 0,
  });

  /// Removes a rating: it is no longer shown or counted, and its writer is told [reason]. A refused reason names the
  /// entry [reasonField].
  Future<AdminProblem?> removeRating(String ratingId, String reason);

  /// Puts a removed rating back as it was.
  Future<AdminProblem?> restoreRating(String ratingId);

  /// Keeps a reported rating as it is and clears its report.
  Future<AdminProblem?> keepRating(String ratingId);

  // ─── Sign-ins at Keycloak (developers) ──────────────────────────────────────────────────────────────────────────

  Future<AdminAnswer<LoginsList>> logins({String? query});

  /// Removes a sign-in that has no LCM profile. Needs a fresh sign-in.
  Future<AdminProblem?> deleteLogin(String loginId);

  /// Sends the "confirm your email" message again.
  Future<AdminProblem?> resendVerification(String loginId);

  // ─── College staff invitations (developers) ─────────────────────────────────────────────────────────────────────
  //
  // College staff join LCM only by a developer's invitation (the owner's decision of 2026-12-20): never by the
  // sign-up page, never through the students' wizard. Each change answers with the invitation as it now stands and,
  // when something needs a follow-up, the server's sentence ([StaffInviteDone.note]).

  /// Every invitation, or one college's, newest first.
  Future<AdminAnswer<List<StaffInviteRow>>> staffInvites({String? collegeId});

  /// Invites [email] to be staff of [collegeId]: they get an email with a link to set a password. A refusal names
  /// "name", "email" or "collegeId".
  Future<AdminAnswer<StaffInviteDone>> inviteStaff({
    required String collegeId,
    required String name,
    required String email,
  });

  /// Emails the link again and gives it the rule's days from now. Only while waiting or expired.
  Future<AdminAnswer<StaffInviteDone>> resendStaffInvite(String inviteId);

  /// Takes back an invitation that was not accepted: its link stops working.
  Future<AdminAnswer<StaffInviteDone>> withdrawStaffInvite(String inviteId);

  // ─── Categories (developers) ────────────────────────────────────────────────────────────────────────────────────
  //
  // Each change answers with the board's rows as they are afterwards. There is no delete: retiring is the removal.

  /// Every category of [board], retired ones included, in order.
  Future<AdminAnswer<List<CategoryRow>>> categories(CategoryBoardKind board);

  /// Adds a category last at its level: a top-level one when [parentId] is null, otherwise under that top-level
  /// category. Its slug is made from [name] and never changes. A refusal names "name", "parentId" or "freeOnly".
  Future<AdminAnswer<List<CategoryRow>>> addCategory({
    required CategoryBoardKind board,
    required String name,
    String? parentId,
    bool freeOnly = false,
  });

  /// Renames a category and says whether it is for free items only (item categories only). Its slug stays.
  Future<AdminAnswer<List<CategoryRow>>> updateCategory(String id, {required String name, required bool freeOnly});

  /// Puts the categories of one level in the order of [orderedIds], which must name every one of them once.
  Future<AdminAnswer<List<CategoryRow>>> reorderCategories({
    required CategoryBoardKind board,
    required List<String> orderedIds,
    String? parentId,
  });

  /// Retires a category (people posting are no longer offered it; posts already in it keep it), or brings it back.
  /// A board's catch-all and its last open top-level category are refused.
  Future<AdminAnswer<List<CategoryRow>>> setCategoryRetired(String id, {required bool retired});

  // ─── Majors (developers) ────────────────────────────────────────────────────────────────────────────────────────
  //
  // One list for every college. Each change answers with all of it as it is afterwards. A major is retired or merged
  // into another; there is no delete.

  /// Every major in order, retired ones included.
  Future<AdminAnswer<List<MajorRow>>> majors();

  /// Adds a major, last on the list. A refusal names "name".
  Future<AdminAnswer<List<MajorRow>>> addMajor(String name);

  /// Renames a major; the students and listings that have it follow. A refusal names "name".
  Future<AdminAnswer<List<MajorRow>>> updateMajor(String id, {required String name});

  /// Puts the list in the order of [orderedIds], which must name every major once.
  Future<AdminAnswer<List<MajorRow>>> reorderMajors(List<String> orderedIds);

  /// Retires a major (nobody is offered it any more; whoever has it keeps it), or brings it back. The last open major
  /// is refused.
  Future<AdminAnswer<List<MajorRow>>> setMajorRetired(String id, {required bool retired});

  /// Moves every student and listing of the major [id] to [intoId], and takes [id] off the list for good. A refusal
  /// names "intoId".
  Future<AdminAnswer<List<MajorRow>>> mergeMajor(String id, {required String intoId});

  // ─── Meal menu (developers) ──────────────────────────────────────────────────────────────────────────────────────
  //
  // Each change answers with the college's dishes as they are afterwards. There is no delete: switching off is the
  // removal (meal_menu_port.dart).

  /// Every dish of [collegeId], switched-off ones included, lunch first, each meal in its order.
  Future<AdminAnswer<List<MealDishRow>>> mealDishes(String collegeId);

  /// Adds a dish last on [collegeId]'s [meal] menu, served on [weekdays] (Monday 1 to Sunday 7). A refusal names
  /// "name" or "weekdays".
  Future<AdminAnswer<List<MealDishRow>>> addMealDish({
    required String collegeId,
    required MealDishMeal meal,
    required String name,
    required List<int> weekdays,
  });

  /// Renames a dish or changes its weekdays.
  Future<AdminAnswer<List<MealDishRow>>> updateMealDish(String id, {required String name, required List<int> weekdays});

  /// Switches a dish off (it leaves the menu students choose from) or on again.
  Future<AdminAnswer<List<MealDishRow>>> setMealDishActive(String id, {required bool active});

  /// Puts [collegeId]'s [meal] menu in the order of [orderedIds], which must name each of its dishes once.
  Future<AdminAnswer<List<MealDishRow>>> reorderMealDishes({
    required String collegeId,
    required MealDishMeal meal,
    required List<String> orderedIds,
  });

  // ─── Rules (developers) ─────────────────────────────────────────────────────────────────────────────────────────
  //
  // Each change answers with every rule as it is afterwards.

  Future<AdminAnswer<List<RuleRow>>> rules();

  /// Changes one rule. A value of the wrong kind or outside the rule's range is refused, naming the rule's key.
  Future<AdminAnswer<List<RuleRow>>> setRule(String key, String value);

  /// Puts one rule back to its default.
  Future<AdminAnswer<List<RuleRow>>> resetRule(String key);

  // ─── The test-data college (developers) ─────────────────────────────────────────────────────────────────────────

  Future<AdminAnswer<DemoCollegeStatus>> demoStatus();

  /// Creates the test-data college if needed and loads the seed listings into it.
  Future<AdminAnswer<DemoCollegeStatus>> populateDemo();

  /// Empties the test-data college. [confirm] must be the words [clearDemoWord], typed.
  Future<AdminAnswer<DemoCollegeStatus>> clearDemo(String confirm);

  /// Browse [collegeId] instead of your own college (read only), or pass null to go back.
  Future<AdminAnswer<DemoCollegeStatus>> setViewingCollege(String? collegeId);

  // ─── The dashboards' own log (developers) ───────────────────────────────────────────────────────────────────────

  /// The newest 50 lines, or the 50 before the line [beforeId].
  Future<AdminAnswer<List<AuditEntry>>> auditLog({String? beforeId});

  // ─── Public: no sign-in ─────────────────────────────────────────────────────────────────────────────────────────

  /// Whether LCM's server answers, and whether it can reach its database.
  Future<AdminAnswer<SystemStatus>> systemStatus();

  /// Starts a stopped database server. It asks for the start passphrase instead of a sign-in, because while the
  /// database is stopped nobody can sign in. Answers AWS's status word. Calling it again while the server is
  /// starting or running changes nothing. [passphrase] is sent and then forgotten: it is never kept or logged.
  Future<AdminAnswer<String>> startDatabase(String passphrase);
}
