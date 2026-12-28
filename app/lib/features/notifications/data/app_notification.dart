// One in-app notification: something happened that a student should hear about (SRS 3.5: a new message; SRS 3.3:
// someone bookmarked your post; slice 3's review queue: your service was approved or turned down).
//
// Like a conversation, it names what it is about with plain values only (words and a page address), so this
// feature imports neither listings nor businesses (AGENTS.md rule 7; data_boundary_test.dart checks).
import 'package:flutter/foundation.dart';

import '../../settings/data/notification_settings.dart';

/// The first line of the notification a service's owner gets when college staff approve it, and when they turn it
/// down. Written once: the review writes them, and the owner's business dashboard tells the two apart by them.
const String serviceApprovedTitle = 'Your service was approved';
const String serviceNotApprovedTitle = 'Your service was not approved';

@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.recipientId,
    required this.kind,
    required this.title,
    required this.body,
    required this.route,
    required this.at,
    this.actorId,
    this.conversationId,
    this.hasReason = false,
    this.read = false,
  });

  final String id;

  /// The account id of the student it is for. Each student has their own list.
  final String recipientId;

  /// Messages, Bookmarks on my posts, Staff decisions, Looking For, Ratings or Auctions: its Settings switch.
  final NotificationKind kind;

  /// The first line, said plainly: "Dov Brenner", "yoni.adler bookmarked your listing".
  final String title;

  /// The second line: the message itself, or what was bookmarked or reviewed.
  final String body;

  /// The page it opens: the conversation, the listing, or the service's flyer.
  final String route;

  final DateTime at;

  /// Who caused it (the sender, the student who bookmarked), when someone did.
  final String? actorId;

  /// For a message: the conversation it belongs to, so opening that conversation marks it read.
  final String? conversationId;

  /// True when its second line holds the reason LCM staff typed for the student to read: the bell shows it whole,
  /// however many lines it takes (rating_notifications.dart, `showsWholeBody`).
  final bool hasReason;

  /// True once the student opened it (or its conversation).
  final bool read;

  AppNotification markedRead() => AppNotification(
        id: id,
        recipientId: recipientId,
        kind: kind,
        title: title,
        body: body,
        route: route,
        at: at,
        actorId: actorId,
        conversationId: conversationId,
        hasReason: hasReason,
        read: true,
      );

  @override
  bool operator ==(Object other) =>
      other is AppNotification &&
      other.id == id &&
      other.recipientId == recipientId &&
      other.kind == kind &&
      other.title == title &&
      other.body == body &&
      other.route == route &&
      other.at == at &&
      other.actorId == actorId &&
      other.conversationId == conversationId &&
      other.hasReason == hasReason &&
      other.read == read;

  @override
  int get hashCode =>
      Object.hash(id, recipientId, kind, title, body, route, at, actorId, conversationId, hasReason, read);

  @override
  String toString() => 'AppNotification($id to $recipientId, ${kind.name}, "$title")';
}
