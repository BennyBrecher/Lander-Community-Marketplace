// How a page's live link to LCM is doing (server build). An open chat and an open auction page each hold one: a
// connection that stays open so that new messages and bids arrive with no press. When it drops, the page says
// "Reconnecting…" and connects again after a wait. Some networks let ordinary calls through and block live links for
// good: after three failed reconnects in a row, while an ordinary call did get through, the page says that instead
// (SDD table T-cc1, "Live updates fail").
//
// A reconnect also fails when LCM REFUSES it because the student's sign-in ran out and could not be renewed at that
// moment (the sign-in server did not answer). Ordinary calls may have got through a little earlier, on the old
// sign-in, so counting such a refusal would blame the network for something else. LCM's "no" came over the live link
// itself, which shows that the network lets it through: so the count starts over (2026-12-28).
//
// The two pages count by the same rules, so the rules are here. The links themselves are in
// features/messages/data/server_chat.dart and features/listings/data/auction_watch.dart.
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What a page says about its live link while it is down.
enum LiveTrouble {
  /// It dropped, and the app is connecting again.
  reconnecting,

  /// It keeps failing while ordinary calls work: this network blocks live links.
  unavailable,
}

/// How many reconnects in a row have to fail before a page may say that live updates are unavailable.
const int failedReconnectsBeforeUnavailable = 3;

/// The count behind one link's [LiveTrouble].
class LiveLinkCount {
  int _failures = 0;

  /// How many of those, in a row, may be the network's doing. Only these lead to [LiveTrouble.unavailable].
  int _lost = 0;
  bool _callWorked = false;

  /// How many times in a row the link has failed. The first is the drop itself; each one after it is a reconnect that
  /// failed.
  int get failures => _failures;

  /// True once an ordinary call has got through since the first of those failures: the network works, and LCM answers.
  bool get callWorked => _callWorked;

  /// The link dropped, or could not be opened.
  void failed() {
    _down();
    _lost += 1;
  }

  /// LCM answered on the link and refused it: the student's sign-in ran out.
  void refusedForSignIn() {
    _down();
    _lost = 0;
  }

  /// The try ended because its ordinary call did not get through, which says nothing about the link.
  void callFailed() => _down();

  void _down() {
    // An ordinary call from before the first failure says nothing about the network now.
    if (_failures == 0) _callWorked = false;
    _failures += 1;
  }

  /// An ordinary call got through.
  void callSucceeded() => _callWorked = true;

  /// The link is back: nothing is held against it any more.
  void returned() {
    _failures = 0;
    _lost = 0;
    _callWorked = false;
  }

  /// What the page says now; null when there is nothing to say.
  LiveTrouble? get trouble {
    if (_failures == 0) return null;
    return _lost > failedReconnectsBeforeUnavailable && _callWorked
        ? LiveTrouble.unavailable
        : LiveTrouble.reconnecting;
  }
}

/// The links that are down right now, by the id of the chat or the listing, each with what its page says.
class LiveTroubles extends Notifier<Map<String, LiveTrouble>> {
  @override
  Map<String, LiveTrouble> build() => const <String, LiveTrouble>{};

  /// Null: the link of [id] is up, or its page closed.
  void set(String id, LiveTrouble? trouble) {
    if (state[id] == trouble) return;
    state = Map<String, LiveTrouble>.unmodifiable(<String, LiveTrouble>{
      for (final MapEntry<String, LiveTrouble> other in state.entries)
        if (other.key != id) other.key: other.value,
      id: ?trouble,
    });
  }
}
