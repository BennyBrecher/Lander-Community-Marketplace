// The words LCM uses about an auction: what its page says in each state, the bid sheet's sentences, and what a seller
// reads at the end. Plain constants and functions, used by both builds and by the tests.
import '../../../core/widgets/price_tag.dart';
import 'listing.dart';
import 'listing_words.dart';

/// "$45", "$1,200": money as every LCM screen writes it.
String _money(int dollars) => PriceTag.format(dollars.toDouble());

// ─── The listing's page ───────────────────────────────────────────────────────

const String leadingWords = 'You have the top bid.';
const String outbidWords = 'You were outbid.';
const String recordingWords = 'LCM is recording the result.';
String wonWords(int amount) => 'You won this at ${_money(amount)}.';
String lostWords(int amount) => 'Another student won at ${_money(amount)}.';
String endedTopBidWords(int amount) => 'The top bid was ${_money(amount)}.';
const String nobodyBidWords = 'Nobody bid.';
const String canceledWords = 'This auction was canceled.';
const String sellerHasBidsWords =
    'It has bids, so its price rules and end time are fixed. Only LCM staff can cancel it.';
String sellerWonWords(String winner, int amount) => '$winner won at ${_money(amount)}.';
const String sellerNobodyBidWords = 'Nobody bid. Take it down, then post it again to try once more.';
const String reconnectingWords = 'Reconnecting…';
const String staleWords = 'The price shown may be out of date.';

const String topBidIsYoursLabel = 'Top bid is yours';
const String bidAgainLabel = 'Bid again';
String messageWinnerLabel(String winner) => 'Message $winner';

/// The status line of an auction's page, or null when it has none. [mine]: the viewer is the seller. [now] is the
/// listings clock's (listings_providers.dart).
String? auctionStatusWords({required bool mine, required Auction auction, required DateTime now}) {
  if (auction.state == AuctionState.canceled) return canceledWords;
  if (!auction.recorded) {
    if (!auction.isLiveAt(now)) return recordingWords;
    if (mine) return auction.bidCount > 0 ? sellerHasBidsWords : null;
    if (auction.leading) return leadingWords;
    return auction.bidByMe ? outbidWords : null;
  }
  final int top = auction.currentBid;
  if (mine) {
    final String? winner = auction.winnerName;
    if (winner != null) return sellerWonWords(winner, top);
    return auction.bidCount == 0 ? sellerNobodyBidWords : endedTopBidWords(top);
  }
  if (auction.wonByMe) return wonWords(top);
  if (auction.bidByMe) return lostWords(top);
  return auction.bidCount == 0 ? nobodyBidWords : endedTopBidWords(top);
}

// ─── The bid sheet ────────────────────────────────────────────────────────────

const String bidRulesNotice =
    'A bid cannot be taken back. Of two equal bids, the first accepted by LCM wins.';

/// True when LCM asks once more before sending a bid: it is above twice the lowest bid LCM takes.
bool bidNeedsSecondAsk({required int floor, required int amount}) => amount > 2 * floor;

String askAgainWords(int floor, int amount) =>
    'That is more than twice the lowest bid (${_money(floor)}). Press again to bid ${_money(amount)}.';
String yesBidLabel(int amount) => 'Yes, bid ${_money(amount)}';

/// Why a bid was too low. [top] and [floor] are the top bid and the lowest bid now; [topChanged]: someone else bid
/// since the student last saw the auction.
String bidTooLowWords({required int top, required int floor, required bool topChanged}) => topChanged
    ? 'Another student bid ${_money(top)} first. Your bid must be at least ${_money(floor)} now.'
    : 'Your bid must be at least ${_money(floor)}.';
const String alreadyLeadingWords = 'You already have the top bid.';
String bidPlacedOutbidWords(int amount) =>
    'Your ${_money(amount)} bid was placed. Another student has bid more since.';
String bidPlacedRecordingWords(int amount) =>
    'Your ${_money(amount)} bid was placed. LCM is recording the result.';

// ─── Whole dollars ────────────────────────────────────────────────────────────
// LCM takes whole dollars everywhere an amount is typed: the bid and offer dialogs, and the form's price, starting
// bid and minimum increase. A dot used to be dropped as it was typed, so "7.5" read $75 and "5.50" read $550 with
// nothing said (seen on a laptop, 2026-12-27). Now the box shows the dot, the amount counts as not there, and this
// one sentence says why, in red. A comma is still left out as it is typed, as it always was: it stands between
// thousands ("1,400" for a month's rent), and what it leaves is the amount that was meant.

const String wholeDollarsWords = 'Whole dollars only, no cents.';

/// What a box for dollars lets in: digits, and a dot so that it can be seen and answered. A comma, letters and a
/// minus sign stay out, as they always did.
final RegExp dollarKeys = RegExp('[0-9.]');

/// True when [typed] holds a dot, so it is not an amount in whole dollars.
bool hasCents(String typed) => typed.contains('.');

// ─── The seller: the edit form, taking it down, "Did it sell?" ────────────────

const String lockedRulesNote =
    'It has bids, so the starting bid, the minimum increase and the end time can no longer change.';
String unsoldNote(String winner) =>
    'Three days have passed and $winner has not answered. Marking it as not sold tells them once, and they can no '
    'longer rate you.';

/// "If dov.brenner does not answer, you can mark it as not sold from Thu 31 Dec."
String unsoldFromWords(String winner, DateTime date) =>
    'If $winner does not answer, you can mark it as not sold from ${dayWords(date)}.';
String staffCanceledWords(int days) =>
    'LCM staff canceled this auction. It is gone for good in $days ${days == 1 ? 'day' : 'days'}.';
const String takeDownTitle = 'Take this listing down?';
const String takeDownLine = 'It leaves the board. You are then asked whether you handed it over.';
const String takeDownLabel = 'Take it down';
const String canceledStateWord = 'Canceled';

/// True for an auction that ended with bids and was not canceled: where its seller would change the listing they are
/// asked "Did it sell?" instead. A card's short row is enough to tell (it carries the state and the bid count). [now]
/// is the listings clock's.
bool endedWithBids(Auction? auction, DateTime now) =>
    auction != null && auction.state != AuctionState.canceled && !auction.isLiveAt(now) && auction.bidCount > 0;

/// True for a taken-down listing whose auction was canceled while it had bids. Its seller cannot have done that (an
/// auction with bids is canceled only by LCM staff, or when its seller's account is closed), so nothing about it says
/// "You deleted this listing", and nobody is asked whether it sold.
bool staffCanceled(Listing listing) {
  final Auction? auction = listing.auction;
  return !listing.isAvailable && auction != null && auction.state == AuctionState.canceled && auction.bidCount > 0;
}

// ─── The server's own sentences ───────────────────────────────────────────────
// Needed where no answer of the server's carries them: the practice copy, and a page that knows the answer before it
// asks. The app cannot import the server's file (lcm_server/lib/src/listings/auction_words.dart), so they are written
// here once more, letter for letter; auction_words_test.dart holds them to it.

/// The line in the chat between the seller and the winner.
String wonLineWords(String winner, int amount) => '$winner won this at ${_money(amount)}.';
const String auctionEndedNoEditWords = 'This auction has ended, so the listing can no longer be changed.';
const String auctionHasBidsWords = 'This auction has bids, so only LCM staff can cancel it.';
const String unsoldTooEarlyWords =
    'This can be marked as not sold three days after the auction closed, if the winner has not answered by then.';
const String unsoldWinnerAnsweredWords = 'The winner answered you, so this cannot be marked as not sold.';
