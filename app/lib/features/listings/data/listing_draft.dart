// A listing that is still being written on the post form: what has been filled in so far, what is still missing,
// and how to turn it into a real Listing. Plain data, no UI.
//
// Keeping the rules here (and not inside the form) means a test can check "is this ready to post?" without
// drawing a screen.
import 'package:flutter/foundation.dart';

import 'listing.dart';
import 'listing_categories.dart';
import 'listing_photo.dart';

/// How a listing is sold.
enum SaleKind {
  /// One price. The buyer messages the seller.
  fixed('Fixed price'),

  /// Buyers bid until a closing time.
  auction('Auction');

  const SaleKind(this.label);

  final String label;
}

/// How long an auction runs. A short list to choose from is quicker on a phone than a date picker.
enum AuctionLength {
  sixHours('6 hours', Duration(hours: 6)),
  oneDay('1 day', Duration(days: 1)),
  threeDays('3 days', Duration(days: 3)),
  oneWeek('1 week', Duration(days: 7));

  const AuctionLength(this.label, this.duration);

  final String label;
  final Duration duration;
}

/// The longest a title may be (spec 4.7).
const int titleMaxLength = 80;

/// What the form holds. Every change makes a NEW draft (`copyWith`), so Flutter can tell that something changed.
@immutable
class ListingDraft {
  const ListingDraft({
    this.title = '',
    this.category,
    this.condition = ListingCondition.good,
    this.saleKind = SaleKind.fixed,
    this.priceText = '',
    this.free = false,
    this.auctionLength = AuctionLength.oneDay,
    this.course = '',
    this.majors = const <String>{},
    this.pickupSpot,
    this.description = '',
    this.photo,
  });

  final String title;

  /// Null until the student picks one.
  final ListingCategory? category;
  final ListingCondition condition;
  final SaleKind saleKind;

  /// The price exactly as typed. For an auction it is the starting bid.
  final String priceText;

  /// True when the item is given away. An auction cannot be free.
  final bool free;
  final AuctionLength auctionLength;
  final String course;
  final Set<String> majors;

  /// Null until the student picks one; the listing then uses the first public spot on the list.
  final String? pickupSpot;
  final String description;

  /// The photo chosen from the phone's library, or null for "let LCM draw one".
  final ListingPhoto? photo;

  /// The form filled in from an existing listing, for editing it. An auction keeps its kind and shows its
  /// starting price; a free item comes back with the Free switch on.
  factory ListingDraft.fromListing(Listing listing) => ListingDraft(
        title: listing.title,
        category: listing.category,
        condition: listing.condition,
        saleKind: listing.auction == null ? SaleKind.fixed : SaleKind.auction,
        priceText: listing.price == 0 ? '' : '${listing.price}',
        free: listing.isFree,
        course: listing.course ?? '',
        majors: Set<String>.of(listing.majors),
        pickupSpot: listing.pickupSpot,
        description: listing.description,
        photo: listing.photo,
      );

  bool get isAuction => saleKind == SaleKind.auction;

  /// True when the item costs nothing: the Free switch is on and it is not an auction.
  bool get isFree => free && !isAuction;

  /// The typed price as whole dollars, or null when it is not a usable number. "$12", "12.00" and " 12 " all
  /// give 12. A price of zero is not accepted here: that is what the Free switch is for.
  int? get price {
    final String digits = priceText.trim().replaceAll(RegExp(r'[$,\s]'), '');
    if (digits.isEmpty) return null;
    final double? value = double.tryParse(digits);
    if (value == null || value <= 0 || value > 100000) return null;
    return value.round();
  }

  /// What is still needed before the listing can be posted, in the order the form shows it. Empty = ready.
  List<String> get missing => <String>[
        if (title.trim().isEmpty) 'a title',
        if (category == null) 'a category',
        if (!isFree && price == null) isAuction ? 'a starting bid' : 'a price, or Free',
      ];

  bool get isReady => missing.isEmpty;

  /// "Still needed: a title, a category and a price, or Free." Empty when nothing is missing.
  String get missingSentence {
    final List<String> parts = missing;
    if (parts.isEmpty) return '';
    if (parts.length == 1) return 'Still needed: ${parts.single}.';
    return 'Still needed: ${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}.';
  }

  /// The finished listing. Call only when [isReady]. [pickupFallback] is used when no spot was picked.
  /// [postedAt] keeps an edited listing's original posting time; a new listing is posted at [now].
  Listing toListing({
    required String id,
    required Seller seller,
    required DateTime now,
    required String pickupFallback,
    DateTime? postedAt,
  }) {
    assert(isReady, 'toListing was called on a draft that is missing: $missing');
    final int amount = isFree ? 0 : price!;
    final String trimmedCourse = course.trim();
    return Listing(
      id: id,
      title: title.trim(),
      price: amount,
      category: category!,
      condition: condition,
      description: description.trim(),
      seller: seller,
      pickupSpot: pickupSpot ?? pickupFallback,
      postedAt: postedAt ?? now,
      photoCount: photo == null ? 0 : 1,
      photo: photo,
      majors: majors.toList()..sort(),
      course: trimmedCourse.isEmpty ? null : trimmedCourse.toUpperCase(),
      // A new auction opens at its starting bid with nobody bidding yet.
      auction: isAuction ? Auction(currentBid: amount, bidCount: 0, endsAt: now.add(auctionLength.duration)) : null,
    );
  }

  ListingDraft copyWith({
    String? title,
    ListingCategory? category,
    ListingCondition? condition,
    SaleKind? saleKind,
    String? priceText,
    bool? free,
    AuctionLength? auctionLength,
    String? course,
    Set<String>? majors,
    String? pickupSpot,
    String? description,
    ListingPhoto? photo,
    bool removePhoto = false,
  }) =>
      ListingDraft(
        title: title ?? this.title,
        category: category ?? this.category,
        condition: condition ?? this.condition,
        saleKind: saleKind ?? this.saleKind,
        priceText: priceText ?? this.priceText,
        free: free ?? this.free,
        auctionLength: auctionLength ?? this.auctionLength,
        course: course ?? this.course,
        majors: majors ?? this.majors,
        pickupSpot: pickupSpot ?? this.pickupSpot,
        description: description ?? this.description,
        // A null photo means "not changing it", so taking the photo off needs its own flag.
        photo: removePhoto ? null : (photo ?? this.photo),
      );

  @override
  bool operator ==(Object other) =>
      other is ListingDraft &&
      other.title == title &&
      other.category == category &&
      other.condition == condition &&
      other.saleKind == saleKind &&
      other.priceText == priceText &&
      other.free == free &&
      other.auctionLength == auctionLength &&
      other.course == course &&
      setEquals(other.majors, majors) &&
      other.pickupSpot == pickupSpot &&
      other.description == description &&
      other.photo == photo;

  @override
  int get hashCode => Object.hash(
        title,
        category,
        condition,
        saleKind,
        priceText,
        free,
        auctionLength,
        course,
        Object.hashAllUnordered(majors),
        pickupSpot,
        description,
        photo,
      );
}
