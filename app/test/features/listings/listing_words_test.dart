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

  test('the rules line of an auction: the step and the end while it runs, only the end once it is over', () {
    final DateTime now = DateTime(2026, 12, 25, 12);
    final DateTime end = DateTime(2026, 12, 27, 19, 41);
    // The words after the dot are tied with no-break spaces, so they go to the next line together.
    expect(
      auctionRulesWords(step: '\$5', over: false, end: end, now: now),
      'Bids go up by at least \$5 · ends\u00A0Sun\u00A027\u00A0Dec\u00A0at\u00A07:41\u00A0PM',
    );
    // Before the dot the spaces are ordinary: that is where a narrow phone may break the line.
    expect(
      auctionRulesWords(step: '\$5', over: false, end: end, now: now),
      startsWith('Bids go up by at least \$5 · ends'),
    );
    // Over: the step is left out. Only "PM" is tied, to the time it belongs to.
    expect(auctionRulesWords(step: '\$5', over: true, end: end, now: now), 'Ended Sun 27 Dec at 7:41\u00A0PM');
    expect(auctionRulesWords(step: null, over: true, end: end, now: now), 'Ended Sun 27 Dec at 7:41\u00A0PM');
    // The step is not known yet (the server build's short row): only when it ends.
    expect(auctionRulesWords(step: null, over: false, end: end, now: now), 'Ends Sun 27 Dec at 7:41\u00A0PM');
    expect(
      auctionRulesWords(step: null, over: false, end: DateTime(2026, 12, 25, 18, 30), now: now),
      'Ends today at 6:30\u00A0PM',
    );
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
