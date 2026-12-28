// A countdown never shows more time than is left. Its words change on whole minutes of the time LEFT ("2m" turns
// into "1m" when 119 seconds are left), not on the clock's minutes, so what shows a countdown is redrawn at those
// moments (listings_providers.dart, CountdownNow). Before 2026-12-27 a page and a card were redrawn on the clock's
// minute only, and read "2m" with 87 seconds left.
//
// The clock here moves as the test's pretend time does, timers included: `pump(28 s)` makes it 28 seconds later, and
// a timer that fires on the way reads the time of its own firing. Nothing else happens between two looks at the page.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_words.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/listing_card.dart';

import '../../support/dashboard_driver.dart' show openAddress;
import '../../support/pump_app.dart';

const Duration _edge = Duration(milliseconds: 1);

/// The app as the demo student, with an auction of another student's that ends 147 seconds from now, and a way to
/// let time pass until a given number of seconds is left.
class _Running {
  _Running(this.tester) : _zero = tester.binding.clock.now();

  final WidgetTester tester;
  final DateTime _zero;
  late final DateTime end;

  /// The app's clock: the tests' noon, plus the pretend time that has passed.
  DateTime now() => appTestNow.add(tester.binding.clock.now().difference(_zero));

  Future<void> start() async {
    await pumpApp(tester, signedIn: true, clock: now);
    end = now().add(const Duration(seconds: 147));
    containerOf(tester).read(postedListingsProvider.notifier).add(
          Listing(
            id: 'lot',
            title: 'Oak desk',
            price: 15,
            categorySlug: 'other',
            condition: ListingCondition.good,
            description: 'Solid oak.',
            seller: const Seller(id: 'covy', name: 'Covy Stuhl', major: 'Finance', classYear: 2027, verified: true),
            pickupSpot: 'Lander lobby',
            postedAt: appTestNow.subtract(const Duration(hours: 3)),
            photoCount: 1,
            auction: Auction(currentBid: 15, bidCount: 0, endsAt: end),
          ),
        );
    await tester.pump();
  }

  /// Lets time pass until exactly [seconds] are left, and draws the frame that follows.
  Future<void> until(int seconds) => pass(end.difference(now()) - Duration(seconds: seconds));

  Future<void> pass(Duration time) async {
    await tester.pump(time);
    await tester.pump();
  }
}

void main() {
  test('the next change of a countdown\'s words is on a whole hour, minute or second of the time left', () {
    Duration? wait(Duration left) => CountdownNow.untilWordsChange(left);
    // "1m" until 60 seconds are left, and the tick lands a millisecond inside "59s".
    expect(wait(const Duration(seconds: 87)), const Duration(seconds: 27) + _edge);
    expect(wait(const Duration(minutes: 1)), _edge);
    expect(wait(const Duration(seconds: 59, milliseconds: 999)), const Duration(seconds: 1));
    expect(wait(const Duration(minutes: 47, seconds: 12)), const Duration(seconds: 12) + _edge);
    expect(wait(const Duration(hours: 2, minutes: 14, seconds: 59)), const Duration(seconds: 59) + _edge);
    // With days left the words change once an hour.
    expect(wait(const Duration(days: 2, hours: 5, minutes: 30)), const Duration(minutes: 30) + _edge);
    // Over: "Ended" never changes again.
    expect(wait(Duration.zero), isNull);
    expect(wait(const Duration(minutes: -5)), isNull);

    // At every distance: after the wait the words are the next ones, and a millisecond before it still these.
    for (final Duration left in const <Duration>[
      Duration(seconds: 1),
      Duration(seconds: 38, milliseconds: 400),
      Duration(minutes: 1),
      Duration(seconds: 87),
      Duration(seconds: 147),
      Duration(minutes: 59, seconds: 59),
      Duration(hours: 1),
      Duration(hours: 23, minutes: 59, seconds: 30),
      Duration(days: 1),
      Duration(days: 2, hours: 5, minutes: 30),
    ]) {
      final Duration after = left - wait(left)!;
      expect(countdownWords(after), isNot(countdownWords(left)), reason: '$left');
      expect(countdownWords(after + _edge), countdownWords(left), reason: '$left');
    }
  });

  testOnPhone('the page: "2m" turns into "1m" with 119 seconds left; 87 seconds left read "1m", and 28 seconds later '
      '"59s"', (WidgetTester tester) async {
    final _Running app = _Running(tester);
    await app.start();
    await openAddress(tester, RoutePaths.listing('lot'));
    String countdown() => tester.widget<Text>(find.byKey(const Key('detail-countdown'))).data!;
    expect(countdown(), '2m');

    // The whole minute of the time left, which falls in the middle of a minute of the clock.
    await app.until(120);
    expect(countdown(), '2m');
    await app.until(119);
    expect(countdown(), '1m');

    await app.until(87);
    expect(countdown(), '1m');
    await app.pass(const Duration(seconds: 28));
    expect(app.end.difference(app.now()), const Duration(seconds: 59));
    expect(countdown(), '59s');
    // And second by second from there.
    await app.pass(const Duration(seconds: 1));
    expect(countdown(), '58s');
    await app.until(1);
    expect(countdown(), '1s');
    expect(tester.takeException(), isNull);
  });

  testOnPhone('a card: the same, on the ticket of "Bids ending soon"', (WidgetTester tester) async {
    final _Running app = _Running(tester);
    await app.start();
    await openAddress(tester, RoutePaths.listingRow('auctions'));
    final Finder card = find.byWidgetPredicate((Widget w) => w is ListingCard && w.listing.id == 'lot');
    expect(card, findsOneWidget);
    Finder reads(String words) => find.descendant(of: card, matching: find.text(words));
    expect(reads('2m'), findsOneWidget);

    await app.until(119);
    expect(reads('1m'), findsOneWidget);
    expect(reads('2m'), findsNothing);

    await app.until(87);
    expect(reads('1m'), findsOneWidget);
    await app.pass(const Duration(seconds: 28));
    expect(reads('59s'), findsOneWidget);
    await app.pass(const Duration(seconds: 1));
    expect(reads('58s'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
