// The four notifications about ratings (rules approved 2026-12-14), their words and where each one leads, written
// once: the demo's ratings raise them through these, the demo's made-up ones are built from them, and a test reads
// them here. They match the server's four kinds:
//   service_rated   a student rated your service        → the service's own page, its ratings open, where its owner
//                                                         may report one
//   student_rated   a student rated you                 → the list of the ratings about you (Account)
//   rating_removed  staff removed your rating, and why  → the service (its ratings open) or the Looking For post it
//                                                         was about
//   rating_ask      a day after your chat about a service began: how was it?  → the service with its rating sheet
//                   (taken away once the student rates that service). Or: the seller marked a listing as sold to
//                   you → your chat with them about it, with the rating sheet (taken away once you rate the seller,
//                   or when the seller names someone else)
// A rating of a seller for a sale tells the seller "A student rated you" too, and opens the ratings about them.
// Two more answer a student who reported a rating (export F, 2026-12-27), and lead where rating_removed's do for a
// service, and to the ratings about them for a rating of the student:
//   rating_report_kept      staff kept the rating you reported
//   rating_report_removed   staff removed it
// None of them says who wrote a rating: only staff see that.
//
// This file imports neither listings nor businesses (AGENTS.md rule 7): each one names what it is about with plain
// values (a name and a page's address).
import '../../../core/router/route_paths.dart';
import '../../../core/util/words.dart' show asSentence;
import '../../auth/data/ratings.dart';
import '../../settings/data/notification_settings.dart';
import 'app_notification.dart';
import 'notifications_repository.dart';
import 'server_notification_words.dart' show goneWords;

/// The first lines of the four.
const String serviceRatedTitle = 'A student rated your service';
const String studentRatedTitle = 'A student rated you';
const String ratingRemovedTitle = 'Staff removed your rating';
String ratingAskTitle(String serviceName) => 'How was $serviceName?';
const String ratingReportKeptTitle = 'Staff kept the rating you reported';
const String ratingReportRemovedTitle = 'Staff removed the rating you reported';

/// The second lines.
String serviceRatedBody(String serviceName, int stars) => '$serviceName · ${starsInWords(stars)}';
String studentRatedBody(int stars, String? postTitle) =>
    postTitle == null ? starsInWords(stars) : '${starsInWords(stars)} · for “$postTitle”';
String ratingRemovedBody(String what, String reason) => 'Your rating of $what: ${asSentence(reason)}';

/// The second line of the two about a report, when the reported rating was of the student and not of their service
/// (then it is the service's name).
const String ratingReportAboutYouBody = 'A rating about you';
const String ratingAskBody = 'You and its owner wrote to each other. Rate it to help other students choose.';

/// The ask to rate a seller: "Chaim Weinberg marked “Mini fridge” as sold to you" and "How did it go?". The item's
/// title is in curly quotes, as in the other rating lines. The first line ends with no full stop, as the other
/// notifications' first lines do.
String saleAskTitle(String sellerName, String item) => '$sellerName marked “$item” as sold to you';
const String saleAskBody = 'How did it go?';

/// The second line of "A student rated you" for a sale: "4 stars, Very good · for the sale of “Mini fridge”".
String saleRatedBody(int stars, String? title) =>
    title == null ? starsInWords(stars) : '${starsInWords(stars)} · for the sale of “$title”';

/// Where a notice about a reported rating leads: the service's page with its ratings open, or the ratings about you.
String reportedRatingRoute(String? serviceId) =>
    serviceId == null ? RoutePaths.myRatings : RoutePaths.serviceRatings(serviceId);

/// The kind every one of them is filed under: its Settings switch.
const NotificationKind ratingsKind = NotificationKind.ratings;

/// True for a notification whose second line is shown whole in the bell's list, however many lines it takes: the reason
/// staff typed is the point of it, so it is never cut. (One about a removed rating was whole before it held a reason.)
bool showsWholeBody(AppNotification n) => n.hasReason || (n.kind == ratingsKind && n.title == ratingRemovedTitle);

/// True for the ask to rate the service whose rating page is [rateRoute].
bool isRatingAsk(AppNotification n, String rateRoute) => n.kind == ratingsKind && n.route == rateRoute;

/// True for [studentId]'s ask to rate the seller of the listing [listingId].
bool isSaleAsk(AppNotification n, {required String studentId, required String listingId}) =>
    n.kind == ratingsKind &&
    n.recipientId == studentId &&
    Uri.parse(n.route).queryParameters[RoutePaths.rateSellerParam] == listingId;

extension RatingNotifications on NotificationsStore {
  /// Tells a service's owner a student rated it (or changed their rating).
  void serviceRated({
    required String ownerId,
    required String serviceId,
    required String serviceName,
    required int stars,
  }) =>
      raise(
        recipientId: ownerId,
        kind: ratingsKind,
        title: serviceRatedTitle,
        body: serviceRatedBody(serviceName, stars),
        route: RoutePaths.serviceRatings(serviceId),
      );

