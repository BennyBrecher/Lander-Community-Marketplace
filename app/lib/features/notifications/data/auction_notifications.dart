// The notices about auctions, their words written once. The server build words the server's rows with them
// (server_notification_words.dart), the practice copy raises them through the extension at the foot, and a test reads
// them here. The server sends no sentence: a row says only which of its four kinds it is, and carries the auction as
// its reader may see it NOW, so the same row can read differently later (an outbid notice says "it has ended" once
// the auction has).
//   outbid    someone bid more than you                          → the listing
//   won       you won                                            → your chat with the seller (else the listing)
//   closed    to the seller: who won, or that nobody bid         → the chat with the winner; with no bid, the listing
//             to the winner: the seller marked it as not sold    → the chat (else the listing)
//             to a student who bid and lost: it has ended        → the listing
//   canceled  to the seller: LCM staff canceled it, and why      → the listing (its banner says so)
//             to a bidder or a follower: it was canceled         → the listing's page, which says it is unavailable
// No notice names another bidder: only the seller reads a name, the winner's, and only at the end. The reason staff
// typed for a cancel is the seller's alone (2026-12-28): a bidder's and a follower's notice never holds it.
//
// They are filed under Auctions (its switch in Settings).
//
// This file imports neither listings nor businesses (AGENTS.md rule 7), and not the server's own types: an auction is
// named with plain values (whole dollars, a name, a listing's and a chat's id as text).
import '../../../core/router/route_paths.dart';
import '../../../core/util/words.dart' show asSentence;
import '../../../core/widgets/price_tag.dart';
import '../../settings/data/notification_settings.dart';
import 'app_notification.dart';
import 'notifications_repository.dart';
import 'server_notification_words.dart'
    show auctionCanceledTitle, auctionClosedTitle, auctionWonTitle, goneWords, outbidTitle, reasonWords;

/// The kind every auction notice is filed under: its Settings switch.
const NotificationKind auctionsKind = NotificationKind.auctions;

/// Which of the four server kinds a notice is.
enum AuctionNotice { outbid, won, closed, canceled }

/// What the reader may know about the auction now, in plain values. Money is whole dollars.
typedef AuctionNoticeFacts = ({
  bool open,
  bool mine,
  bool bidByMe,
  bool wonByMe,
  int bidCount,
  int? topBidDollars,
  String? winnerName,
  String? listingId,
  String? chatId,
});

/// "$45", "$1,200": money as every LCM screen writes it.
String _money(int dollars) => PriceTag.format(dollars.toDouble());

/// The first lines. ("Someone bid more than you" and "An auction you follow was canceled" are [outbidTitle] and
/// [auctionCanceledTitle], which a row without its auction reads too.)
String wonNoticeTitle(int dollars) => 'You won at ${_money(dollars)}';
String sellerWonNoticeTitle(String winner, int dollars) => '$winner won your auction at ${_money(dollars)}';
const String bidEndedNoticeTitle = 'An auction you bid on has ended';
const String noBidsNoticeTitle = 'Your auction ended with no bids';
const String markedUnsoldNoticeTitle = 'The seller marked this as not sold';
const String bidCanceledNoticeTitle = 'An auction you bid on was canceled';
const String staffCanceledNoticeTitle = 'LCM staff canceled your auction';

/// What follows the item's title on the second lines: "Oak desk · top bid $50".
String topBidNoticeWords(int dollars) => 'top bid ${_money(dollars)}';
const String hasEndedNoticeWords = 'it has ended';
const String messageSellerNoticeWords = 'message the seller to arrange pickup';
const String messageWinnerNoticeWords = 'message them to arrange pickup';
String anotherWonNoticeWords(int dollars) => 'another student won at ${_money(dollars)}';
const String takeDownOrRepostNoticeWords = 'take it down, or post it again';
const String noLongerRateNoticeWords = 'you can no longer rate the seller for it';
const String bidNoLongerCountsNoticeWords = 'your bid no longer counts';
const String biddersToldNoticeWords = 'its bidders were told';

