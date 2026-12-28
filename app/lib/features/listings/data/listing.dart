// The shape of a listing (one item for sale), its seller and its optional auction. Value-equal so Riverpod works.
// Since SRS slice 2 a listing also says which college it belongs to, whether it can still be found (SRS 3.2,
// Removing an Item Listing), and how it is sold (Price, Free or Auction).
//
// Why every class here has `==` and `hashCode`: Riverpod decides "did this value change?" by comparing with `==`.
// Without our own `==`, Dart compares by identity (is it the very same object in memory?), so a freshly built copy
// with identical fields would count as "changed" and make every screen that watches it rebuild for nothing.
import 'package:flutter/foundation.dart';

import '../../auth/data/ratings.dart';
import '../../auth/data/tenants.dart';
import 'listing_photo.dart';

/// How a listing is sold (SRS 3.2, item 4: a regular price, free, or auction style). The post form's switch and the
/// filter sheet's format chips both read this list, in this order.
enum SaleFormat {
  priced('Price', 'Priced'),
  free('Free', 'Free'),
  auction('Auction', 'Auction');

  const SaleFormat(this.formLabel, this.filterLabel);

  /// The word on the post form's switch: "Price · Free · Auction".
  final String formLabel;

  /// The word on a filter chip, as the SRS's filter list says it: "Priced", "Free", "Auction".
  final String filterLabel;
}

/// Whether a listing can still be found (SRS 3.2). A deleted listing is not wiped at once: it turns Unbrowsable,
/// leaves Home and search, and stays openable from bookmarks for [bookmarkWindow].
enum ListingStatus {
  available('Available'),
  unbrowsable('Unbrowsable');

  const ListingStatus(this.label);

  final String label;
}

/// How long a deleted listing stays in other students' bookmarks before it is gone for good (SRS 3.2: 30 days, so
/// a bookmark used as a shopping list never empties silently).
const Duration bookmarkWindow = Duration(days: 30);

/// The smallest step between two bids when the seller does not choose one: $1 (the owner's choice, 2026-12-28; it was
/// $5). The auction form starts at it.
const int defaultBidIncrease = 1;

/// How worn the item is, best first: the order the chips show in. The first four are the steps Facebook Marketplace
/// uses, so buyers already know what they mean; the fifth is LCM's own (SDD 5.3).
enum ListingCondition {
  newItem('New'),
  likeNew('Like new'),
  good('Good'),
  fair('Fair'),
  worn('Worn');

  const ListingCondition(this.label);

  final String label;
}

/// The student selling. [verified] = their Lander account was confirmed (the app's trust badge).
@immutable
class Seller {
  const Seller({
    required this.id,
    required this.name,
    required this.major,
    required this.verified,
    this.classYear,
    this.rating,
  });

  final String id;
  final String name;
  final String major;

  /// The year they graduate, e.g. 2027, or null when unknown (the create-an-account wizard does not ask it).
  final int? classYear;
  final bool verified;

  /// Their rating as a person, as the server sent it with the listing (server build only; the demo build reads it
  /// where every screen reads a person's rating, features/auth/data/ratings.dart). Null when the answer carried
  /// none, or nobody rated them.
  final RatingSummary? rating;

  /// The same seller with another major.
  Seller withMajor(String major) =>
      Seller(id: id, name: name, major: major, verified: verified, classYear: classYear, rating: rating);

  @override
  bool operator ==(Object other) =>
      other is Seller &&
      other.id == id &&
      other.name == name &&
      other.major == major &&
      other.classYear == classYear &&
      other.verified == verified &&
      other.rating == rating;

  @override
  int get hashCode => Object.hash(id, name, major, classYear, verified, rating);
}

/// What LCM last said about the auction.
enum AuctionState { open, ended, canceled }

/// Auction details, present only on a listing that takes bids.
@immutable
class Auction {
  const Auction({
    required this.currentBid,
    required this.bidCount,
    required this.endsAt,
    this.minIncrease = defaultBidIncrease,
    this.id,
    this.state = AuctionState.open,
    this.recorded = false,
    this.leading = false,
    this.bidByMe = false,
    this.wonByMe = false,
    this.winnerName,
    this.chatId,
    this.floor,
  });

  /// The highest bid so far, in whole dollars. Before anyone bids it is the starting bid.
  final int currentBid;
  final int bidCount;
  final DateTime endsAt;

  /// The least a new bid must add to the top bid, in whole dollars. The seller sets it (SRS 3.2, "configurable
  /// minimum-bid-increase").
  final int minIncrease;

