// The demo's clock: the real time, plus however far Settings → Demo controls → "Jump ahead 31 days" has moved it.
//
// Why: a removed listing stays in bookmarks for 30 days and then disappears (SRS 3.2). Nobody can wait 30 days in a
// class demo, so the app's clock can be pushed forward. It only ever moves forward, and it is kept in memory only:
// closing the app brings it back to today.
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The real clock, as a function, so a test can hand in a frozen one.
final Provider<DateTime Function()> wallClockProvider = Provider<DateTime Function()>((Ref ref) => DateTime.now);

/// How far the jump moves the clock: one day past the 30-day bookmark window.
const Duration demoJump = Duration(days: 31);

/// How far the demo clock is ahead of the real one. Zero until "Jump ahead" is pressed.
class DemoClockOffset extends Notifier<Duration> {
  @override
  Duration build() => Duration.zero;

  /// Moves the clock forward by [demoJump] (again, if pressed again).
  void jumpAhead() => state += demoJump;
}

final NotifierProvider<DemoClockOffset, Duration> demoClockOffsetProvider =
    NotifierProvider<DemoClockOffset, Duration>(DemoClockOffset.new);

/// "What time is it now?" for the whole app: the real clock plus the jump.
final Provider<DateTime Function()> demoClockProvider = Provider<DateTime Function()>((Ref ref) {
  final DateTime Function() wall = ref.watch(wallClockProvider);
  final Duration ahead = ref.watch(demoClockOffsetProvider);
  return () => wall().add(ahead);
});
