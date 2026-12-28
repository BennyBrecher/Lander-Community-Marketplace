// What a notification from the SERVER says and where a tap on it leads: one row of listMyNotifications becomes the
// app's own [AppNotification], in the same words and with the same destination the practice copy uses for that kind
// (notifications_repository.dart, rating_notifications.dart and the features that raise them), so both builds read
// alike. [notificationFromServer] is the server build's only; the practice copy reads a few of the plain words here.
//
// What the server sends for each row: its kind, what it is about (a listing, a service, a Looking For post, an auction
// or a conversation, by number, with that thing's title, or no title once it is gone), who caused it (a username, or
// nobody for the ratings and the asks), when, and whether it was read. Everything below is worded from those alone.
// Where the server sends less than the practice copy shows, the sentence says only what is true:
//   - a message names the chat it is in, not its words (the server sends no message text);
//   - a review of a service that carries no reason does not say whether staff approved it (the service's page says):
//     it was approved, or the row was saved before a row could carry one;
//   - "A student rated you" and "A student rated your service" give no stars (the page it opens shows them);
//   - the ask to rate a seller opens the chat about the listing with the rating sheet up, as the practice copy does
//     (the server sends that chat with the row); it does not name the seller (the server does not send them). With no
//     such chat (it should not happen) it opens the listing's page.
//   - a claim on a Looking For post opens the post (whose page lists who claimed it), not the claimer's chat.
//
// "bounty_claim" is a claim on the student's own Looking For post (the claimer named), and "bounty_settled" a post
// its requester settled with the student (the requester named). Until export F (2026-12-27) the one word
// "bounty_claim" meant both, and the app told them apart by fetching the student's own posts. The server now says
// which event a row is: it sends a settle row stored under the old word as "bounty_settled" too.
//
// The notices about a student's own post that no student caused (LCM staff took it down or removed it, a Looking For
// post is about to end) are worded in post_notifications.dart, and the two about a rating the student reported in
// rating_notifications.dart. A kind this version of LCM does not know reads as [api.NotificationKind.unknown]: it
// says that there is news and that a reload shows it.
//
// The four kinds about an auction are worded in auction_notifications.dart from the auction the row carries: the
// reader's own view of it, as it stands when the bell is read. They are filed under Auctions (its switch in
// Settings). A row that carries no auction (it is gone, or the server is one release older) gets a plain true
// sentence and opens nothing.
//
// THE REASON (2026-12-28). When LCM staff turned down, took down, removed or canceled something of the reader's, the
// row carries the reason they typed, and its second line says it: reasonWords, and the words of the three files named
// above. The server puts it on the row of the thing's owner alone. A row without one reads as it did before.
//
// The three about hefker meals read as the practice copy's do (meal_notifications.dart). "Claimed" and "released" go
// to the student who gave the meal and are about the two students' chat, where LCM's status line says the same:
// "claimed" opens the meal's pass, "released" Home, and opening that chat marks either read. "Offered" goes to a
// student with an open Looking For request in Meals and opens Home, where the meal can be claimed.
//
// This file imports neither listings nor businesses (AGENTS.md rule 7): every row is named with plain values.
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/router/route_paths.dart';
import '../../../core/util/words.dart' show asSentence;
import '../../settings/data/notification_settings.dart';
import 'app_notification.dart';
import 'auction_notifications.dart';
import 'meal_notifications.dart';
import 'post_notifications.dart';
import 'rating_notifications.dart';

/// Which kinds of notice this version of LCM can word, as one number the server knows (lcm_server,
/// notifications/notice_levels.dart): it never sends an app a kind above the app's own level. It goes up by one when
/// kinds are added below. The bell's calls send it (serverpod_notifications.dart).
const int noticeLevel = 1;

