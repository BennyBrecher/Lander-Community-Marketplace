// The demo's clock: the real time, plus however far Settings → Demo controls has moved it: "Jump ahead 31 days", or
// a day and time of the week chosen under "Time of day" (2026-12-20).
//
// Why: a removed listing stays in bookmarks for 30 days and then disappears (SRS 3.2), and the practice copy's meals
// happen at scripted times of the day (12:10 lunch trades, 5:35 PM a free dinner, Saturday none). Nobody can wait
// for those in a class demo, so the app's clock can be set. It keeps running from the moment chosen, and it is kept
// in memory only: closing the app, or "Back to the real time", brings it back to now.
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The real clock, as a function, so a test can hand in a frozen one.
final Provider<DateTime Function()> wallClockProvider = Provider<DateTime Function()>((Ref ref) => DateTime.now);

/// How far the jump moves the clock: one day past the 30-day bookmark window.
const Duration demoJump = Duration(days: 31);

/// How far the demo clock is from the real one. Zero until "Jump ahead" or a time of day is chosen.
///
/// The jumps are kept apart from a time of day: [jumped] is the base clock's lead over the real one, and a time of day
/// only ever sets the clock back from that base (2026-12-21: choosing a time moved the clock days ahead, and every
/// auction on Home read "Ended").
class DemoClockOffset extends Notifier<Duration> {
  Duration _jumped = Duration.zero;

  @override
  Duration build() {
    _jumped = Duration.zero;
    return Duration.zero;
  }

  /// How far the jumps alone have moved the clock: 31 days a press.
  Duration get jumped => _jumped;

  /// Moves the clock forward by [demoJump] (again, if pressed again).
  void jumpAhead() {
    _jumped += demoJump;
    state += demoJump;
  }

  /// Sets the clock so that it shows [moment] now; it runs on from there. The jumps stay as they were.
  void showFrom(DateTime moment) => state = moment.difference(ref.read(wallClockProvider)());

  /// Back to the real time (a jump ahead goes too).
  void backToReal() {
    _jumped = Duration.zero;
    state = Duration.zero;
  }
}

final NotifierProvider<DemoClockOffset, Duration> demoClockOffsetProvider =
    NotifierProvider<DemoClockOffset, Duration>(DemoClockOffset.new);

/// The base clock: the real time plus any jumps ahead, never a time of day. A time of day lands at or before it, so
/// nothing that is live at the base clock reads ended.
final Provider<DateTime Function()> demoBaseClockProvider = Provider<DateTime Function()>((Ref ref) {
  final DateTime Function() wall = ref.watch(wallClockProvider);
  ref.watch(demoClockOffsetProvider);
  final Duration jumped = ref.read(demoClockOffsetProvider.notifier).jumped;
  return () => wall().add(jumped);
});

/// "What time is it now?" for the whole app: the real clock plus the jump.
final Provider<DateTime Function()> demoClockProvider = Provider<DateTime Function()>((Ref ref) {
  final DateTime Function() wall = ref.watch(wallClockProvider);
  final Duration ahead = ref.watch(demoClockOffsetProvider);
  return () => wall().add(ahead);
});
