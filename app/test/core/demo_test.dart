// Unit tests for the demo stand-ins (core/demo/): the four request outcomes and their sentences, the pretend
// connection, and the clock that can jump ahead 31 days. SRS 4.4 (request outcomes, connection failure), 6.2
// (network filter), 3.2 (the 30-day bookmark window).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/demo/outcome.dart';

void main() {
  test('a failure says what did not happen, that the entries are kept, and to try again', () {
    expect(
      const Failed(FailureReason.noConnection).sentence('Not posted'),
      "Not posted: LCM can't reach its server from this network. Your entries are kept. Try again.",
    );
    expect(
      const Failed(FailureReason.serviceDown).sentence('Not saved'),
      'Not saved: LCM did not answer. Your entries are kept. Try again.',
    );
  });

  test('a network filter gets its own sentence, naming the filter and what to try (SRS 6.2)', () {
    expect(
      const Failed(FailureReason.filtered).sentence('Not posted'),
      'Not posted: this network appears to block LCM. Try another network, such as mobile data.',
    );
  });

  test('only Succeeded counts as success', () {
    expect(const Succeeded().succeeded, isTrue);
    expect(const Succeeded(id: 'new-1').id, 'new-1');
    expect(const Invalid(<String, String>{'title': 'Give the item a name.'}).succeeded, isFalse);
    expect(const NotAllowed('No.').succeeded, isFalse);
    expect(const Failed(FailureReason.noConnection).succeeded, isFalse);
  });

  test('the demo connection: Normal lets a request through; the other two stop it with the right reason', () {
    expect(demoNetworkFailure(DemoConnection.normal), isNull);
    expect(demoNetworkFailure(DemoConnection.none)!.reason, FailureReason.noConnection);
    expect(demoNetworkFailure(DemoConnection.filtered)!.reason, FailureReason.filtered);
  });

  test('the demo controls start Normal, at today, with no rival, and change when told to', () {
    final DateTime wall = DateTime(2026, 10, 25, 12);
    final ProviderContainer c = ProviderContainer(overrides: [wallClockProvider.overrideWithValue(() => wall)]);
    addTearDown(c.dispose);
    expect(c.read(demoConnectionProvider), DemoConnection.normal);
    expect(c.read(rivalBidderProvider), isFalse);
    expect(c.read(demoClockProvider)(), wall);

    c.read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
    expect(c.read(demoConnectionProvider), DemoConnection.filtered);
    c.read(rivalBidderProvider.notifier).set(on: true);
    expect(c.read(rivalBidderProvider), isTrue);

    // The jump moves the app's clock one day past the 30-day bookmark window, and again if pressed again.
    c.read(demoClockOffsetProvider.notifier).jumpAhead();
    expect(c.read(demoClockProvider)(), wall.add(const Duration(days: 31)));
    c.read(demoClockOffsetProvider.notifier).jumpAhead();
    expect(c.read(demoClockProvider)(), wall.add(const Duration(days: 62)));
  });
}
