// The practice SALES the demo build starts with (sales.dart keeps them), so every side of a sale can be seen from the
// demo student's sign-in at once:
//   - Chaim Weinberg took down his mini fridge and said he sold it to Yoni (the demo student): Yoni's chat with him
//     about it shows "You bought this. Rate Chaim Weinberg.", and his bell holds the ask;
//   - Yoni took down his rain jacket and said he sold it to Shmuel Tessler, who rated him for it: the sale is locked,
//     and "Ratings about you" shows the rating 'For the sale of “Rain jacket, size M”';
//   - Yoni's bookshelf is still up, and two students chatted with him about it, both writing: taking it down asks
//     "Did it sell?" with their names. A third, Avi Lerner, asked on the Bounty Board for a white bookshelf; Yoni
//     messaged him from that request and Avi wrote back, so he is in that list too (the second way a buyer and a
//     seller meet, 2026-12-20);
//   - the other way round: Yoni asked on the Bounty Board for a desk lamp, Eitan Roth messaged him from that request
//     and sold him his lamp, then took it down and named Yoni. Yoni's chat with Eitan through the request shows "You
//     bought this. Rate Eitan Roth.", and his bell holds the ask, which opens that chat (2026-12-20, evening).
// The listings, chats and rating these name live with their own features (demo_sale_listings.dart in listings,
// demo_conversations.dart in messages, demo_person_ratings.dart here), which read the ids and titles below so the
// files never disagree. Every word is invented. The server build never reads this file.
import 'people.dart';
import 'sales.dart';

/// Chaim Weinberg's mini fridge, which he took down and said he sold to the demo student.
const String demoBoughtListingId = 'u1';
const String demoBoughtListingTitle = 'Mini fridge, 3.2 cu ft';
const String demoBoughtSellerId = 's9';

/// The demo student's rain jacket, which he took down and said he sold to Shmuel Tessler, who rated him for it.
const String demoRatedSaleListingId = 'u2';
const String demoRatedSaleListingTitle = 'Rain jacket, size M';
const String demoRatedSaleBuyerId = 's3';

/// The demo student's bookshelf (a demo listing that is up), and the two students who chatted with him about it.
const String demoShelfListingId = 'o8';
const String demoShelfListingTitle = 'Bookshelf, 3-tier, white';
const List<String> demoShelfAskerIds = <String>['s2', 's6'];

/// The demo student's practice chats about these listings (demo_conversations.dart in messages): with Chaim about
/// the fridge, with Shmuel about the jacket, and with the two students about the bookshelf.
const String demoBoughtChatId = 'chat-demo-sale-1';
const String demoRatedSaleChatId = 'chat-demo-sale-2';
const List<String> demoShelfChatIds = <String>['chat-demo-sale-3', 'chat-demo-sale-4'];

/// Avi Lerner's Looking For request that the bookshelf answers, and Yoni's chat with him through it (Yoni wrote
/// first, from the request; Avi answered).
const String demoShelfRequestId = 'lf-7';
const String demoShelfRequestTitle = 'White bookshelf';
const String demoShelfRequesterId = 's5';
const String demoShelfRequestChatId = 'chat-demo-sale-5';

/// How long before the app opened Avi posted the request, and Yoni answered it.
const Duration demoShelfRequestPostedAgo = Duration(days: 2, hours: 6);
const Duration demoShelfRequestAnsweredAgo = Duration(days: 2, hours: 2);

/// Eitan Roth's desk lamp, which he sold to the demo student through the demo student's own Looking For request for
/// a desk lamp, and the chat through that request where they met (Eitan wrote first, from the request). The request
/// is closed (he got his lamp), so it is on no board; the lamp is taken down.
const String demoRequestBuyListingId = 'u3';
const String demoRequestBuyListingTitle = 'LED desk lamp';
const String demoRequestBuySellerId = 's7';
const String demoRequestBuyRequestId = 'lf-9';
const String demoRequestBuyRequestTitle = 'Desk lamp';
const String demoRequestBuyChatId = 'chat-demo-sale-6';
const Duration demoRequestBuyTakenDownAgo = Duration(days: 1, hours: 3);

/// How long before the app opened each practice listing was taken down (and its sale said).
const Duration demoBoughtTakenDownAgo = Duration(days: 2);
const Duration demoRatedSaleTakenDownAgo = Duration(days: 20);

/// The practice sales, dated back from [launchedAt] (when the app was opened).
List<SaleRecord> demoSales(DateTime launchedAt) => <SaleRecord>[
      SaleRecord(
        listingId: demoBoughtListingId,
        title: demoBoughtListingTitle,
        sellerId: demoBoughtSellerId,
        sellerName: demoPersonById(demoBoughtSellerId)!.displayName,
        outcome: SaleOutcome.soldToStudent,
        buyerId: demoStudentId,
        markedAt: launchedAt.subtract(demoBoughtTakenDownAgo),
      ),
      SaleRecord(
        listingId: demoRatedSaleListingId,
        title: demoRatedSaleListingTitle,
        sellerId: demoStudentId,
        sellerName: demoStudent.displayName,
        outcome: SaleOutcome.soldToStudent,
        buyerId: demoRatedSaleBuyerId,
        markedAt: launchedAt.subtract(demoRatedSaleTakenDownAgo),
      ),
      SaleRecord(
        listingId: demoRequestBuyListingId,
        title: demoRequestBuyListingTitle,
        sellerId: demoRequestBuySellerId,
        sellerName: demoPersonById(demoRequestBuySellerId)!.displayName,
        outcome: SaleOutcome.soldToStudent,
        buyerId: demoStudentId,
        markedAt: launchedAt.subtract(demoRequestBuyTakenDownAgo),
        viaChatId: demoRequestBuyChatId,
      ),
    ];
