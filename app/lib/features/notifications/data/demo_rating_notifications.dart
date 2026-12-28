// The made-up notifications about RATINGS the demo build starts with (rating_notifications.dart has their words):
// the demo business owner was told a student rated his Dorm Room Haircuts, and he is asked to rate Fade Street, a
// day after his chat with its owner began; the demo student was told staff removed his rating of Late Night Deli
// Run. Each matches a made-up rating or chat elsewhere (features/businesses/data/demo_service_ratings.dart,
// features/messages/data/demo_conversations.dart); the
// notifications feature imports neither listings nor businesses, so the names and addresses are typed here, and a
// test checks the files agree. Every word is invented.
//
// The demo student starts with one: staff removed his rating of Late Night Deli Run, and why (the made-up removed
// rating in demo_service_ratings.dart, with the same reason). The fourth kind reaches him as it happens (a
// requester settling a Looking For post with him).
import '../../../core/router/route_paths.dart';
import '../../auth/data/demo_sales.dart';
import '../../auth/data/people.dart';
import 'app_notification.dart';
import 'rating_notifications.dart';

/// The made-up rating notifications, dated back from [launchedAt] (when the app was opened), oldest first.
List<AppNotification> demoRatingNotifications(DateTime launchedAt) => <AppNotification>[
      AppNotification(
        id: 'note-demo-r1',
        recipientId: demoOwnerId,
        kind: ratingsKind,
        title: serviceRatedTitle,
        body: serviceRatedBody('Dorm Room Haircuts', 2),
        route: RoutePaths.serviceRatings('p01'),
        at: launchedAt.subtract(const Duration(days: 1)),
        read: true,
      ),
      AppNotification(
        id: 'note-demo-r2',
        recipientId: demoOwnerId,
        kind: ratingsKind,
        title: ratingAskTitle('Fade Street'),
        body: ratingAskBody,
        route: RoutePaths.rateService('b01'),
        at: launchedAt.subtract(const Duration(days: 1, hours: 6)),
      ),
      AppNotification(
        id: 'note-demo-r3',
        recipientId: demoStudentId,
        kind: ratingsKind,
        title: ratingRemovedTitle,
        body: ratingRemovedBody('Late Night Deli Run', demoRatingRemovedReason),
        route: RoutePaths.serviceRatings('b09'),
        hasReason: true,
        // The made-up rating was given 5 days before the app opened and removed 2 days after that.
        at: launchedAt.subtract(const Duration(days: 3)),
        read: true,
      ),
      // The practice sale (features/auth/data/demo_sales.dart): Chaim named the demo student as the buyer of his
      // fridge when he took it down, so the demo student is asked to rate him.
      AppNotification(
        id: 'note-demo-r4',
        recipientId: demoStudentId,
        kind: ratingsKind,
        title: saleAskTitle(demoPersonById(demoBoughtSellerId)!.displayName, demoBoughtListingTitle),
        body: saleAskBody,
        route: RoutePaths.chatRateSeller(demoBoughtChatId, demoBoughtListingId),
        at: launchedAt.subtract(demoBoughtTakenDownAgo),
        // Two days old and seen, like his other made-up notification, so the bell starts with no count.
        read: true,
      ),
      // The practice sale through a request (demo_sales.dart): Eitan sold the demo student his lamp through the demo
      // student's Looking For request, so the ask opens that request chat.
      AppNotification(
        id: 'note-demo-r5',
        recipientId: demoStudentId,
        kind: ratingsKind,
        title: saleAskTitle(demoPersonById(demoRequestBuySellerId)!.displayName, demoRequestBuyListingTitle),
        body: saleAskBody,
        route: RoutePaths.chatRateSeller(demoRequestBuyChatId, demoRequestBuyListingId),
        at: launchedAt.subtract(demoRequestBuyTakenDownAgo),
        read: true,
      ),
    ];

/// The reason staff gave for removing the demo student's rating of Late Night Deli Run: the same words as
/// demoRemovedReason in demo_service_ratings.dart (a test checks the two agree).
const String demoRatingRemovedReason = 'It calls the owner names, which a rating may not do.';
