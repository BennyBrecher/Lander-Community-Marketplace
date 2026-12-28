// A listing that is still being written on the post form: what has been filled in so far, what is wrong or still
// missing (one plain sentence per field), and how to turn it into a real Listing. Plain data, no UI.
//
// Keeping the rules here (and not inside the form) means a test can check "is this ready to post?" without
// drawing a screen, and the pretend server (listings_providers.dart, ListingWrites) checks the very same rules.
//
// SRS 3.2 (Posting an item) asks for: a name, a description, an image, a price that is a regular price, free, or
// auction style (with a configurable minimum bid increase and a bid end date and time), a category and a
// condition. SRS 4.1.1 (form feedback): required fields are marked before posting, and a rejected field is named
// with a plain sentence while everything else typed is kept.
import 'package:flutter/foundation.dart';

import 'auction_words.dart';
import 'listing.dart';
import 'listing_photo.dart';
import 'listing_words.dart';

/// Quick choices for when bidding ends, beside the date-and-time picker. Tapping one is quicker on a phone than
/// turning the picker's wheels.
enum AuctionLength {
  sixHours('6 hours', Duration(hours: 6)),
  oneDay('1 day', Duration(days: 1)),
  threeDays('3 days', Duration(days: 3)),
  oneWeek('1 week', Duration(days: 7));

  const AuctionLength(this.label, this.duration);

  final String label;
  final Duration duration;
}

/// The soonest and the latest an auction may end, counted from the moment it is posted (Benny's open question 5;
/// the plan's default is the range the four quick choices already covered).
const Duration shortestAuction = Duration(hours: 1);
const Duration longestAuction = Duration(days: 7);

/// What the form says about an end time outside those limits: under the field when the button is pressed, and under
/// the end-time wheels at the moment they turn back from such a time.
const String endTimeLimitsWords = 'Choose an end time between 1 hour and 1 week from now.';

/// The longest a title may be (spec 4.7).
const int titleMaxLength = 80;

/// The largest minimum increase the form accepts, in dollars.
const int largestBidIncrease = 1000;

/// The fields of the form that can be wrong, in the order the form shows them. Their names are the keys an
/// Invalid outcome uses, so a problem found by the pretend server lands under the same field.
enum DraftField { title, category, format, price, increase, endTime }

/// What the form holds. Every change makes a NEW draft (`copyWith`), so Flutter can tell that something changed.
@immutable
class ListingDraft {
  const ListingDraft({
    this.title = '',
    this.categorySlug,
    this.condition = ListingCondition.good,
    this.format = SaleFormat.priced,
    this.priceText = '',
    this.increaseText = '$defaultBidIncrease',
    this.auctionLength = AuctionLength.oneDay,
    this.endsAt,
    this.course = '',
    this.majors = const <String>{},
    this.pickupSpot,
    this.description = '',
    this.photo,
  });

  final String title;

  /// The slug of the category it will be filed under: the top-level category picked, or the "Type" under it when one
  /// is picked too (category_catalog.dart). Null until the student picks one.
  final String? categorySlug;
  final ListingCondition condition;

  /// Price, Free or Auction: the three-way switch (SRS 3.2, 4A to 4C).
  final SaleFormat format;

  /// The price exactly as typed. For an auction it is the starting bid. Kept while the switch is on Free, so
  /// switching back finds it still there.
  final String priceText;

  /// The minimum bid increase exactly as typed (auctions only). Starts at $1.
  final String increaseText;

  /// The quick choice for when bidding ends, or null when an exact date and time was picked instead ([endsAt]).
  final AuctionLength? auctionLength;

  /// The exact date and time bidding ends, when one was picked (or the auction being edited already had one).
  final DateTime? endsAt;

  final String course;
  final Set<String> majors;

  /// Null until the student picks one; the listing then uses the first public spot on the list.
  final String? pickupSpot;
  final String description;

  /// The photo chosen from the phone, or null for "let LCM draw one".
  final ListingPhoto? photo;

  /// The form filled in from an existing listing, for editing it. An auction keeps its kind, its starting price,
  /// its minimum increase and its end time.
  factory ListingDraft.fromListing(Listing listing) {
    final Auction? auction = listing.auction;
    return ListingDraft(
      title: listing.title,
      categorySlug: listing.categorySlug,
      condition: listing.condition,
      format: listing.format,
      priceText: listing.price == 0 ? '' : '${listing.price}',
      increaseText: '${auction?.minIncrease ?? defaultBidIncrease}',
      auctionLength: auction == null ? AuctionLength.oneDay : null,
      endsAt: auction?.endsAt,
      course: listing.course ?? '',
      majors: Set<String>.of(listing.majors),
      pickupSpot: listing.pickupSpot,
      description: listing.description,
      photo: listing.photo,
    );
  }