  /// The server's auction id. Null until the listing was read in full (a card's short row carries none), and in the
  /// practice copy.
  final String? id;
  final AuctionState state;

  /// LCM has stored the end: the result below is final.
  final bool recorded;

  /// The signed-in student has the top bid (only while it is live).
  final bool leading;

  /// The signed-in student has bid on it.
  final bool bidByMe;

  /// The signed-in student won it.
  final bool wonByMe;

  /// Who won. For the seller only, once it is [recorded].
  final String? winnerName;

  /// The chat about the listing between the seller and the winner. For those two only.
  final String? chatId;

  /// The server's lowest next bid, in whole dollars. Null: worked out from [minIncrease] (nextBidFloor in
  /// listing_words.dart).
  final int? floor;

  /// True while bids are still accepted at [now].
  bool isLiveAt(DateTime now) => state == AuctionState.open && endsAt.isAfter(now);

  /// The same auction with a new top bid: one more bid, at [amount].
  Auction withBid(int amount) => copyWith(currentBid: amount, bidCount: bidCount + 1);

  /// The same auction with the given parts changed.
  Auction copyWith({
    int? currentBid,
    int? bidCount,
    DateTime? endsAt,
    int? minIncrease,
    String? id,
    AuctionState? state,
    bool? recorded,
    bool? leading,
    bool? bidByMe,
    bool? wonByMe,
    String? winnerName,
    String? chatId,
    int? floor,
  }) =>
      Auction(
        currentBid: currentBid ?? this.currentBid,
        bidCount: bidCount ?? this.bidCount,
        endsAt: endsAt ?? this.endsAt,
        minIncrease: minIncrease ?? this.minIncrease,
        id: id ?? this.id,
        state: state ?? this.state,
        recorded: recorded ?? this.recorded,
        leading: leading ?? this.leading,
        bidByMe: bidByMe ?? this.bidByMe,
        wonByMe: wonByMe ?? this.wonByMe,
        winnerName: winnerName ?? this.winnerName,
        chatId: chatId ?? this.chatId,
        floor: floor ?? this.floor,
      );

  @override
  bool operator ==(Object other) =>
      other is Auction &&
      other.currentBid == currentBid &&
      other.bidCount == bidCount &&
      other.endsAt == endsAt &&
      other.minIncrease == minIncrease &&
      other.id == id &&
      other.state == state &&
      other.recorded == recorded &&
      other.leading == leading &&
      other.bidByMe == bidByMe &&
      other.wonByMe == wonByMe &&
      other.winnerName == winnerName &&
      other.chatId == chatId &&
      other.floor == floor;

  @override
  int get hashCode => Object.hash(
        currentBid,
        bidCount,
        endsAt,
        minIncrease,
        id,
        state,
        recorded,
        leading,
        bidByMe,
        wonByMe,
        winnerName,
        chatId,
        floor,
      );
}

/// One item for sale (or a room for rent, or something given away free).
@immutable
class Listing {
  const Listing({
    required this.id,
    required this.title,
    required this.price,
    required this.categorySlug,
    required this.condition,
    required this.description,
    required this.seller,
    required this.pickupSpot,
    required this.postedAt,
    required this.photoCount,
    this.majors = const <String>[],
    this.course,
    this.auction,
    this.photo,
    this.tenantId = landerCollegeId,
    this.status = ListingStatus.available,
    this.removedAt,
    this.takenDownByStaff = false,
  });

  final String id;
  final String title;

  /// Whole dollars. 0 means free. Housing is per month. For an auction this is the starting price; what a buyer
  /// pays today is [currentPrice].
  final int price;
  /// The slug of the category it is filed under (category_catalog.dart): a top-level category, or one of its
  /// children. Its name is looked up in the catalog each time it is shown, so a rename never touches a listing.
  final String categorySlug;
  final ListingCondition condition;
  final String description;
  final Seller seller;

  /// Where buyer and seller meet: always a public spot near campus, never a home address.
  final String pickupSpot;
  final DateTime postedAt;

  /// How many photos the listing has. The demo listings count photos they do not carry; LCM draws a picture for
  /// them instead (tiles/). A listing posted with a photo counts 1.
  final int photoCount;

  /// Majors this item is useful for. Drives the "major" filter the proposal asks for.
  final List<String> majors;

  /// Textbooks only: the course it is used in, e.g. "MCON 251".
  final String? course;

  /// Present only when the listing takes bids.
  final Auction? auction;

