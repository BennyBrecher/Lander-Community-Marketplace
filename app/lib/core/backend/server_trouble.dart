// Word that a request just failed because LCM did not answer: Serverpod's `temporary_failure`, or no answer at all
// (no connection, a timeout, the server program failing). server_outcome.dart reports every such failure here as it
// turns it into the app's outcome, so this is the ONE place that hears about all of them, whichever screen asked.
//
// Nothing here decides anything. The maintenance notice (core/widgets/maintenance_notice.dart) listens, and when it
// hears of a failure it asks the public status call whether the server can reach its database. Only that answer
// shows the notice: one failed request on its own never does.
//
// A plain Dart stream, not a Riverpod provider: the outcome mapping is a set of plain functions that every feature
// calls, and they have no `ref` to reach a provider with.
import 'dart:async';

import '../demo/outcome.dart';

abstract final class ServerTrouble {
  static final StreamController<FailureReason> _reports = StreamController<FailureReason>.broadcast();

  /// One event per request that failed because LCM did not answer. Nobody listening: the event is dropped.
  static Stream<FailureReason> get reports => _reports.stream;

  /// Reports a failed request. Only the reasons that can mean "LCM is not answering" count: a network filter's block
  /// page and "too many requests" are answers of a kind, so they are not reported.
  static void report(FailureReason reason) {
    if (reason == FailureReason.noConnection || reason == FailureReason.serviceDown) _reports.add(reason);
  }
}
