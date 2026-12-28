// Every sentence the server says about auctions, written once: the refusals a student, a seller or a developer
// reads, and the line LCM writes into the winner's chat with the seller. The app compares none of them; the tests
// compare against these names.

const String biddingClosed = 'Bidding on this auction has closed.';
const String ownAuction = 'You cannot bid on your own listing.';
const String alreadyLeading = 'You already have the top bid.';
const String bidTooLow = 'Your bid is below the lowest bid LCM takes now.';
const String biddingForStudents = 'Bidding is for students.';
const String bidAboveZero = 'Enter a bid above zero.';
const String bidWholeDollars = 'Bid a whole number of dollars.';
const String bidTooLarge = 'A bid is at most \$1,000,000.';
const String requestIdUsed =
    'This request ID was already used for another bid.';
const String startingPriceRule =
    'A starting price is a whole number of dollars, up to \$100,000.';
const String incrementRule =
    'A minimum increase is a whole number of dollars, up to \$1,000.';
const String endTimeRule =
    'Choose an end time between 1 hour and 1 week from now.';
const String auctionEndedNoEdit =
    'This auction has ended, so the listing can no longer be changed.';
const String auctionJustEnded =
    'This auction has just ended. Try again in a moment.';
const String auctionHasBidsSeller =
    'This auction has bids, so only LCM staff can cancel it.';
const String auctionHasBidsDashboard =
    'This auction has bids. Use Cancel auction, which tells its bidders.';
const String auctionAlreadyEnded = 'This auction has already ended.';
const String notAnAuction = 'This listing is not an auction.';
// The rule for a dashboard that promised its reader the seller will read the reason, and the one for a dashboard that
// has not reloaded and still promises that no student will.
const String cancelReasonRule =
    'Say in 3 to 300 characters why the auction is canceled. Its seller will read it; bidders are not shown it.';
const String cancelPrivateReasonRule =
    'Say in 3 to 300 characters why the auction is canceled. Students are not shown it.';
const String sellerAccountClosedReason = "The seller's account was closed.";
const String saleAlreadyRecorded =
    'What became of this listing was already recorded. Post a new listing to auction it.';
const String openAuctionHasBids =
    'This auction has bids. Cancel it first, which tells its bidders, or wait until it has closed.';
const String studentHasOpenAuction =
    'This student has an open auction with bids. Cancel it first, which tells its bidders, or wait until it has closed.';
const String unsoldTooEarly =
    'This can be marked as not sold three days after the auction closed, if the winner has not answered by then.';
const String unsoldWinnerAnswered =
    'The winner answered you, so this cannot be marked as not sold.';
const String unlistedAuctionStays =
    'An unlisted auction cannot be put back: its auction is over. The seller can post it again.';

/// Whole dollars, with a comma between every three digits, as the app writes money: "$45", "$1,200".
String dollarsText(int cents) {
  final dollars = (cents ~/ 100).toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => ',',
  );
  return '\$$dollars';
}

/// The line in the chat between the seller and the winner: "dov.brenner won this at $45."
String wonLine({required String winner, required int amountCents}) =>
    '$winner won this at ${dollarsText(amountCents)}.';