  bool get isAuction => format == SaleFormat.auction;

  bool get isFree => format == SaleFormat.free;

  /// The typed price as whole dollars, or null when it is not a usable number. "$12" and " 12 " both give 12, and
  /// "1,200" gives 1200. A price of zero is not accepted here: that is what Free is for. Nor is one with a dot in it
  /// ("12.60"): LCM takes whole dollars, and reading past the dot would post a price nobody typed.
  int? get price => _wholeDollars(priceText, most: 100000);

  /// The typed minimum increase as whole dollars, or null when it is not a usable number.
  int? get increase => _wholeDollars(increaseText, most: largestBidIncrease);

  static int? _wholeDollars(String text, {required int most}) {
    if (hasCents(text)) return null;
    final String digits = text.trim().replaceAll(RegExp(r'[$,\s]'), '');
    if (digits.isEmpty) return null;
    final double? value = double.tryParse(digits);
    if (value == null || value <= 0 || value > most) return null;
    return value.round();
  }

  /// When bidding ends if the listing is posted at [now]: the picked date and time, or [now] plus the quick choice.
  DateTime endTime(DateTime now) => endsAt ?? now.add((auctionLength ?? AuctionLength.oneDay).duration);

  /// What is wrong, one plain sentence per field, in the form's order. Empty = ready to post.
  ///
  /// [now] is when it would be posted (the end time is checked against it). [editing] is the listing being edited,
  /// if any: its own end time is accepted unchanged even when it is now less than an hour away, and an auction
  /// that already has bids must stay an auction.
  Map<DraftField, String> problems({required DateTime now, Listing? editing}) {
    final Auction? before = editing?.auction;
    final Map<DraftField, String> found = <DraftField, String>{};
    if (title.trim().isEmpty) found[DraftField.title] = 'Give the item a name.';
    if (categorySlug == null) found[DraftField.category] = 'Choose a category.';
    if (before != null && before.bidCount > 0 && !isAuction) {
      found[DraftField.format] = 'This auction already has ${bidCountWords(before.bidCount)}, so it stays an auction.';
    }
    // A dot in a box for dollars gets its own sentence: the amount was typed, only not in whole dollars.
    if (format == SaleFormat.priced && price == null) {
      found[DraftField.price] =
          hasCents(priceText) ? wholeDollarsWords : 'Type a price in whole dollars, or choose Free.';
    }
    if (isAuction) {
      if (price == null) {
        found[DraftField.price] = hasCents(priceText) ? wholeDollarsWords : 'Type a starting bid in whole dollars.';
      }
      if (increase == null) {
        found[DraftField.increase] = hasCents(increaseText)
            ? wholeDollarsWords
            : 'Type a minimum bid increase between \$1 and \$$largestBidIncrease.';
      }
      final DateTime end = endTime(now);
      final bool unchanged = before != null && end == before.endsAt;
      final bool tooSoon = end.isBefore(now.add(shortestAuction));
      // A minute of slack, so "1 week" picked a moment ago still counts as within a week.
      final bool tooLate = end.isAfter(now.add(longestAuction + const Duration(minutes: 1)));
      if (!unchanged && (tooSoon || tooLate)) {
        found[DraftField.endTime] = endTimeLimitsWords;
      }
    }
    return found;
  }

  /// The short name of what is still needed in each field, for the line above the Post button.
  String _neededWords(DraftField field) => switch (field) {
        DraftField.title => 'a title',
        DraftField.category => 'a category',
        DraftField.format => 'the Auction format',
        DraftField.price => isAuction ? 'a starting bid' : 'a price, or Free',
        DraftField.increase => 'a minimum increase',
        DraftField.endTime => 'an end time',
      };

  /// What is still needed, in the form's order, as short words ("a title", "a category"). Empty = ready.
  List<String> missingAt(DateTime now, {Listing? editing}) =>
      <String>[for (final DraftField f in problems(now: now, editing: editing).keys) _neededWords(f)];