/// The two lines and the page of section 4's table. With [facts] null (the auction is gone, or an
/// older server sent none): today's first line, [itemTitle] or goneWords, and no page (route '').
/// [sellerReason] is why LCM staff canceled it. Only the seller's row holds one, so it is read for no other line.
({String first, String second, String route}) auctionNoticeWords(
  AuctionNotice kind,
  AuctionNoticeFacts? facts,
  String? itemTitle, {
  String? sellerReason,
}) {
  // The first line of a row that came without its auction.
  final String plain = switch (kind) {
    AuctionNotice.outbid => outbidTitle,
    AuctionNotice.won => auctionWonTitle,
    AuctionNotice.closed => auctionClosedTitle,
    AuctionNotice.canceled => auctionCanceledTitle,
  };
  if (facts == null) {
    // The seller's row, which a reason can only be on, still says who canceled it and why.
    return kind == AuctionNotice.canceled && sellerReason != null
        ? (first: staffCanceledNoticeTitle, second: reasonWords(itemTitle, sellerReason), route: '')
        : (first: plain, second: itemTitle ?? goneWords, route: '');
  }

  // "<item> · <more>", or the item alone. With no title (the server sends none once the listing is gone) the line
  // says that, as every other row does.
  String second([String? more]) => itemTitle == null ? goneWords : (more == null ? itemTitle : '$itemTitle · $more');
  final String listing = facts.listingId == null ? '' : RoutePaths.listing(facts.listingId!);
  final String chat = facts.chatId == null ? listing : RoutePaths.chat(facts.chatId!);
  final int? top = facts.topBidDollars;
  final String? winner = facts.winnerName;

  switch (kind) {
    case AuctionNotice.outbid:
      return (
        first: outbidTitle,
        second: second(facts.open ? (top == null ? null : topBidNoticeWords(top)) : hasEndedNoticeWords),
        route: listing,
      );
    case AuctionNotice.won:
      return (
        first: top == null ? plain : wonNoticeTitle(top),
        second: second(messageSellerNoticeWords),
        route: chat,
      );
    case AuctionNotice.closed:
      // In this order: the seller's two, the winner's (the seller marked it as not sold), then a bidder who lost.
      if (facts.mine) {
        if (facts.bidCount == 0) {
          return (first: noBidsNoticeTitle, second: second(takeDownOrRepostNoticeWords), route: listing);
        }
        // With bids there is a winner and a top bid; without either (it should not happen) the plain line stands.
        if (winner == null || top == null) return (first: plain, second: second(), route: listing);
        return (first: sellerWonNoticeTitle(winner, top), second: second(messageWinnerNoticeWords), route: chat);
      }
      if (facts.wonByMe) {
        return (first: markedUnsoldNoticeTitle, second: second(noLongerRateNoticeWords), route: chat);
      }
      return (
        first: bidEndedNoticeTitle,
        second: second(top == null ? null : anotherWonNoticeWords(top)),
        route: listing,
      );
    case AuctionNotice.canceled:
      if (facts.mine) {
        final bool told = facts.bidCount > 0;
        return (
          first: staffCanceledNoticeTitle,
          second: sellerReason == null
              ? second(told ? biddersToldNoticeWords : null)
              : told && itemTitle != null
                  ? '$itemTitle · $biddersToldNoticeWords. ${asSentence(sellerReason)}'
                  : reasonWords(itemTitle, sellerReason),
          route: listing,
        );
      }
      if (facts.bidByMe) {
        return (first: bidCanceledNoticeTitle, second: second(bidNoLongerCountsNoticeWords), route: listing);
      }
      return (first: auctionCanceledTitle, second: second(), route: listing);
  }
}

/// True for the notice that LCM staff canceled the auction of the listing whose page is [route]: its seller's.
bool isStaffCanceled(AppNotification n, String route) =>
    n.kind == auctionsKind && n.route == route && n.title == staffCanceledNoticeTitle;

extension AuctionNotifications on NotificationsStore {
  /// Tells [recipientId] the auction notice [kind] about the listing titled [itemTitle], in the words the server
  /// build gives the server's row: [facts] is the auction as that student may see it at this moment. It names nobody
  /// as its cause (no auction notice does). [sellerReason]: why staff canceled it, given for its seller only.
  void auctionNotice({
    required String recipientId,
    required AuctionNotice kind,
    required AuctionNoticeFacts facts,
    required String itemTitle,
    String? sellerReason,
  }) {
    final ({String first, String second, String route}) words =
        auctionNoticeWords(kind, facts, itemTitle, sellerReason: sellerReason);
    raise(
      recipientId: recipientId,
      kind: auctionsKind,
      title: words.first,
      body: words.second,
      route: words.route,
      hasReason: sellerReason != null,
    );
  }

  /// The auction on the listing [listingId], titled [itemTitle], has ended: every outbid notice about it now says so in
  /// its second line, whoever it is for ("Oak desk · it has ended"), and keeps its time and whether it was read. The
  /// server build words the row when the bell is read; the practice copy stored its words when it raised the notice.
  void outbidNoticesEnded({required String listingId, required String itemTitle}) {
    final ({String first, String second, String route}) words = auctionNoticeWords(
      AuctionNotice.outbid,
      (
        open: false,
        mine: false,
        bidByMe: true,
        wonByMe: false,
        bidCount: 0,
        topBidDollars: null,
        winnerName: null,
        listingId: listingId,
        chatId: null,
      ),
      itemTitle,
    );
    rewrite(
      (AppNotification n) => n.kind == auctionsKind && n.title == words.first && n.route == words.route,
      body: words.second,
      route: words.route,
    );
  }
}
