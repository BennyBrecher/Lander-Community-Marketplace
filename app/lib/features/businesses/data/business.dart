// The shape of a business: a student-run service on the corkboard (a barber, a tailor...). Never an item for sale.
//
// Businesses and listings are two separate worlds: this folder never imports lib/features/listings, and listings
// never import it (test/data_boundary_test.dart fails the test run if either happens).
//
// SRS 3.4 (slice 3): a service has an OWNER (an account id), a COLLEGE (its "tenant"), and a STATUS. A new service
// waits for an admin's review before it goes on the Service Hub; the owner can later delist it, and it then stays
// openable from bookmarks for 30 days before it is gone for good.
import 'package:flutter/foundation.dart';

/// A kind of business: what the Service Hub's chips, its label strips and the service form offer.
///
/// The PRACTICE copy has seven of its own, fixed in code: the kinds the proposal names (barbers, tailoring and
/// sewing, sandwiches and food, tech repair, book binding), plus two more that are clearly businesses: tutoring, and
/// sukkah building (the one service the WhatsApp group actually asked for; a sukkah is the temporary hut built for
/// the Sukkot holiday). They are [values], in that order.
///
/// The SERVER build has none of its own: its kinds are the server's categories of kind "service", which a developer
/// can rename, reorder, add or retire on the dashboard (server_services.dart fetches them; serviceCategoriesProvider
/// in businesses_providers.dart hands out whichever list the build uses). The same way the listings stopped using
/// built-in buckets, but in this world's own code (AGENTS.md rule 7).
///
/// It was an enum until the server build connected services (2026-12-15); it is a value now so that a category can
/// come from the server. Two categories with the same parts are equal.
@immutable
class BusinessCategory {
  const BusinessCategory._(this.name, this.label, this.order) : serverId = null;

  /// One of the server's service categories: [name] is its slug ("barber-grooming"), which never changes; [label]
  /// its name as students see it; [order] its place among the others.
  const BusinessCategory.fromServer({
    required int id,
    required this.name,
    required this.label,
    required this.order,
  }) : serverId = id;

  static const BusinessCategory barbers = BusinessCategory._('barbers', 'Barbers', 0);
  static const BusinessCategory tailoring = BusinessCategory._('tailoring', 'Tailoring & sewing', 1);
  static const BusinessCategory food = BusinessCategory._('food', 'Sandwiches & food', 2);
  static const BusinessCategory techRepair = BusinessCategory._('techRepair', 'Tech repair', 3);
  static const BusinessCategory bookBinding = BusinessCategory._('bookBinding', 'Book binding', 4);
  static const BusinessCategory tutoring = BusinessCategory._('tutoring', 'Tutoring', 5);
  static const BusinessCategory sukkahBuilding = BusinessCategory._('sukkahBuilding', 'Sukkah building', 6);

  /// The practice copy's seven, in their order.
  static const List<BusinessCategory> values = <BusinessCategory>[
    barbers,
    tailoring,
    food,
    techRepair,
    bookBinding,
    tutoring,
    sukkahBuilding,
  ];

  /// The fixed name the code uses: the practice category's own name, or the server category's slug.
  final String name;

  /// What students see ("Barbers").
  final String label;

  /// Where it goes among the others: smaller first.
  final int order;

  /// The server's id for it, which the service form sends; null for a practice category.
  final int? serverId;

  @override
  bool operator ==(Object other) =>
      other is BusinessCategory &&
      other.name == name &&
      other.label == label &&
      other.order == order &&
      other.serverId == serverId;

  @override
  int get hashCode => Object.hash(name, label, order, serverId);

  @override
  String toString() => 'BusinessCategory($name)';
}

/// The categories [businesses] are filed under, each once, in the categories' own order. The Service Hub groups its
/// cards by these, so an empty category is left out.
List<BusinessCategory> categoriesOf(Iterable<Business> businesses) {
  final List<BusinessCategory> found = <BusinessCategory>[];
  for (final Business b in businesses) {
    if (!found.contains(b.category)) found.add(b.category);
  }
  return categoriesInOrder(found);
}

/// [categories] by their place; two with the same place keep the order they came in.
List<BusinessCategory> categoriesInOrder(List<BusinessCategory> categories) {
  final List<(int, BusinessCategory)> numbered = <(int, BusinessCategory)>[
    for (int i = 0; i < categories.length; i++) (i, categories[i]),
  ]..sort(((int, BusinessCategory) a, (int, BusinessCategory) b) {
      final int byPlace = a.$2.order.compareTo(b.$2.order);
      return byPlace != 0 ? byPlace : a.$1.compareTo(b.$1);
    });
  return List<BusinessCategory>.unmodifiable(<BusinessCategory>[
    for (final (int, BusinessCategory) n in numbered) n.$2,
  ]);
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
    this.takenDownByStaff = false,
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
  /// a recommendation and vouching is how services are found today. No screen shows the number; it only orders the
  /// practice board (most-vouched first). The server has no vouches: there it is the service's rating count, the
  /// students who chatted with the owner and then rated it, which is also what the server orders the hub by.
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

  /// True when LCM staff unlisted it, not its owner. Only the owner is ever told (the server sends it to nobody
  /// else), and only while it is unlisted: its page then says so instead of "You unlisted this service".
  final bool takenDownByStaff;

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
  /// status (and the reason), delisting the status and [unlistedAt]. [clearReviewNote] removes the reason, and
  /// [clearUnlisted] everything of a take-down (LCM staff put it back).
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
    bool? takenDownByStaff,
    bool clearUnlisted = false,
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
        unlistedAt: clearUnlisted ? null : (unlistedAt ?? this.unlistedAt),
        reviewNote: clearReviewNote ? null : (reviewNote ?? this.reviewNote),
        takenDownByStaff: !clearUnlisted && (takenDownByStaff ?? this.takenDownByStaff),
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
      other.reviewNote == reviewNote &&
      other.takenDownByStaff == takenDownByStaff;

  @override
  int get hashCode => Object.hash(id, name, category, ownerId, ownerName, classYear, tenantId, description, priceNote,
      hours, area, vouchCount, status, createdAt, unlistedAt, reviewNote, takenDownByStaff);

  @override
  String toString() => 'Business($id, $name, ${status.name})';
}
