// The shape of a business: a student-run service on the corkboard (a barber, a tailor...). Never an item for sale.
//
// Businesses and listings are two separate worlds: this folder never imports lib/features/listings, and listings
// never import it (test/data_boundary_test.dart fails the test run if either happens).
//
// SRS 3.4 (slice 3): a service has an OWNER (an account id), a COLLEGE (its "tenant"), and a STATUS. A new service
// waits for an admin's review before it goes on the Service Hub; the owner can later delist it, and it then stays
// openable from bookmarks for 30 days before it is gone for good.
import 'package:flutter/foundation.dart';

/// The kinds of business the proposal names (barbers, tailoring and sewing, sandwiches and food, tech repair,
/// book binding), plus two more that are clearly businesses: tutoring, and sukkah building (the one service the
/// WhatsApp group actually asked for; a sukkah is the temporary hut built for the Sukkot holiday).
enum BusinessCategory {
  barbers('Barbers'),
  tailoring('Tailoring & sewing'),
  food('Sandwiches & food'),
  techRepair('Tech repair'),
  bookBinding('Book binding'),
  tutoring('Tutoring'),
  sukkahBuilding('Sukkah building');

  const BusinessCategory(this.label);

  final String label;
}

/// Where a service is in its life (SRS 3.4). Only an Available service is on the Service Hub and in search.
enum BusinessStatus {
  /// Sent by its owner, waiting in the admins' review queue ("the global service queue", SRS 3.4).
  waiting('Waiting for review'),

  /// Approved: on the Service Hub and in search for every student of its college.
  available('Available'),

  /// An admin turned it down, with a reason the owner sees. Editing it sends it back for review.
  notApproved('Not approved'),

  /// Its owner delisted it. Off the Hub and search at once; openable from bookmarks for 30 days (SRS 3.4).
  unlisted('Unlisted');

  const BusinessStatus(this.label);

  /// The status word shown to the owner and the admins.
  final String label;
}

/// How long a delisted service stays in other students' bookmarks before it is gone for good (SRS 3.4: "the next
/// 30 days"). The listings side has its own 30 days; the two worlds never share a constant.
const Duration serviceBookmarkWindow = Duration(days: 30);

/// One student-run business. The 24 on the Lander board are invented demo data; a student can add their own
/// (SRS 3.4), which then lives in the phone's memory until the app is closed.
@immutable
class Business {
  const Business({
    required this.id,
    required this.name,
    required this.category,
    required this.ownerId,
    required this.ownerName,
    required this.tenantId,
    required this.description,
    required this.priceNote,
    required this.hours,
    required this.area,
    required this.vouchCount,
    this.classYear,
    this.status = BusinessStatus.available,
    this.createdAt,
    this.unlistedAt,
    this.reviewNote,
  });

  final String id;

  /// The business's own name, e.g. "Fade Street".
  final String name;
  final BusinessCategory category;

  /// The account id of the student who runs it. Only they may edit or delist it (SRS 5.2).
  final String ownerId;

  /// The student who runs it, as other students see them.
  final String ownerName;

  /// The year the owner graduates, e.g. 2027. Missing for a student whose class year the app does not know (the
  /// SRS wizard does not ask it), and then simply not shown.
  final int? classYear;

  /// Which college ("lander") the service belongs to: a student only ever sees their own college's services, and
  /// college staff review only their own college's (SRS 1.2 and 2.3).
  final String tenantId;

  /// One or two sentences on what they do.
  final String description;

  /// Prices as the owner writes them ("$15 a cut"). Free text, because services price in many different ways.
  final String priceNote;

  /// When they work, as free text ("Sun–Thu 8–11 pm").
  final String hours;

  /// Roughly where: a campus spot or a neighborhood, never a home address. No phone numbers anywhere; contact will
  /// go through in-app messages.
  final String area;

  /// How many students vouched for it (said "they did a good job"): the WhatsApp research found that asking for
  /// a recommendation and vouching is how services are found today.
  final int vouchCount;

  /// Waiting for review, Available, Not approved or Unlisted. The demo businesses are all Available, except one
  /// waiting service per college for the admin demo.
  final BusinessStatus status;

  /// When its owner sent it from this phone (null for the demo businesses, which were "always" there).
  final DateTime? createdAt;

  /// When its owner delisted it: the start of its 30 days in bookmarks. Null while it is not delisted.
  final DateTime? unlistedAt;

  /// The reason an admin gave when turning it down (Not approved), in their words; null otherwise.
  final String? reviewNote;

  /// True while it is on the Service Hub and in search.
  bool get isAvailable => status == BusinessStatus.available;

  /// True once a delisted service has been gone longer than the bookmark window: from then on nothing shows it,
  /// not even a bookmark (SRS 3.4: "disappear from all bookmarks without a trace").
  bool isPurgedAt(DateTime now) => unlistedAt != null && !now.isBefore(unlistedAt!.add(serviceBookmarkWindow));

  /// Whole days a delisted service has left in bookmarks at [now], counting a part day as a day: 30 just after it
  /// was delisted, 1 on its last day, 0 once it is gone.
  int daysLeftInBookmarks(DateTime now) {
    final DateTime? unlisted = unlistedAt;
    if (unlisted == null) return 0;
    final Duration left = unlisted.add(serviceBookmarkWindow).difference(now);
    if (left <= Duration.zero) return 0;
    // Never more than the window itself, even when "now" was read a moment before the service was delisted.
    return (left.inMinutes / Duration.minutesPerDay).ceil().clamp(1, serviceBookmarkWindow.inDays);
  }

  /// The same business with the given parts changed. The writes use it: an edit changes the words, a review the
  /// status (and the reason), delisting the status and [unlistedAt]. [clearReviewNote] removes the reason.
  Business copyWith({
    String? name,
    BusinessCategory? category,
    String? description,
    String? priceNote,
    String? hours,
    String? area,
    BusinessStatus? status,
    DateTime? unlistedAt,
    String? reviewNote,
    bool clearReviewNote = false,
  }) =>
      Business(
        id: id,
        name: name ?? this.name,
        category: category ?? this.category,
        ownerId: ownerId,
        ownerName: ownerName,
        classYear: classYear,
        tenantId: tenantId,
        description: description ?? this.description,
        priceNote: priceNote ?? this.priceNote,
        hours: hours ?? this.hours,
        area: area ?? this.area,
        vouchCount: vouchCount,
        status: status ?? this.status,
        createdAt: createdAt,
        unlistedAt: unlistedAt ?? this.unlistedAt,
        reviewNote: clearReviewNote ? null : (reviewNote ?? this.reviewNote),
      );

  @override
  bool operator ==(Object other) =>
      other is Business &&
      other.id == id &&
      other.name == name &&
      other.category == category &&
      other.ownerId == ownerId &&
      other.ownerName == ownerName &&
      other.classYear == classYear &&
      other.tenantId == tenantId &&
      other.description == description &&
      other.priceNote == priceNote &&
      other.hours == hours &&
      other.area == area &&
      other.vouchCount == vouchCount &&
      other.status == status &&
      other.createdAt == createdAt &&
      other.unlistedAt == unlistedAt &&
      other.reviewNote == reviewNote;

  @override
  int get hashCode => Object.hash(id, name, category, ownerId, ownerName, classYear, tenantId, description, priceNote,
      hours, area, vouchCount, status, createdAt, unlistedAt, reviewNote);

  @override
  String toString() => 'Business($id, $name, ${status.name})';
}