/// The server's kinds each Settings switch covers, as the server groups them (lcm_server,
/// notifications/notification_groups.dart): a switch is off there when any of its kinds is. The FIRST kind of each
/// is the one a tap on the switch names to the server, which then saves the choice for the whole switch; each first
/// kind is older than export F, so a server one release behind knows it.
const Map<NotificationKind, List<api.NotificationKind>> serverKindsOfSwitch =
    <NotificationKind, List<api.NotificationKind>>{
  NotificationKind.messages: <api.NotificationKind>[
    api.NotificationKind.message,
    api.NotificationKind.meal_claimed,
    api.NotificationKind.meal_released,
    api.NotificationKind.meal_given_to_you,
    api.NotificationKind.meal_trade_paired,
    api.NotificationKind.meal_trade_canceled,
  ],
  NotificationKind.bookmarks: <api.NotificationKind>[api.NotificationKind.bookmark],
  NotificationKind.approvals: <api.NotificationKind>[
    api.NotificationKind.service_reviewed,
    api.NotificationKind.staff_took_down,
    api.NotificationKind.staff_deleted,
  ],
  NotificationKind.lookingFor: <api.NotificationKind>[
    api.NotificationKind.bounty_claim,
    api.NotificationKind.bounty_settled,
    api.NotificationKind.request_match,
    api.NotificationKind.meal_offered,
    api.NotificationKind.request_expiring,
  ],
  NotificationKind.ratings: <api.NotificationKind>[
    api.NotificationKind.service_rated,
    api.NotificationKind.student_rated,
    api.NotificationKind.rating_removed,
    api.NotificationKind.rating_ask,
    api.NotificationKind.rating_report_kept,
    api.NotificationKind.rating_report_removed,
  ],
  NotificationKind.auctions: <api.NotificationKind>[
    api.NotificationKind.outbid,
    api.NotificationKind.auction_won,
    api.NotificationKind.auction_closed,
    api.NotificationKind.auction_canceled,
  ],
};

/// The Settings switch the server's [kind] belongs to; null for "unknown", which belongs to none.
NotificationKind? switchOfServerKind(api.NotificationKind kind) {
  for (final MapEntry<NotificationKind, List<api.NotificationKind>> e in serverKindsOfSwitch.entries) {
    if (e.value.contains(kind)) return e.key;
  }
  return null;
}

/// Who did it, when the server names nobody (it always names someone for these kinds; this is only a fallback).
const String someoneWords = 'A student';

/// The second line of a row whose subject is gone (the server sends no title once it is).
const String goneWords = 'It is no longer on LCM.';

/// The second line that gives the [reason] staff typed: "Oak desk: The photos are not yours." One full stop at its end,
/// whether or not they typed one.
String reasonWords(String? title, String reason) =>
    title == null ? '$goneWords ${asSentence(reason)}' : '$title: ${asSentence(reason)}';

/// The first line of a "this may match your request" notice. [requestTitle] is the recipient's own request.
String requestMatchServerTitle(api.NotificationSubjectKind about, String? requestTitle) {
  final String what = about == api.NotificationSubjectKind.service ? 'service' : 'listing';
  return requestTitle == null
      ? 'A new $what may match one of your requests'
      : 'A new $what may match your request \u201C$requestTitle\u201D';
}

/// The words of a message notification's second line: the chat it is in.
String messageBody(String? chatTitle) => chatTitle == null ? 'Wrote to you' : 'Wrote to you about “$chatTitle”';

/// A review of a service: whether it was approved is on the service's own page.
const String serviceReviewedTitle = 'College staff reviewed your service';
String serviceReviewedBody(String? name) =>
    name == null ? 'Open it to see what they decided.' : '$name: open it to see what they decided.';

/// A claim on the reader's own post, and a post its requester settled with the reader. The last two words stay together
/// (a non-breaking space), so neither line ends with a word alone.
String claimedTitle(String actor) => '$actor claimed your Looking For\u00A0post';
String settledWithYouTitle(String actor) => '$actor settled their Looking For post with\u00A0you';

