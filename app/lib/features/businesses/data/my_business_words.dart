// The words the business dashboard uses, as plain functions with no screen in them, so a test checks each one and
// the phone and the desktop layout can never say a thing two ways.
//
// What the data does not hold is never said: a notification about a service names no student (the server sends
// none), so a bookmark reads "Someone bookmarked ..." and never "<a name> bookmarked ...".
import '../../../core/util/words.dart';
import 'business.dart';
import 'my_business.dart';

/// The page's name, wherever it is said (its header, the rail, Account's row).
const String myBusinessTitle = 'Business dashboard';

/// What the chip at the top says about who is looking.
String myBusinessWhoWords(MyBusiness business) =>
    business.services.any((MyService s) => s.status == BusinessStatus.available) ? 'Business Owner' : 'Your services';

/// The sentence under it: what this dashboard covers.
const String myBusinessScopeWords = 'Everything here is about your own services. Only you see it.';

/// What a new service is and how it gets on the hub, for a student who has none yet.
const String myBusinessEmptyTitle = 'No services yet';
const String myBusinessEmptyWords =
    'A service is something you do for other students: haircuts, tutoring, repairs, food. Create one here. College '
    'staff approve it first, and then it goes on the Service Hub.';

/// "Waiting for your reply" and "You replied": the mark on a chat.
const String waitingForReplyWords = 'Waiting for your reply';
const String youRepliedWords = 'You replied';

/// What "Delete" does, said before it is done. [days] is how long an unlisted service is kept.
String deleteServiceWords(int days) =>
    'It goes Unlisted now: off the Service Hub and out of search. Students who bookmarked it can still open it for '
    '${plural(days, 'more day')}. After that it is deleted for good. You cannot put it back.';

/// What the page says once a service was deleted.
String deletedServiceWords(String name, int days) =>
    '$name is unlisted. It is deleted for good in ${plural(days, 'day')}.';

/// How long an unlisted service has left: "18 days left", "1 day left", "Deleted today".
String daysLeftWords(int days) => days <= 0 ? 'Deleted today' : '${plural(days, 'day')} left';

/// One sentence on what a service's status means for its owner, as the dashboard's Services page says it.
String statusMeansWords(MyService service, DateTime now) => switch (service.status) {
      BusinessStatus.waiting => 'College staff are reviewing it. Nothing to do.',
      BusinessStatus.available => 'On the Service Hub and in search.',
      BusinessStatus.notApproved => 'Not approved: ${service.reviewNote ?? 'no reason was given.'}',
      BusinessStatus.unlisted => _unlistedWords(service, now),
    };

/// What the owner is told of a service LCM staff unlisted: the sentence its own page says on a phone.
const String staffTookServiceDownWords = 'LCM staff took this service down.';

String _unlistedWords(MyService service, DateTime now) {
  final DateTime? since = service.unlistedAt;
  final int? left = service.daysLeft(now);
  // One LCM staff unlisted says so where the owner's own unlisting is dated: the owner did not do this one.
  final String start = service.takenDownByStaff
      ? staffTookServiceDownWords
      : since == null
          ? 'Unlisted.'
          : 'Unlisted since ${dateWords(since)}.';
  if (left == null) return start;
  return left <= 0
      ? '$start It is deleted for good today.'
      : '$start Students who bookmarked it can open it for ${plural(left, 'more day')}; then it is deleted for good.';
}

/// When a service was sent for review and, when the answer says, what college staff then did and when: "Sent for
/// review 40 days ago. Approved 39 days ago." Null for a service with no date (a demo one that was always there).
String? serviceDatesWords(MyService service, DateTime now) {
  final DateTime? created = service.createdAt;
  if (created == null) return null;
  final String sent = 'Sent for review ${agoWords(created, now)}.';
  final DateTime? reviewed = service.reviewedAt;
  if (reviewed == null) return sent;
  return switch (service.status) {
    BusinessStatus.available => '$sent Approved ${agoWords(reviewed, now)}.',
    BusinessStatus.notApproved => '$sent Not approved ${agoWords(reviewed, now)}.',
    // An unlisted service does not say how its review went, and one waiting again has a new review ahead of it.
    BusinessStatus.unlisted || BusinessStatus.waiting => sent,
  };
}