  /// Tells a student another student rated them when settling a Looking For post.
  void studentRated({required String studentId, required int stars, String? postTitle}) => raise(
        recipientId: studentId,
        kind: ratingsKind,
        title: studentRatedTitle,
        body: studentRatedBody(stars, postTitle),
        route: RoutePaths.myRatings,
      );

  /// Tells a rater staff removed their rating of [what], and why. [route] is the page of what it was about.
  void ratingRemoved({
    required String raterId,
    required String what,
    required String reason,
    required String route,
  }) =>
      raise(
        recipientId: raterId,
        kind: ratingsKind,
        title: ratingRemovedTitle,
        body: ratingRemovedBody(what, reason),
        route: route,
        hasReason: true,
      );

  /// Takes back [raterId]'s notice that staff removed their rating, which opens [route]: staff put the rating back, so
  /// the reason in it no longer holds. (On the server too.)
  void takeBackRatingRemoved({required String raterId, required String route}) => drop(
        (AppNotification n) =>
            n.kind == ratingsKind && n.recipientId == raterId && n.title == ratingRemovedTitle && n.route == route,
      );

  /// Tells [reporterId] what staff decided about a rating they reported: kept, or removed. [serviceId] and
  /// [serviceName] when it was of their service; without them it was a rating of the student.
  void ratingReportDecided({
    required String reporterId,
    required bool kept,
    String? serviceId,
    String? serviceName,
  }) =>
      raise(
        recipientId: reporterId,
        kind: ratingsKind,
        title: kept ? ratingReportKeptTitle : ratingReportRemovedTitle,
        body: serviceId == null ? ratingReportAboutYouBody : (serviceName ?? goneWords),
        route: reportedRatingRoute(serviceId),
      );

  /// Takes back [reporterId]'s notice that a rating they reported was removed: staff put it back. A notice does not
  /// say which rating it is about, so exactly one goes, as on the server: the first one made since [removedAt] about
  /// the same service (or about the student).
  void takeBackReportRemoved({required String reporterId, required DateTime removedAt, String? serviceId}) {
    String? first;
    drop((AppNotification n) {
      final bool one = n.recipientId == reporterId &&
          n.kind == ratingsKind &&
          n.title == ratingReportRemovedTitle &&
          n.route == reportedRatingRoute(serviceId) &&
          !n.at.isBefore(removedAt);
      if (!one) return false;
      first ??= n.id;
      return n.id == first;
    });
  }

  /// Takes away [studentId]'s ask to rate the service whose rating page is [rateRoute]: they rated it.
  void dropRatingAsk({required String studentId, required String rateRoute}) =>
      drop((AppNotification n) => n.recipientId == studentId && isRatingAsk(n, rateRoute));

  /// Asks [studentId], whom the seller [sellerName] just named as the buyer of [title], to rate them: it opens their
  /// chat [conversationId] about the listing [listingId] with the rating sheet. One ask per student and listing: an
  /// earlier one about the same listing gives way to this one.
  void saleRatingAsk({
    required String studentId,
    required String sellerName,
    required String title,
    required String conversationId,
    required String listingId,
  }) {
    dropSaleAsk(studentId: studentId, listingId: listingId);
    raise(
      recipientId: studentId,
      kind: ratingsKind,
      title: saleAskTitle(sellerName, title),
      body: saleAskBody,
      route: RoutePaths.chatRateSeller(conversationId, listingId),
    );
  }

  /// Takes away [studentId]'s ask to rate the seller of the listing [listingId]: they rated, or the seller named
  /// someone else.
  void dropSaleAsk({required String studentId, required String listingId}) =>
      drop((AppNotification n) => isSaleAsk(n, studentId: studentId, listingId: listingId));

  /// Follows the people's ratings on this phone (demo build): a rating of a seller for a sale, new or changed in
  /// [after], tells the seller "A student rated you" and takes the buyer's ask away. A report, a removal or a restore
  /// changes none of what is compared, so it tells nobody.
  void noticeSaleRatings(List<Rating>? before, List<Rating> after) {
    final Map<String, Rating> was = <String, Rating>{for (final Rating r in before ?? const <Rating>[]) r.id: r};
    for (final Rating r in after) {
      if (r.basis != RatingBasis.sale || r.removed) continue;
      final Rating? old = was[r.id];
      final bool changed = old == null ||
          old.basis != r.basis ||
          old.bountyId != r.bountyId ||
          old.stars != r.stars ||
          old.body != r.body ||
          old.updatedAt != r.updatedAt;
      if (!changed) continue;
      dropSaleAsk(studentId: r.raterId, listingId: r.bountyId);
      raise(
        recipientId: r.ratedId,
        kind: ratingsKind,
        title: studentRatedTitle,
        body: saleRatedBody(r.stars, r.basedOnTitle),
        route: RoutePaths.myRatings,
      );
    }
  }

  /// Asks a student to rate a service they chatted with its owner about. Delivered to the bell only: it arrives by
  /// itself, not because someone just did something.
  void ratingAsk({required String studentId, required String serviceId, required String serviceName}) => raise(
        recipientId: studentId,
        kind: ratingsKind,
        title: ratingAskTitle(serviceName),
        body: ratingAskBody,
        route: RoutePaths.rateService(serviceId),
        banner: false,
      );
}
