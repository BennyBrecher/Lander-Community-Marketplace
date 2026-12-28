// The made-up other students the demo can switch on, so things that need two phones can be shown on one.
//
// Two switches, both in Settings → Demo controls:
// - the RIVAL BIDDER: a made-up student bids on an auction a few seconds after you open its bid sheet, so the "two
//   people bid at once" case (SRS 6.2, "Simultaneous purchases or competing claims") can be shown: your bid, made
//   against the price you saw, is refused with the new lowest bid. Off when the app opens.
// - the SIMULATED STUDENTS (slice 4): the demo sellers and service owners answer a message a few seconds after it is
//   accepted (SRS 3.5), and one of them bookmarks a listing you post, or your service once it is approved, a few
//   seconds later (SRS 3.3: the owner is notified). One bids on an auction you post. Since slice 5 one also claims a Looking For request you post
//   (SRS 3.7), so you can settle it and rate them. On when the app opens, so the class demo works at once.
// Kept in memory only.
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How long after a bid sheet opens the rival bids.
const Duration rivalBidDelay = Duration(seconds: 3);

/// True while the rival bidder is switched on in Settings → Demo controls.
class RivalBidderSwitch extends Notifier<bool> {
  @override
  bool build() => false;

  void set({required bool on}) => state = on;
}

final NotifierProvider<RivalBidderSwitch, bool> rivalBidderProvider =
    NotifierProvider<RivalBidderSwitch, bool>(RivalBidderSwitch.new);

/// How long a simulated student takes to answer a message once LCM has accepted it.
const Duration simulatedReplyDelay = Duration(seconds: 3);

/// How long after you post a listing (or your service is approved) a simulated student bookmarks it.
const Duration simulatedInterestDelay = Duration(seconds: 5);

/// How long after you post an auction a simulated student bids its starting price, so the seller's side of an auction
/// can be shown on one phone.
const Duration simulatedBidDelay = Duration(seconds: 8);

/// How long after you post a Looking For request a simulated student claims it (slice 5), so settling and rating can
/// be shown on one phone.
const Duration simulatedClaimDelay = Duration(seconds: 8);

/// True while the simulated students answer messages, bookmark new posts, bid on new auctions and claim new Looking
/// For requests (Settings → Demo controls).
class SimulatedStudentsSwitch extends Notifier<bool> {
  @override
  bool build() => true;

  void set({required bool on}) => state = on;
}

final NotifierProvider<SimulatedStudentsSwitch, bool> simulatedStudentsProvider =
    NotifierProvider<SimulatedStudentsSwitch, bool>(SimulatedStudentsSwitch.new);
