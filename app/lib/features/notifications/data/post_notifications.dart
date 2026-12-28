// The notices LCM sends a student about a post of their own when no student caused them (export F, 2026-12-27): LCM
// staff took it down, LCM staff removed it for good, or a Looking For post is about to end. Their words are written
// once: the server build words the server's rows with them (server_notification_words.dart), and the practice copy
// raises its own from them.
//   staff_took_down   it is off LCM, and staff can still put it back   → the post
//   staff_deleted     it is gone for good                              → nothing to open
//   request_expiring  the Looking For post ends in a few days          → the post
// None of them says who on staff did it. The two about staff say why, in the reason staff typed (2026-12-28: "for every
// staff action against a student's post, staff type a reason and the owner reads it in the notice"). A row saved before
// that has no reason, and reads as it did.
//
// This file imports neither listings nor businesses (AGENTS.md rule 7), and not the server's own types: a post is
// named with plain values (which sort it is, its title, when it ends).
import 'package:flutter/widgets.dart' show IconData;

import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart' show asSentence;
import '../../settings/data/notification_settings.dart';
import 'app_notification.dart';
import 'notifications_repository.dart';
import 'server_notification_words.dart' show goneWords, reasonWords;

/// Which sort of post a notice is about.
enum NoticePost { listing, service, lookingFor }

/// What follows the post's title on the second lines: "Oak desk · it is gone for good".
const String goneForGoodNoticeWords = 'it is gone for good';
const String renewNoticeWords = 'renew it to keep it up';

/// The first line of "about to end" when the row does not say when.
const String requestEndingSoonTitle = 'Your Looking For post is about to end';
const String requestEndedTitle = 'Your Looking For post has ended';

/// "LCM staff took down your listing". [post] is null only for a subject no such notice is sent about. With the
/// [reason] staff typed the second line is "Oak desk: The photos are not yours." The last space of a first line is a
/// non-breaking one, so it never ends with a word alone on a line.
({String first, String second}) staffTookDownWords(NoticePost? post, String? title, {String? reason}) => (
      first: switch (post) {
        NoticePost.listing => 'LCM staff took down your\u00A0listing',
        NoticePost.service => 'LCM staff took down your\u00A0service',
        NoticePost.lookingFor => 'LCM staff closed your Looking For\u00A0post',
        null => 'LCM staff took down one of your\u00A0posts',
      },
      second: reason == null ? title ?? goneWords : reasonWords(title, reason),
    );

/// "LCM staff removed your listing": it cannot come back. The server keeps the title of a post it deleted. With the
/// [reason] staff typed: "Oak desk · it is gone for good. The photos are not yours."
({String first, String second}) staffDeletedWords(NoticePost? post, String? title, {String? reason}) => (
      first: switch (post) {
        NoticePost.listing => 'LCM staff removed your\u00A0listing',
        NoticePost.service => 'LCM staff removed your\u00A0service',
        NoticePost.lookingFor => 'LCM staff removed your Looking For\u00A0post',
        null => 'LCM staff removed one of your\u00A0posts',
      },
      second: switch ((title, reason)) {
        (null, null) => goneWords,
        (null, final String why) => reasonWords(null, why),
        (final String named, null) => '$named · $goneForGoodNoticeWords',
        (final String named, final String why) => '$named · $goneForGoodNoticeWords. ${asSentence(why)}',
      },
    );

/// "Your Looking For post ends in 3 days": counted in calendar days from [now] to [endsAt], both on this device's
/// clock, so "tomorrow" is the student's own tomorrow.
({String first, String second}) requestExpiringWords(
  String? title, {
  required DateTime? endsAt,
  required DateTime now,
}) =>
    (
      first: _requestEndsTitle(endsAt, now),
      second: title == null ? goneWords : '$title · $renewNoticeWords',
    );

/// The practice copy's own: raised when its dashboard acts on a student's post, and when a Looking For post of theirs
/// is about to end (features/bounties/data/practice_expiry.dart). The server saves its rows itself.
extension PostNotifications on NotificationsStore {
  /// Tells [ownerId] LCM staff took their post down, and the [reason] they typed. [route] is the post's page, which
  /// still opens for them.
  void staffTookDown({
    required String ownerId,
    required NoticePost post,
    required String title,
    required String route,
    required String reason,
  }) {
    final ({String first, String second}) words = staffTookDownWords(post, title, reason: reason);
    raise(
      recipientId: ownerId,
      kind: NotificationKind.approvals,
      title: words.first,
      body: words.second,
      route: route,
      hasReason: true,
    );
  }