/// "A student rated you" for a post or a sale, without the stars the server does not send.
String studentRatedServerBody(api.NotificationSubjectKind about, String? title) {
  if (title == null) return 'Open it to see the rating.';
  return switch (about) {
    api.NotificationSubjectKind.listing => 'For the sale of “$title”',
    api.NotificationSubjectKind.auction => 'For the auction of “$title”',
    _ => 'For “$title”',
  };
}

/// "Staff removed your rating": of which thing, and the [reason] they typed ("Your rating of Fade Street: It names
/// another student."). A row saved before it carried one says only which.
String ratingRemovedServerBody(api.NotificationSubjectKind about, String? title, {String? reason}) {
  final String which = title == null
      ? 'One of your ratings'
      : switch (about) {
          api.NotificationSubjectKind.service => 'Your rating of $title',
          api.NotificationSubjectKind.listing => 'Your rating for the sale of “$title”',
          api.NotificationSubjectKind.auction => 'Your rating for the auction of “$title”',
          _ => 'Your rating for “$title”',
        };
  return reason == null ? which : '$which: ${asSentence(reason)}';
}

/// The ask to rate the seller of a listing the student bought.
String saleAskServerTitle(String? item) => item == null ? 'An item was sold to you' : '“$item” was sold to you';

/// The ask to rate a service, when its name is gone.
const String ratingAskNoNameTitle = 'How was the service you used?';

/// The four auction kinds' first lines for a row that carries no auction: they say what happened and open nothing.
/// (With its auction a row is worded by auctionNoticeWords, auction_notifications.dart.)
const String outbidTitle = 'Someone bid more than you';
const String auctionWonTitle = 'You won an auction';
const String auctionClosedTitle = 'An auction you follow has ended';
const String auctionCanceledTitle = 'An auction you follow was canceled';

/// The two lines of a kind this version of LCM does not know: the page was opened before the server learned it.
const String unknownNoticeTitle = 'LCM has news this version cannot show';
const String unknownNoticeBody = 'Reload LCM to see it.';

