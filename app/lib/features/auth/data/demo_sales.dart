// The practice SALES the demo build starts with (sales.dart keeps them), so every side of a sale can be seen from the
// demo student's sign-in at once:
//   - Chaim Weinberg took down his mini fridge and said he sold it to Yoni (the demo student): Yoni's chat with him
//     about it shows "You bought this. Rate Chaim Weinberg.", and his bell holds the ask;
//   - Yoni took down his rain jacket and said he sold it to Shmuel Tessler, who rated him for it: the sale is locked,
//     and "Ratings about you" shows the rating 'For the sale of “Rain jacket, size M”';
//   - Yoni's bookshelf is still up, and two students chatted with him about it, both writing: taking it down asks
//     "Did it sell?" with their names.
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
    ];
