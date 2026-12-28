// The practice dashboard's way to the posts of the students who can sign in to the PRACTICE copy (Yoni, Noam, the
// developer, and anyone who made an account on this phone), as an interface the dashboard owns, the same way
// ratings_port.dart reaches the practice ratings (export F, 2026-12-28).
//
// Why it is needed: the rest of the dashboard's listings, services and Looking For posts are its own invention, so
// taking one down changed nothing a student could see. These are the real ones: a listing taken down here is off the
// practice Home at once, its seller is told in the bell, and its page says who took it down. The dashboard is a FRAME
// and may not import a world (AGENTS.md rule 7), so the router (core/router/app_router.dart) hands it in.
//
// The dashboard asks its own questions first (who may do this, is the auction still taking bids, was the title typed);
// the port only does it, tells the student as the server would, and keeps the worlds in step.
import 'admin_api.dart' show reviewReasonMax, reviewReasonMin;
import 'admin_models.dart';

/// Which kind of post a call is about.
enum StudentPostKind { listing, service, request }

/// What the server says to a reason that is too short or too long, for taking down (a Looking For post: closing) or,
/// with [deleted], deleting a post of this [kind]. The practice stand-in's only: the live dashboard shows what the
/// server sends.
String postReasonRule(StudentPostKind kind, {required bool deleted}) {
  final (String thing, String done, String reader) = switch (kind) {
    StudentPostKind.listing => ('listing', 'taken down', 'Its seller'),
    StudentPostKind.service => ('service', 'taken down', 'Its owner'),
    StudentPostKind.request => ('post', 'closed', 'The student who posted it'),
  };
  return 'Say in $reviewReasonMin to $reviewReasonMax characters why the $thing is ${deleted ? 'deleted' : done}. '
      '$reader will read it.';
}

/// A listing of such a student, in the dashboard's plain values.
typedef StudentListing = ({
  String id,
  String title,
  String sellerId,
  String sellerUsername,
  String collegeId,
  AdminSaleKind sale,
  int? priceCents,
  int conversations,
  DateTime createdAt,
  DateTime? unlistedAt,

  /// An auction's: how many bids it has, and whether it still takes them. Null and false for any other listing.
  int? bidCount,
  bool auctionOpen,
});

typedef StudentService = ({
  String id,
  String name,
  String ownerId,
  String ownerUsername,
  String collegeId,
  String categorySlug,
  String categoryName,
  ServiceState state,
  int conversations,

  /// What goes with it when it is deleted for good: the bookmarks its owner was told of, and its ratings, removed ones
  /// included.
  int bookmarks,
  int ratings,
  DateTime createdAt,
  DateTime? unlistedAt,
});

typedef StudentRequest = ({
  String id,
  String title,
  String requesterId,
  String requesterUsername,
  String collegeId,
  String categorySlug,
  String categoryName,
  int budgetCents,
  RequestState state,
  int claims,
  int conversations,
  DateTime createdAt,
  DateTime expiresAt,
});

abstract interface class DemoStudentPostsPort {
  /// Every listing of theirs that is not gone for good.
  List<StudentListing> listings();

  /// Their services that are on the Service Hub or were taken down. (One that waits for review, or was turned down, is
  /// on the practice copy's own review page.)
  List<StudentService> services();

  /// Their Looking For posts, whatever their state.
  List<StudentRequest> requests();

  /// Staff take the post [id] down (a Looking For post: close it). Its owner is told, with the [reason] staff typed,
  /// unless [byId] is its owner.
  void takeDown(StudentPostKind kind, String id, {required String byId, required String reason});

  /// Staff put the listing or service [id] back. What its owner was told goes.
  void putBack(StudentPostKind kind, String id);

  /// Staff delete the post [id] for good, with the chats and the notices about it, and a service's ratings. Its owner
  /// is told, with the [reason] staff typed, if it was still up, or if they knew that staff took it down or canceled
  /// its auction, unless [byId] is its owner. (With its owner's whole account nobody is told, and there is no reason.)
  void delete(StudentPostKind kind, String id, {required String byId, String? reason});

  /// Staff cancel the open auction of the listing [id]: it is off the board, and its seller and everyone who bid on it
  /// are told so. [sellerReason] is for the seller alone; null when there is none for them to read.
  void cancelAuction(String id, {String? sellerReason});

  /// The Rules page's "Days before a Looking For post ends that its owner is warned" is now [days].
  void expiryWarningChanged(int days);
}
