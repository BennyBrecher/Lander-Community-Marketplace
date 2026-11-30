// The demo's pretend network: Settings → Demo controls → Connection. There is no backend yet, so every write
// "sends" through this switch instead, and a teacher watching the demo can see what LCM does when the connection
// drops or a network filter blocks it (SRS 4.4 "Connection failure", SRS 6.2 "Internet filtering").
//
// It is kept in memory only: closing the app always brings the connection back to Normal, so a demo phone can
// never be left stuck "offline".
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'outcome.dart';

/// The three states the demo connection can be in.
enum DemoConnection {
  normal('Normal', 'Every request gets through.'),
  none('No connection', 'Every request fails, as with no signal. What you typed is kept.'),
  filtered('Blocked by a network filter', 'Every request fails the way a school or home internet filter blocks it.');

  const DemoConnection(this.label, this.detail);

  /// The words on the Settings row.
  final String label;

  /// One sentence under the choice, saying what it does.
  final String detail;
}

/// The connection chosen in Settings. Normal until changed; forgotten when the app closes.
class DemoConnectionNotifier extends Notifier<DemoConnection> {
  @override
  DemoConnection build() => DemoConnection.normal;

  void choose(DemoConnection connection) => state = connection;
}

final NotifierProvider<DemoConnectionNotifier, DemoConnection> demoConnectionProvider =
    NotifierProvider<DemoConnectionNotifier, DemoConnection>(DemoConnectionNotifier.new);

/// What a request meets on the way out: null when it gets through, a [Failed] outcome when it does not.
/// Every write calls this first.
Failed? demoNetworkFailure(DemoConnection connection) => switch (connection) {
      DemoConnection.normal => null,
      DemoConnection.none => const Failed(FailureReason.noConnection),
      DemoConnection.filtered => const Failed(FailureReason.filtered),
    };