/// True once a service has been on the Service Hub at some time: only then can anyone have opened it, bookmarked it
/// or written about it, so only then does it have figures and a chart worth showing.
bool hasFigures(MyService service) =>
    service.status == BusinessStatus.available ||
    service.status == BusinessStatus.unlisted ||
    service.viewsTotal + service.bookmarksTotal + service.chatsTotal > 0;

/// What one thing that happened reads as, newest first on the Activity page.
String eventWords(MyServiceEvent event) => switch (event.kind) {
      MyServiceEventKind.message => 'New message about ${event.serviceName}',
      MyServiceEventKind.bookmark => 'Someone bookmarked ${event.serviceName}',
      MyServiceEventKind.approved => 'Approved: ${event.serviceName}',
      MyServiceEventKind.notApproved => 'Not approved: ${event.serviceName}',
      MyServiceEventKind.reviewed => 'College staff reviewed ${event.serviceName}',
      MyServiceEventKind.other => 'News about ${event.serviceName}',
    };

/// Account's one-line summary under "Business dashboard": "3 services. 2 chats waiting for your reply."
String myBusinessSummaryWords(MyBusiness business) {
  final String services = plural(business.services.length, 'service');
  final int waiting = business.awaitingReply;
  return waiting == 0
      ? '$services. No chats waiting for your reply.'
      : '$services. ${plural(waiting, 'chat')} waiting for your reply.';
}

/// A figure with its recent part: "214 in all".
String inAllWords(int total) => '${countWords(total)} in all';

// ─── Needs you ────────────────────────────────────────────────────────────────────────────────────────────────────

/// The kinds of thing the "Needs you" list holds.
enum MyNeedKind {
  /// A student wrote and the owner has not answered: "Open chat".
  reply,

  /// College staff turned a service down, with a reason: "Edit and send again".
  notApproved,

  /// An unlisted service counting down its days. Nothing to do; said so the owner is not surprised.
  unlisted,

  /// A service college staff are still reviewing. Nothing to do.
  waiting,
}

/// One line of the list: its sentence, and what it is about (a chat, or a service).
class MyNeed {
  const MyNeed({required this.kind, required this.words, this.chat, this.service});

  final MyNeedKind kind;
  final String words;
  final MyServiceChat? chat;
  final MyService? service;

  /// True for the two kinds that have a button; the other two only inform.
  bool get hasAction => kind == MyNeedKind.reply || kind == MyNeedKind.notApproved;
}

/// The one calm line when the list is empty.
const String nothingNeedsYouWords = 'Nothing needs you right now.';

/// What the owner should act on or know, in the order it matters: the chats waiting for an answer (newest first),
/// then each service that was turned down, each that is unlisted, and each that is waiting for review.
List<MyNeed> needsOf(MyBusiness business, DateTime now) => <MyNeed>[
      for (final MyServiceChat chat in business.inbox)
        if (chat.fromOther)
          MyNeed(
            kind: MyNeedKind.reply,
            chat: chat,
            words: keepLastTwo('${chat.otherName} is waiting for your reply about ${chat.serviceName}.'),
          ),
      for (final MyService s in business.services)
        if (s.status == BusinessStatus.notApproved)
          MyNeed(
            kind: MyNeedKind.notApproved,
            service: s,
            words: keepLastTwo(
              s.reviewNote == null
                  ? '${s.name} was not approved. No reason was given.'
                  : '${s.name} was not approved: ${s.reviewNote}',
            ),
          ),
      for (final MyService s in business.services)
        if (s.status == BusinessStatus.unlisted)
          MyNeed(
            kind: MyNeedKind.unlisted,
            service: s,
            // One LCM staff took down says who did it, as the Services page does.
            words: keepLastTwo(
              switch ((s.daysLeft(now) ?? 0, s.takenDownByStaff)) {
                (<= 0, true) => 'LCM staff took ${s.name} down. It is deleted for good today.',
                (<= 0, false) => '${s.name} is unlisted and is deleted for good today.',
                (final int days, true) =>
                  'LCM staff took ${s.name} down: ${daysLeftWords(days)}, then it is deleted for good.',
                (final int days, false) =>
                  '${s.name} is unlisted: ${daysLeftWords(days)}, then it is deleted for good.',
              },
            ),
          ),
      for (final MyService s in business.services)
        if (s.status == BusinessStatus.waiting)
          MyNeed(
            kind: MyNeedKind.waiting,
            service: s,
            words: keepLastTwo('${s.name}: college staff are reviewing it. Nothing to do.'),
          ),
    ];
