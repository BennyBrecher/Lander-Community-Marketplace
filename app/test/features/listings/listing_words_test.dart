// Unit tests for the words LCM uses for time, bids and prices on a listing.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/listings/data/demo_listings.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_words.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';

import '../../support/test_container.dart';

void main() {
  test('a one- or two-letter last word is tied to the word before it, so a line break never strands it', () {
    expect(keepLastWordAttached('Wool winter coat, size M'), 'Wool winter coat, size\u00A0M');
    expect(keepLastWordAttached('Twin XL'), 'Twin\u00A0XL');
    // A longer last word, or a single word, is left as it is.
    expect(keepLastWordAttached('Keurig K-Mini coffee maker'), 'Keurig K-Mini coffee maker');
    expect(keepLastWordAttached('Bike'), 'Bike');
  });

  test('a countdown is in whole units, with seconds only inside the last minute', () {
    expect(countdownWords(const Duration(days: 2, hours: 5, minutes: 30)), '2d 5h');
    expect(countdownWords(const Duration(hours: 2, minutes: 14, seconds: 59)), '2h 14m');
    expect(countdownWords(const Duration(hours: 1)), '1h 0m');
    expect(countdownWords(const Duration(minutes: 47, seconds: 12)), '47m');
    expect(countdownWords(const Duration(seconds: 38)), '38s');
    expect(countdownWords(Duration.zero), 'Ended');
    expect(countdownWords(const Duration(minutes: -5)), 'Ended');
  });

  test('a screen reader hears the countdown in full words', () {
    expect(countdownSpoken(const Duration(hours: 2, minutes: 14)), '2 hours 14 minutes left');
    expect(countdownSpoken(const Duration(hours: 1, minutes: 1)), '1 hour 1 minute left');
    expect(countdownSpoken(const Duration(seconds: 1)), '1 second left');
    expect(countdownSpoken(Duration.zero), 'ended');
  });

  test('the time bar runs from the moment of posting to the close of bidding', () {
    final Listing fan = buildDemoListings(testNow).firstWhere((Listing l) => l.id == 'p3');
    // Posted 4 hours before launch, closes 1.2 hours after: 1.2 of 5.2 hours are left at launch.
    expect(shareOfTimeLeft(fan, testNow), closeTo(1.2 / 5.2, 0.001));
    expect(shareOfTimeLeft(fan, fan.postedAt), 1);
    expect(shareOfTimeLeft(fan, fan.auction!.endsAt), 0);
    expect(shareOfTimeLeft(fan, fan.auction!.endsAt.add(const Duration(days: 1))), 0);
    // A listing with no auction has no time bar.
    final Listing lamp = buildDemoListings(testNow).firstWhere((Listing l) => l.id == 'p2');
    expect(shareOfTimeLeft(lamp, testNow), 0);
  });

  test('"posted ... ago" counts minutes, then hours, then days', () {
    expect(postedAgo(testNow, testNow), 'Posted just now');
    expect(postedAgo(testNow.subtract(const Duration(minutes: 12)), testNow), 'Posted 12m ago');
    expect(postedAgo(testNow.subtract(const Duration(hours: 5)), testNow), 'Posted 5h ago');
    expect(postedAgo(testNow.subtract(const Duration(hours: 70)), testNow), 'Posted 2d ago');
  });

  test('the next bid is one step above the top bid', () {
    final Listing headphones = buildDemoListings(testNow).firstWhere((Listing l) => l.id == 'e1');
    expect(headphones.currentPrice, 95);
    expect(nextBidFloor(headphones), 100);
    expect(bidCountWords(0), 'No bids yet');
    expect(bidCountWords(1), '1 bid');
    expect(bidCountWords(9), '9 bids');
  });

  test('a card title drops the course code that follows the long dash, but only on a textbook', () {
    expect(titleWithoutCourse('Campbell Biology, 12th ed — BIO 101'), 'Campbell Biology, 12th ed');
    expect(titleWithoutCourse('Desk lamp with USB charging port'), 'Desk lamp with USB charging port');
    final List<Listing> all = buildDemoListings(testNow);
    expect(displayTitle(all.firstWhere((Listing l) => l.id == 't3')), 'Campbell Biology, 12th ed');
    // A room's title has a dash too, and keeps everything after it.
    expect(displayTitle(all.firstWhere((Listing l) => l.id == 'h4')), 'Roommate spot — 3BR on 73rd Ave');
  });

  group('the one shared clock', () {
    test('ticks on the minute', () {
      final DateTime at = DateTime(2026, 9, 29, 12, 0, 20, 500);
      expect(ListingsNow.delayUntilNextTick(at, null), const Duration(milliseconds: 39500));
      expect(ListingsNow.delayUntilNextTick(DateTime(2026, 9, 29, 12), null), const Duration(minutes: 1));
      // An auction that closes in two hours changes nothing: a minute is fine-grained enough.
      expect(
        ListingsNow.delayUntilNextTick(at, at.add(const Duration(hours: 2))),
        const Duration(milliseconds: 39500),
      );
    });

    test('ticks every second while an auction is inside its last minute', () {
      final DateTime at = DateTime(2026, 9, 29, 12, 0, 20);
      expect(ListingsNow.delayUntilNextTick(at, at.add(const Duration(seconds: 45))), const Duration(seconds: 1));
    });
  });
}