  /// "Still needed: a title, a category and a price, or Free." Empty when nothing is missing.
  String missingSentenceAt(DateTime now, {Listing? editing}) {
    final List<String> parts = missingAt(now, editing: editing);
    if (parts.isEmpty) return '';
    if (parts.length == 1) return 'Still needed: ${parts.single}.';
    return 'Still needed: ${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}.';
  }

  /// The finished listing. Call only when [problems] is empty. [pickupFallback] is used when no spot was picked.
  /// [editing] is the listing being edited: it keeps its posting time and, for an auction, its bids.
  Listing toListing({
    required String id,
    required Seller seller,
    required DateTime now,
    required String pickupFallback,
    required String tenantId,
    Listing? editing,
  }) {
    assert(problems(now: now, editing: editing).isEmpty, 'toListing was called on a draft with problems');
    final int amount = isFree ? 0 : price!;
    final String trimmedCourse = course.trim();
    final Auction? before = editing?.auction;
    final bool hasBids = before != null && before.bidCount > 0;
    return Listing(
      id: id,
      title: title.trim(),
      price: amount,
      categorySlug: categorySlug!,
      condition: condition,
      description: description.trim(),
      seller: seller,
      pickupSpot: pickupSpot ?? pickupFallback,
      postedAt: editing?.postedAt ?? now,
      photoCount: photo == null ? 0 : 1,
      photo: photo,
      majors: majors.toList()..sort(),
      course: trimmedCourse.isEmpty ? null : trimmedCourse.toUpperCase(),
      tenantId: tenantId,
      // A new auction opens at its starting bid with nobody bidding yet. An edited auction that has bids keeps
      // them: changing the starting bid then only changes what the listing says it started at.
      auction: isAuction
          ? Auction(
              currentBid: hasBids ? before.currentBid : amount,
              bidCount: hasBids ? before.bidCount : 0,
              endsAt: endTime(now),
              minIncrease: increase!,
            )
          : null,
    );
  }

  ListingDraft copyWith({
    String? title,
    String? categorySlug,
    ListingCondition? condition,
    SaleFormat? format,
    String? priceText,
    String? increaseText,
    String? course,
    Set<String>? majors,
    String? pickupSpot,
    String? description,
    ListingPhoto? photo,
    bool removePhoto = false,
  }) =>
      ListingDraft(
        title: title ?? this.title,
        categorySlug: categorySlug ?? this.categorySlug,
        condition: condition ?? this.condition,
        format: format ?? this.format,
        priceText: priceText ?? this.priceText,
        increaseText: increaseText ?? this.increaseText,
        auctionLength: auctionLength,
        endsAt: endsAt,
        course: course ?? this.course,
        majors: majors ?? this.majors,
        pickupSpot: pickupSpot ?? this.pickupSpot,
        description: description ?? this.description,
        // A null photo means "not changing it", so taking the photo off needs its own flag.
        photo: removePhoto ? null : (photo ?? this.photo),
      );

  /// The same draft ending after the quick choice [length] (and no exact date and time).
  ListingDraft endingAfter(AuctionLength length) => _withEnd(length: length, at: null);

  /// The same draft ending at the exact date and time [at].
  ListingDraft endingAt(DateTime at) => _withEnd(length: null, at: at);

  ListingDraft _withEnd({required AuctionLength? length, required DateTime? at}) => ListingDraft(
        title: title,
        categorySlug: categorySlug,
        condition: condition,
        format: format,
        priceText: priceText,
        increaseText: increaseText,
        auctionLength: length,
        endsAt: at,
        course: course,
        majors: majors,
        pickupSpot: pickupSpot,
        description: description,
        photo: photo,
      );

  @override
  bool operator ==(Object other) =>
      other is ListingDraft &&
      other.title == title &&
      other.categorySlug == categorySlug &&
      other.condition == condition &&
      other.format == format &&
      other.priceText == priceText &&
      other.increaseText == increaseText &&
      other.auctionLength == auctionLength &&
      other.endsAt == endsAt &&
      other.course == course &&
      setEquals(other.majors, majors) &&
      other.pickupSpot == pickupSpot &&
      other.description == description &&
      other.photo == photo;

  @override
  int get hashCode => Object.hash(
        title,
        categorySlug,
        condition,
        format,
        priceText,
        increaseText,
        auctionLength,
        endsAt,
        course,
        Object.hashAllUnordered(majors),
        pickupSpot,
        description,
        photo,
      );
}