  /// Takes back what [staffTookDown] said about the post at [route]: it is up again.
  void dropStaffTookDown(String route) => drop((AppNotification n) => isStaffTookDown(n, route));

  /// Tells [ownerId] LCM staff removed their post for good, and the [reason] they typed. There is no page left to open.
  void staffDeleted({
    required String ownerId,
    required NoticePost post,
    required String title,
    required String? reason,
  }) {
    final ({String first, String second}) words = staffDeletedWords(post, title, reason: reason);
    raise(
      recipientId: ownerId,
      kind: NotificationKind.approvals,
      title: words.first,
      body: words.second,
      route: '',
      hasReason: reason != null,
    );
  }

  /// Tells [ownerId] their Looking For post [postId] ends at [endsAt], seen from [now].
  void requestExpiring({
    required String ownerId,
    required String postId,
    required String title,
    required DateTime endsAt,
    required DateTime now,
  }) {
    final ({String first, String second}) words = requestExpiringWords(title, endsAt: endsAt, now: now);
    raise(
      recipientId: ownerId,
      kind: NotificationKind.lookingFor,
      title: words.first,
      body: words.second,
      route: RoutePaths.bounty(postId),
    );
  }

  /// Words what [requestExpiring] said about the post [postId] again, as it stands at [now]. The server build words
  /// the row each time the bell is read; the practice copy stored its words when it raised the notice.
  void rewordRequestExpiring({
    required String postId,
    required String title,
    required DateTime endsAt,
    required DateTime now,
  }) {
    final ({String first, String second}) words = requestExpiringWords(title, endsAt: endsAt, now: now);
    rewrite(
      (AppNotification n) => isRequestExpiring(n, postId) && (n.title != words.first || n.body != words.second),
      body: words.second,
      route: RoutePaths.bounty(postId),
      retitle: (_) => words.first,
    );
  }

  /// Takes back what [requestExpiring] said about the post [postId]: it was renewed, or it is closed.
  void dropRequestExpiring(String postId) => drop((AppNotification n) => isRequestExpiring(n, postId));
}

/// True for the notice that LCM staff took down the post whose page is [route].
bool isStaffTookDown(AppNotification n, String route) =>
    n.kind == NotificationKind.approvals &&
    n.route == route &&
    NoticePost.values.any((NoticePost post) => staffTookDownWords(post, null).first == n.title);

/// True for a notice that LCM staff took down, closed or removed a post of the reader's.
bool isStaffAgainstPost(AppNotification n) =>
    n.kind == NotificationKind.approvals &&
    <NoticePost?>[...NoticePost.values, null].any(
      (NoticePost? post) =>
          staffTookDownWords(post, null).first == n.title || staffDeletedWords(post, null).first == n.title,
    );

/// The icon the bell and the banner draw [n] with: its Settings switch's, but not the tick of "Staff decisions" when
/// staff took something of the reader's down (a tick beside "removed your listing" reads as good news).
IconData noticeIcon(AppNotification n) => isStaffAgainstPost(n) ? AppIcons.takeDown : n.kind.icon;

/// True for the notice that the Looking For post [postId] is about to end.
bool isRequestExpiring(AppNotification n, String postId) =>
    n.kind == NotificationKind.lookingFor &&
    n.route == RoutePaths.bounty(postId) &&
    n.body.endsWith(' · $renewNoticeWords');

String _requestEndsTitle(DateTime? endsAt, DateTime now) {
  if (endsAt == null) return requestEndingSoonTitle;
  if (!endsAt.isAfter(now)) return requestEndedTitle;
  // Rounded, so a day that is 23 or 25 hours long (the clocks changing) still counts as one day.
  final int days = (DateTime(endsAt.year, endsAt.month, endsAt.day)
              .difference(DateTime(now.year, now.month, now.day))
              .inHours /
          24)
      .round();
  return switch (days) {
    0 => 'Your Looking For post ends today',
    1 => 'Your Looking For post ends tomorrow',
    _ => 'Your Looking For post ends in $days days',
  };
}
