// The one-minute timer that closes the auctions whose deadline has come. It decides nothing about a bid: the stored
// deadline does (SDD decision D9). It only makes sure the result is written down and told soon after.
import 'dart:async';
import 'dart:io';

import 'package:serverpod/serverpod.dart';

import 'auction_service.dart';

abstract final class AuctionCloser {
  static const _auctions = AuctionService();

  static Timer? _firstRun;
  static Timer? _laterRuns;
  static bool _started = false;
  static bool _running = false;

  /// Counts the starts, so a run that outlives a [stop] neither sweeps nor clears the flag of a later start.
  static int _startCount = 0;

  /// Starts the timer: once [first] after the start, then [every] so often. It returns at once.
  static void start(
    Serverpod pod, {
    Duration first = const Duration(seconds: 20),
    Duration every = const Duration(minutes: 1),
  }) {
    if (_started) return;
    _started = true;
    _startCount++;
    stdout.writeln(
      'LCM auction closer: started. First sweep in ${first.inSeconds} seconds, '
      'then every ${every.inSeconds} seconds.',
    );
    _firstRun = Timer(first, () => _run(pod, isFirst: true));
    _laterRuns = Timer.periodic(every, (_) => _run(pod));
  }

  /// Stops the timer.
  static void stop() {
    _firstRun?.cancel();
    _laterRuns?.cancel();
    _firstRun = null;
    _laterRuns = null;
    _started = false;
    _running = false;
    _startCount++;
  }

  /// One sweep in a session of its own, one at a time. Nothing it throws can reach the server.
  static void _run(Serverpod pod, {bool isFirst = false}) {
    if (_running) {
      stderr.writeln(
        'LCM auction closer: the last sweep is still running, skipped.',
      );
      return;
    }
    _running = true;
    final startedAs = _startCount;
    runZonedGuarded(
      () async {
        Session? session;
        try {
          // Logging is off: a session a minute would add a row a minute to Serverpod's own session log.
          session = await pod.createSession(enableLogging: false);
          // Stopped while the session was being opened: this run does nothing.
          if (startedAs != _startCount) return;
          final closed = await _auctions.sweep(session);
          if (isFirst) {
            stdout.writeln(
              'LCM auction closer: first sweep done, ${closed.length} closed.',
            );
          }
        } finally {
          try {
            await session?.close();
          } catch (_) {
            // Nothing more can be done; the next sweep opens a session of its own.
          }
          if (startedAs == _startCount) _running = false;
        }
      },
      // The error's type, never its text: a database error can quote the values of the failed statement.
      (error, stackTrace) => stderr.writeln(
        'LCM auction closer: the sweep failed: ${error.runtimeType}.',
      ),
    );
  }
}
