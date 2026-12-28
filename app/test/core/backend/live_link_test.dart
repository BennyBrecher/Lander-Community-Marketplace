// When a page may say that a network blocks live updates (core/backend/live_link.dart; export F, spec 4.6, SDD table
// T-cc1): only after three failed reconnects in a row, and only when an ordinary call has got through since the first
// failure. The pages' own words are in test_server/live_link_words_test.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/live_link.dart';

void main() {
  test('FA 4.6: "Reconnecting…" through the drop and three failed reconnects, then "unavailable"', () {
    final LiveLinkCount link = LiveLinkCount();
    expect(link.trouble, isNull);
    link.failed(); // the drop itself
    link.callSucceeded();
    expect(link.trouble, LiveTrouble.reconnecting);
    link.failed();
    link.failed();
    expect(link.trouble, LiveTrouble.reconnecting, reason: 'two reconnects have failed');
    link.failed();
    expect(link.trouble, LiveTrouble.unavailable);
    link.returned();
    expect(link.trouble, isNull);
    link.failed();
    expect(link.trouble, LiveTrouble.reconnecting, reason: 'counted from nothing again');
  });

  test('FA 4.6: with no ordinary call through, LCM may simply be away: it stays "Reconnecting…"', () {
    final LiveLinkCount link = LiveLinkCount()..callSucceeded(); // from before the first failure: it proves nothing
    for (int i = 0; i < 9; i++) {
      link.failed();
    }
    expect(link.trouble, LiveTrouble.reconnecting);
    link.callSucceeded();
    expect(link.trouble, LiveTrouble.unavailable);
  });

  test('CM6: a link refused because the sign-in ran out never leads to "unavailable", and starts the count over', () {
    final LiveLinkCount link = LiveLinkCount()
      ..failed() // the drop itself
      ..callSucceeded();
    for (int i = 0; i < 9; i++) {
      link.refusedForSignIn();
    }
    expect(link.trouble, LiveTrouble.reconnecting);
    expect(link.failures, 10, reason: 'the waits still grow');
    link
      ..failed()
      ..failed()
      ..failed();
    expect(link.trouble, LiveTrouble.reconnecting, reason: 'LCM answered on the link before these three');
    link.failed();
    expect(link.trouble, LiveTrouble.unavailable);
    link.refusedForSignIn();
    expect(link.trouble, LiveTrouble.reconnecting, reason: 'the network does let the link through');
  });

  test('CM6: a try that ended with its ordinary call is not held against the link', () {
    final LiveLinkCount link = LiveLinkCount()
      ..failed()
      ..callSucceeded()
      ..callFailed()
      ..callFailed()
      ..callFailed();
    expect(link.trouble, LiveTrouble.reconnecting);
    link
      ..failed()
      ..failed()
      ..failed();
    expect(link.trouble, LiveTrouble.unavailable);
  });
}
