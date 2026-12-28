// Unit tests for the time an auction is counted by: the shared tick (U5) and the server's clock (U6).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_clock.dart';

import '../../support/test_container.dart';

void main() {
  test('U5: an end 80 seconds away gives a tick in 20 seconds, then one a second', () {
    final DateTime end = testNow.add(const Duration(seconds: 80));
    expect(ListingsNow.delayUntilNextTick(testNow, end), const Duration(seconds: 20));
    final DateTime lastMinute = testNow.add(const Duration(seconds: 20));
    expect(ListingsNow.delayUntilNextTick(lastMinute, end), const Duration(seconds: 1));
    expect(
      ListingsNow.delayUntilNextTick(lastMinute.add(const Duration(seconds: 1)), end),
      const Duration(seconds: 1),
    );
    // The next full minute when that comes first.
    expect(
      ListingsNow.delayUntilNextTick(testNow.add(const Duration(seconds: 50)), testNow.add(const Duration(minutes: 5))),
      const Duration(seconds: 10),
    );
  });

  group('U6: ServerClock.note', () {
    test('a server 5 minutes ahead moves the offset; a change under a second does not', () async {
      final ProviderContainer c = await makeContainer();
      final ServerClock clock = c.read(serverClockProvider.notifier);
      expect(c.read(serverClockProvider), Duration.zero);

      clock.note(testNow.add(const Duration(minutes: 5)), took: Duration.zero);
      expect(c.read(serverClockProvider), const Duration(minutes: 5));

      clock.note(testNow.add(const Duration(minutes: 5, milliseconds: 999)), took: Duration.zero);
      expect(c.read(serverClockProvider), const Duration(minutes: 5));
      clock.note(testNow.add(const Duration(minutes: 4, seconds: 59)), took: Duration.zero);
      expect(c.read(serverClockProvider), const Duration(minutes: 4, seconds: 59));
    });

    test('it counts from the moment of sending, and an older server\'s answer without a time changes nothing', () async {
      final ProviderContainer c = await makeContainer();
      final ServerClock clock = c.read(serverClockProvider.notifier);
      // The clocks agree and the answer took 3 seconds: the server stamped it as it was sent, at the earliest.
      clock.note(testNow, took: const Duration(seconds: 3));
      expect(c.read(serverClockProvider), const Duration(seconds: 3));
      clock.note(null, took: const Duration(minutes: 1));
      expect(c.read(serverClockProvider), const Duration(seconds: 3));
    });
  });
}