/// The app's notification for the server's [view], sent to the student [recipientId]. [now] is this device's clock
/// (only "request_expiring" reads it: "ends tomorrow"). Its id is the server's number as text.
AppNotification notificationFromServer(
  api.NotificationView view, {
  required String recipientId,
  required DateTime now,
}) {
  final String id = '${view.subjectId}';
  final String? title = view.subjectTitle;
  final String actor = view.actorUsername ?? someoneWords;
  final api.NotificationSubjectKind about = view.subjectKind;
  final String? sent = view.staffReason?.trim();
  final String? reason = sent == null || sent.isEmpty ? null : sent;

  AppNotification note(
    NotificationKind kind,
    String first,
    String second,
    String route, {
    String? conversationId,
    bool hasReason = false,
  }) =>
      AppNotification(
        id: '${view.id}',
        recipientId: recipientId,
        kind: kind,
        title: first,
        body: second,
        route: route,
        at: view.createdAt.toLocal(),
        actorId: view.actorId == null ? null : '${view.actorId}',
        conversationId: conversationId,
        hasReason: hasReason,
        read: view.readAt != null,
      );

  // One of the four auction kinds, worded from the auction the row carries (none: the plain line, and no page).
  AppNotification auctionNote(AuctionNotice which) {
    // Read for a cancel, and never for a reader who is not its seller: the server sends it to nobody else.
    final String? sellerReason =
        which == AuctionNotice.canceled && (view.auction?.isMine ?? view.auction == null) ? reason : null;
    final ({String first, String second, String route}) words =
        auctionNoticeWords(which, _auctionFacts(view.auction), title, sellerReason: sellerReason);
    return note(auctionsKind, words.first, words.second, words.route, hasReason: sellerReason != null);
  }

  // One of the two about a rating the recipient reported: a rating of their service, or of themselves.
  AppNotification reportNote(String first) => about == api.NotificationSubjectKind.service
      ? note(ratingsKind, first, title ?? goneWords, RoutePaths.serviceRatings(id))
      : note(ratingsKind, first, ratingReportAboutYouBody, RoutePaths.myRatings);

  // One of the three about the recipient's own post, worded in post_notifications.dart.
  AppNotification postNote(
    NotificationKind kind,
    ({String first, String second}) words,
    String route, {
    bool hasReason = false,
  }) =>
      note(kind, words.first, words.second, route, hasReason: hasReason);

  return switch (view.kind) {
    api.NotificationKind.message => note(
        NotificationKind.messages,
        actor,
        messageBody(title),
        RoutePaths.chat(id),
        conversationId: id,
      ),
    api.NotificationKind.bookmark => note(
        NotificationKind.bookmarks,
        '$actor bookmarked your ${about == api.NotificationSubjectKind.service ? 'service' : 'listing'}',
        title ?? goneWords,
        subjectRoute(about, id),
      ),
    // One word covers yes and no. Only a service that was turned down carries a reason; with none it was approved, or
    // the row was saved before a row could carry one.
    api.NotificationKind.service_reviewed => note(
        NotificationKind.approvals,
        reason == null ? serviceReviewedTitle : serviceNotApprovedTitle,
        reason == null ? serviceReviewedBody(title) : reasonWords(title, reason),
        RoutePaths.service(id),
        hasReason: reason != null,
      ),
    // A student claimed the recipient's own Looking For post. (A settle has its own word, below.)
    api.NotificationKind.bounty_claim => note(
        NotificationKind.lookingFor,
        claimedTitle(actor),
        title ?? goneWords,
        RoutePaths.bounty(id),
      ),
    api.NotificationKind.service_rated => note(
        ratingsKind,
        serviceRatedTitle,
        title ?? 'Your service',
        RoutePaths.serviceRatings(id),
      ),
    api.NotificationKind.student_rated => note(
        ratingsKind,
        studentRatedTitle,
        studentRatedServerBody(about, title),
        RoutePaths.myRatings,
      ),
    api.NotificationKind.rating_removed => note(
        ratingsKind,
        ratingRemovedTitle,
        ratingRemovedServerBody(about, title, reason: reason),
        switch (about) {
          // Its ratings open, as in the practice copy.
          api.NotificationSubjectKind.service => RoutePaths.serviceRatings(id),
          // A rating for an auction the student won: the listing's page, when the row carries the auction.
          api.NotificationSubjectKind.auction when view.auction?.listingId != null =>
            RoutePaths.listing('${view.auction!.listingId}'),
          _ => subjectRoute(about, id),
        },
        hasReason: reason != null,
      ),
    api.NotificationKind.rating_ask => about == api.NotificationSubjectKind.service
        ? note(
            ratingsKind,
            title == null ? ratingAskNoNameTitle : ratingAskTitle(title),
            ratingAskBody,
            RoutePaths.rateService(id),
          )
        : note(
            ratingsKind,
            saleAskServerTitle(title),
            saleAskBody,
            view.conversationId == null
                ? subjectRoute(about, id)
                : RoutePaths.chatRateSeller('${view.conversationId}', id),
          ),
    api.NotificationKind.outbid => auctionNote(AuctionNotice.outbid),
    api.NotificationKind.auction_won => auctionNote(AuctionNotice.won),
    api.NotificationKind.auction_closed => auctionNote(AuctionNotice.closed),
    api.NotificationKind.auction_canceled => auctionNote(AuctionNotice.canceled),
    // A listing or a service that may answer one of the recipient's own open Looking For requests. The subject is
    // the new post, so a tap opens it; the request's title says which request it is about.
    api.NotificationKind.request_match => note(
        NotificationKind.lookingFor,
        requestMatchServerTitle(about, view.requestTitle),
        title ?? goneWords,
        subjectRoute(about, id),
      ),
    // A student claimed the meal the recipient gave. The row is about the two students' chat (its title is the
    // meal's: "Lunch, Tue 15 Dec"); it opens the meal's pass, or the chat once the meal itself is gone.
    api.NotificationKind.meal_claimed => note(
        mealsKind,
        mealClaimedTitle(actor, view.meal?.type.name ?? mealWord),
        title == null ? goneWords : mealClaimedBody(title),
        view.meal == null ? subjectRoute(about, id) : RoutePaths.mealPass('${view.meal!.id}'),
        conversationId: about == api.NotificationSubjectKind.conversation ? id : null,
      ),
    // The student who claimed it gave it back: it is on Home again, up for a claim. The row carries the meal as it
    // stands now: once it is no longer up, the second line says why.
    api.NotificationKind.meal_released => note(
        mealsKind,
        mealReleasedTitle(actor, view.meal?.type.name ?? mealWord),
        title == null ? goneWords : mealNowBody(title, _mealNow(view, recipientId)) ?? mealReleasedBody(title),
        RoutePaths.home,
        conversationId: about == api.NotificationSubjectKind.conversation ? id : null,
      ),
    // A meal was given while the recipient has an open Looking For request in Meals: Home is where it is claimed.
    // Once it is no longer up (taken back, claimed, over), the second line says so and promises no claim; once the
    // recipient claimed it themselves, it opens their pass.
    api.NotificationKind.meal_offered => note(
        mealOfferedKind,
        mealOfferedTitle(actor, view.meal?.type.name ?? mealWord),
        title == null ? goneWords : mealNowBody(title, _mealNow(view, recipientId)) ?? mealOfferedBody(title),
        _mealNow(view, recipientId) == MealNow.yours ? RoutePaths.mealPass('${view.meal!.id}') : RoutePaths.home,
      ),
    // A student answered the recipient's ask and gave them their meal: it opens the pass.
    api.NotificationKind.meal_given_to_you => note(
        mealsKind,
        mealGivenToYouTitle(actor, view.meal?.type.name ?? mealWord),
        pickUpUnderBody(actor, dish: view.meal?.dishName),
        view.meal == null ? RoutePaths.home : RoutePaths.mealPass('${view.meal!.id}'),
        conversationId: about == api.NotificationSubjectKind.conversation ? id : null,
      ),
    // The recipient's trade paired: it opens the pass of the meal they get.
    // Once that trade was canceled (the meal taken back, or gone), it says so and opens Home, not a pass that is gone.
    api.NotificationKind.meal_trade_paired => note(
        mealsKind,
        _tradeCanceled(view)
            ? tradeWasCanceledTitle(actor, view.meal?.type.name ?? mealWord)
            : tradePairedTitle(actor, view.meal?.type.name ?? mealWord),
        _tradeCanceled(view) ? tradeWasCanceledBody : pickUpUnderBody(actor, dish: view.meal?.dishName),
        _tradeCanceled(view) ? RoutePaths.home : RoutePaths.mealPass('${view.meal!.id}'),
        conversationId: about == api.NotificationSubjectKind.conversation ? id : null,
      ),
    api.NotificationKind.meal_trade_canceled => note(
        mealsKind,
        tradeCanceledTitle(actor, view.meal?.type.name ?? mealWord),
        title == null ? goneWords : tradeCanceledBody(title),
        RoutePaths.home,
        conversationId: about == api.NotificationSubjectKind.conversation ? id : null,
      ),
    // A requester settled their Looking For post with the recipient, who had claimed it.
    api.NotificationKind.bounty_settled => note(
        NotificationKind.lookingFor,
        settledWithYouTitle(actor),
        title ?? goneWords,
        RoutePaths.bounty(id),
      ),
    api.NotificationKind.staff_took_down => postNote(
        NotificationKind.approvals,
        staffTookDownWords(_noticePost(about), title, reason: reason),
        subjectRoute(about, id),
        hasReason: reason != null,
      ),
    // The post is gone for good: there is no page to open.
    api.NotificationKind.staff_deleted => postNote(
        NotificationKind.approvals,
        staffDeletedWords(_noticePost(about), title, reason: reason),
        '',
        hasReason: reason != null,
      ),
    api.NotificationKind.request_expiring => postNote(
        NotificationKind.lookingFor,
        requestExpiringWords(title, endsAt: view.subjectEndsAt?.toLocal(), now: now),
        RoutePaths.bounty(id),
      ),
    api.NotificationKind.rating_report_kept => reportNote(ratingReportKeptTitle),
    api.NotificationKind.rating_report_removed => reportNote(ratingReportRemovedTitle),
    // It belongs to no switch on the server; here every notice is filed somewhere, and news from LCM itself sits with
    // what staff decide.
    api.NotificationKind.unknown => note(NotificationKind.approvals, unknownNoticeTitle, unknownNoticeBody, ''),
  };
}

