// The shape of a listing (one item for sale), its seller and its optional auction. Value-equal so Riverpod works.
//
// Why every class here has `==` and `hashCode`: Riverpod decides "did this value change?" by comparing with `==`.
// Without our own `==`, Dart compares by identity (is it the very same object in memory?), so a freshly built copy
// with identical fields would count as "changed" and make every screen that watches it rebuild for nothing.
import 'package:flutter/foundation.dart';

import 'listing_categories.dart';
import 'listing_photo.dart';

/// How worn the item is. The same four steps Facebook Marketplace uses, so buyers already know what they mean.
enum ListingCondition {
  newItem('New'),
  likeNew('Like new'),
  good('Good'),
  fair('Fair');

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
    required this.classYear,
    required this.verified,
  });

  final String id;
  final String name;
  final String major;

  /// The year they graduate, e.g. 2027.
  final int classYear;
  final bool verified;

  @override
  bool operator ==(Object other) =>
      other is Seller &&
      other.id == id &&
      other.name == name &&
      other.major == major &&
      other.classYear == classYear &&
      other.verified == verified;

  @override
  int get hashCode => Object.hash(id, name, major, classYear, verified);
}

/// Auction details, present only on a listing that takes bids.
@immutable
class Auction {
  const Auction({required this.currentBid, required this.bidCount, required this.endsAt});

  /// The highest bid so far, in whole dollars.
  final int currentBid;
  final int bidCount;
  final DateTime endsAt;

  /// True while bids are still accepted at [now].
  bool isLiveAt(DateTime now) => endsAt.isAfter(now);

  @override
  bool operator ==(Object other) =>
      other is Auction &&
      other.currentBid == currentBid &&
      other.bidCount == bidCount &&
      other.endsAt == endsAt;

  @override
  int get hashCode => Object.hash(currentBid, bidCount, endsAt);
}

/// One item for sale (or a room for rent, or something given away free).
@immutable
class Listing {
  const Listing({
    required this.id,
    required this.title,
    required this.price,
    required this.category,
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
  });

  final String id;
  final String title;

  /// Whole dollars. 0 means free. Housing is per month. For an auction this is the starting price; what a buyer
  /// pays today is [currentPrice].
  final int price;
  final ListingCategory category;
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

  bool get isFree => price == 0 && auction == null;

  /// The number a buyer actually pays today: the current bid for an auction, the asking price otherwise.
  int get currentPrice => auction?.currentBid ?? price;

  @override
  bool operator ==(Object other) =>
      other is Listing &&
      other.id == id &&
      other.title == title &&
      other.price == price &&
      other.category == category &&
      other.condition == condition &&
      other.description == description &&
      other.seller == seller &&
      other.pickupSpot == pickupSpot &&
      other.postedAt == postedAt &&
      other.photoCount == photoCount &&
      listEquals(other.majors, majors) &&
      other.course == course &&
      other.auction == auction &&
      other.photo == photo;

  @override
  int get hashCode => Object.hash(
        id,
        title,
        price,
        category,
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
      );

  @override
  String toString() => 'Listing($id, $title)';
}