  /// The photo the seller chose, shown in place of the drawn picture. Null = LCM draws one.
  final ListingPhoto? photo;

  /// The college the listing belongs to (SRS 1.2: one code base, many colleges). A student only ever finds
  /// listings from their own college.
  final String tenantId;

  /// Available, or Unbrowsable once the seller deleted it.
  final ListingStatus status;

  /// When the seller deleted it, or null while it is up. The 30-day bookmark window counts from here. (The server
  /// build works it back from the day the server says it deletes the listing, so the days left are the server's.)
  final DateTime? removedAt;

  /// True when LCM staff took it down, not its seller. Only the seller is ever told (the server sends it to nobody
  /// else), and only while it is down: its page then says so instead of "You deleted this listing".
  final bool takenDownByStaff;

  bool get isFree => price == 0 && auction == null;

  /// How it is sold: an auction, free, or a regular price.
  SaleFormat get format => auction != null
      ? SaleFormat.auction
      : price == 0
          ? SaleFormat.free
          : SaleFormat.priced;

  /// True while it can be found by browsing and search.
  bool get isAvailable => status == ListingStatus.available;

  /// True once a deleted listing has been gone longer than the bookmark window: from then on it is treated as
  /// deleted for good, and nothing shows it, not even a bookmark.
  bool isPurgedAt(DateTime now) => removedAt != null && !now.isBefore(removedAt!.add(bookmarkWindow));

  /// Whole days a deleted listing has left in bookmarks at [now], counting a part day as a day: 30 just after it
  /// was deleted, 1 on its last day.
  int daysLeftInBookmarks(DateTime now) {
    final DateTime? removed = removedAt;
    if (removed == null) return 0;
    final Duration left = removed.add(bookmarkWindow).difference(now);
    if (left <= Duration.zero) return 0;
    return (left.inMinutes / Duration.minutesPerDay).ceil();
  }

  /// The number a buyer actually pays today: the current bid for an auction, the asking price otherwise.
  int get currentPrice => auction?.currentBid ?? price;

  /// The same listing with the given parts changed. Used by the writes: a bid changes the auction, deleting
  /// changes the status and stamps [removedAt]. [seller] and [majors] are for a major that has a new name.
  Listing copyWith({
    Auction? auction,
    ListingStatus? status,
    DateTime? removedAt,
    bool? takenDownByStaff,
    Seller? seller,
    List<String>? majors,
  }) =>
      Listing(
        id: id,
        title: title,
        price: price,
        categorySlug: categorySlug,
        condition: condition,
        description: description,
        seller: seller ?? this.seller,
        pickupSpot: pickupSpot,
        postedAt: postedAt,
        photoCount: photoCount,
        majors: majors ?? this.majors,
        course: course,
        auction: auction ?? this.auction,
        photo: photo,
        tenantId: tenantId,
        status: status ?? this.status,
        removedAt: removedAt ?? this.removedAt,
        takenDownByStaff: takenDownByStaff ?? this.takenDownByStaff,
      );

  /// The same listing back on the board, as LCM staff put it back: nothing of its take-down is left on it.
  Listing putBack() => Listing(
        id: id,
        title: title,
        price: price,
        categorySlug: categorySlug,
        condition: condition,
        description: description,
        seller: seller,
        pickupSpot: pickupSpot,
        postedAt: postedAt,
        photoCount: photoCount,
        majors: majors,
        course: course,
        auction: auction,
        photo: photo,
        tenantId: tenantId,
      );

  @override
  bool operator ==(Object other) =>
      other is Listing &&
      other.id == id &&
      other.title == title &&
      other.price == price &&
      other.categorySlug == categorySlug &&
      other.condition == condition &&
      other.description == description &&
      other.seller == seller &&
      other.pickupSpot == pickupSpot &&
      other.postedAt == postedAt &&
      other.photoCount == photoCount &&
      listEquals(other.majors, majors) &&
      other.course == course &&
      other.auction == auction &&
      other.photo == photo &&
      other.tenantId == tenantId &&
      other.status == status &&
      other.removedAt == removedAt &&
      other.takenDownByStaff == takenDownByStaff;

  @override
  int get hashCode => Object.hash(
        id,
        title,
        price,
        categorySlug,
        condition,
        description,
        seller,
        pickupSpot,
        postedAt,
        photoCount,
        Object.hashAll(majors),
        course,
        auction,
        photo,
        tenantId,
        status,
        removedAt,
        takenDownByStaff,
      );

  @override
  String toString() => 'Listing($id, $title)';
}