/// Which sort of the recipient's own posts a row is about; null for a subject that is not one.
NoticePost? _noticePost(api.NotificationSubjectKind about) => switch (about) {
      api.NotificationSubjectKind.listing => NoticePost.listing,
      api.NotificationSubjectKind.service => NoticePost.service,
      api.NotificationSubjectKind.looking_for => NoticePost.lookingFor,
      api.NotificationSubjectKind.auction ||
      api.NotificationSubjectKind.conversation ||
      api.NotificationSubjectKind.meal =>
        null,
    };

/// What the row's reader may know about its auction now, in the plain values auction_notifications.dart takes; null
/// when the row carries no auction.
AuctionNoticeFacts? _auctionFacts(api.AuctionView? auction) => auction == null
    ? null
    : (
        open: auction.status == api.AuctionStatus.open,
        mine: auction.isMine ?? false,
        bidByMe: auction.iBid ?? false,
        wonByMe: auction.iWon ?? false,
        bidCount: auction.bidCount,
        topBidDollars: auction.currentBidCents == null ? null : auction.currentBidCents! ~/ 100,
        winnerName: auction.winnerUsername,
        listingId: auction.listingId == null ? null : '${auction.listingId}',
        chatId: auction.conversationId == null ? null : '${auction.conversationId}',
      );

