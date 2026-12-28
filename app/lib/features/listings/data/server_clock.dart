// How far the server's clock is ahead of this phone's (server build). A phone's clock can be minutes off, and the
// server decides when an auction ends, so a countdown has to agree with the server's.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_clock.dart';

/// Takes note of an answer's `now`. [serverNow] is null from an older server: nothing happens then. [took] is how
/// long the request took (zero for a line of a live stream). The classes that call Serverpod are each handed this
/// function when they are built (server_build.dart, auction_api.dart).
typedef NoteServerClock = void Function(DateTime? serverNow, {required Duration took});

class ServerClock extends Notifier<Duration> {
  @override
  Duration build() => Duration.zero;

  /// The server stamped its `now` somewhere between the sending and the answer. Counting from the sending can only
  /// make a countdown show a little less time than is left, never more. A difference under a second changes nothing,
  /// so the clock does not twitch with every answer.
  void note(DateTime? serverNow, {required Duration took}) {
    if (serverNow == null || !ref.mounted) return;
    final DateTime askedAt = ref.read(demoClockProvider)().subtract(took);
    final Duration ahead = serverNow.difference(askedAt);
    if ((ahead - state).abs() >= const Duration(seconds: 1)) state = ahead;
  }
}

final NotifierProvider<ServerClock, Duration> serverClockProvider =
    NotifierProvider<ServerClock, Duration>(ServerClock.new);