/// True when the meal of a "trade is set" notice is no longer the reader's to pick up: the trade was canceled (both
/// meals taken back) or the server no longer shows it.
bool _tradeCanceled(api.NotificationView view) =>
    view.meal == null || view.meal!.state == api.MealOfferState.withdrawn;

/// Where the meal of a row about a meal that was up for a claim stands now, as the server sent it for
/// [recipientId] to see. A row whose meal the server no longer shows them is [MealNow.gone].
MealNow _mealNow(api.NotificationView view, String recipientId) {
  final api.MealOfferView? meal = view.meal;
  if (meal == null) return MealNow.gone;
  return switch (meal.state) {
    api.MealOfferState.open => MealNow.up,
    api.MealOfferState.claimed => '${meal.claimerId}' == recipientId ? MealNow.yours : MealNow.claimed,
    api.MealOfferState.withdrawn => MealNow.takenBack,
    api.MealOfferState.over => MealNow.over,
  };
}

/// The page of what a row is about: a listing's, a service's, a Looking For post's or a chat. An auction has no page
/// of its own, so by its number alone it opens nothing: the empty address (the page of an auction notice comes from
/// auctionNoticeWords, which knows the auction's listing and chat). A hefker meal has no page of its own either
/// (only a claimed one has a pass, and only for its two students): it is on Home's "Meals today" row.
String subjectRoute(api.NotificationSubjectKind about, String id) => switch (about) {
      api.NotificationSubjectKind.listing => RoutePaths.listing(id),
      api.NotificationSubjectKind.service => RoutePaths.service(id),
      api.NotificationSubjectKind.looking_for => RoutePaths.bounty(id),
      api.NotificationSubjectKind.conversation => RoutePaths.chat(id),
      api.NotificationSubjectKind.auction => '',
      api.NotificationSubjectKind.meal => RoutePaths.home,
    };
