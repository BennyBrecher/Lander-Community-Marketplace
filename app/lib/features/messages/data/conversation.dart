// A conversation between two students, as ONE of them keeps it. Each student has their own copy (SRS 3.5, Deleting A
// conversation: the one who deletes loses theirs, "but the other Recipient User will still have his version"), so
// this class is one copy: whose it is, who the other student is, what it is about, its messages, and whether it is
// pinned or has unread messages.
//
// What a conversation is ABOUT (an item, a service, or in slice 5 a Looking For post) is kept as plain values: a
// kind, an id, a title and the page address that opens it. So the messages feature never imports listings or
// businesses (AGENTS.md rule 7; data_boundary_test.dart checks), the same way the message sheet takes plain strings.
//
// A conversation can also be about something this feature has no name for ([ChatSubjectKind.other]): the feature
// that began it then hands in the word and the icon to show with its title, as two more plain values.
//
// A conversation outlives what it is about: the listing, service, post or meal may be deleted for good while the
// messages stay. Its subject is then marked [ChatSubject.gone], and the title says what is gone ("Item no longer
// available") in place of "Item · " and a name (export F, 2026-12-27; until then every kind read "No longer
// available").
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show IconData;

import 'chat_message.dart';

/// What a conversation can be about.
enum ChatSubjectKind {
  item('Item'),
  service('Service'),
  lookingFor('Looking For'),

  /// Something else, named by the feature the conversation began from ([ChatSubject.label], [ChatSubject.icon]).
  /// Nobody starts such a conversation by writing: LCM opens it with a status line (chat_message.dart).
  other('');

  const ChatSubjectKind(this.label);

  /// The word in front of the title on the conversation's chip: "Item · Desk lamp". Empty for [other], whose word
  /// is the subject's own.
  final String label;
}

/// The whole title of a conversation about a [kind] of thing that is gone for good: it says what is gone. A Looking
/// For post is called a post, as everywhere a student reads about their own; [label] is the word of a subject this
/// feature has no name for ("Meal").
String goneSubjectWords(ChatSubjectKind kind, {String? label}) => switch (kind) {
      ChatSubjectKind.item => 'Item no longer available',
      ChatSubjectKind.service => 'Service no longer available',
      ChatSubjectKind.lookingFor => 'Post no longer available',
      ChatSubjectKind.other => label == null || label.isEmpty ? 'No longer available' : '$label no longer available',
    };

/// The item, service or Looking For post a conversation began from (SRS 4.1.3, Conversations: "when a conversation
/// began from an item, service, or Looking For entry, show that context").
@immutable
class ChatSubject {
  const ChatSubject({
    required this.kind,
    required this.id,
    required this.title,
    required this.route,
    this.ownerId,
    this.label,
    this.icon,
    this.saleListingId,
    this.gone = false,
  });

  final ChatSubjectKind kind;

  /// The listing's, service's or Looking For post's id.
  final String id;

  /// Its title when the conversation began ("24-inch Dell monitor").
  final String title;

  /// The page address that opens it ("/listing/e1", "/service/b01", "/bounty/lf-1"), built by the feature it
  /// belongs to.
  final String route;

  /// Who posted it, when that matters: for a Looking For post, the student asking (slice 5). A simulated student
  /// answers differently as the one asking than as the one who claimed it (demo_peers.dart).
  final String? ownerId;

  /// For [ChatSubjectKind.other]: the word in front of the title, and the icon beside it, both chosen by the feature
  /// the conversation began from. Unused for the three kinds this feature names itself.
  final String? label;
  final IconData? icon;

  /// For a Looking For chat, seen by the student who asked: the listing the other student sold them through the
  /// request (the seller named them in "Did it sell?"). The chat then offers "rate the seller" for that listing, as
  /// a chat about the listing itself does. Null for every other chat.
  final String? saleListingId;

  /// The listing whose seller this chat lets its reader rate: the item a chat is about, or the listing sold through
  /// a Looking For request ([saleListingId]). Null when the chat is about anything else.
  String? get ratesSellerOf => kind == ChatSubjectKind.item ? id : saleListingId;

  /// True once the thing itself is gone for good (deleted, or past its days after it was taken down). The
  /// conversation stays, and its title reads [goneWords].
  final bool gone;

  /// The word in front of the title: the kind's own, or for [ChatSubjectKind.other] the subject's [label] (empty
  /// when it has none).
  String get kindLabel => kind == ChatSubjectKind.other ? (label ?? '') : kind.label;

  /// The whole title of a conversation whose subject is [gone]: what kind of thing is gone.
  String get goneWords => goneSubjectWords(kind, label: label);

  /// The same subject, once it is gone for good.
  ChatSubject asGone() => ChatSubject(
        kind: kind,
        id: id,
        title: title,
        route: route,
        ownerId: ownerId,
        label: label,
        icon: icon,
        saleListingId: saleListingId,
        gone: true,
      );

  /// True when [other] is about the same thing (the title may have been edited since; the id decides).
  bool sameAs(ChatSubject other) => other.kind == kind && other.id == id;

  @override
  bool operator ==(Object other) =>
      other is ChatSubject &&
      other.kind == kind &&
      other.id == id &&
      other.title == title &&
      other.route == route &&
      other.ownerId == ownerId &&
      other.label == label &&
      other.icon == icon &&
      other.saleListingId == saleListingId &&
      other.gone == gone;

  @override
  int get hashCode => Object.hash(kind, id, title, route, ownerId, label, icon, saleListingId, gone);
}

/// One student's copy of a conversation.
@immutable
class Conversation {
  const Conversation({
    required this.id,
    required this.ownerId,
    required this.peerId,
    required this.peerName,
    required this.subject,
    required this.startedAt,
    this.messages = const <ChatMessage>[],
    this.pinned = false,
    this.unread = 0,
  });

  /// The conversation's id, the same on both students' copies ("chat-3"). Its page is `/chats/chat-3`.
  final String id;

  /// Whose copy this is: the account id of the student who sees it in their Chat Archives.
  final String ownerId;

  /// The other student's account id, and their name as the owner sees it.
  final String peerId;
  final String peerName;

  final ChatSubject subject;

  /// When this copy began (its first message, or the moment it was opened).
  final DateTime startedAt;

  /// Oldest first; the conversation page shows the newest at the bottom (SRS 4.1.3).
  final List<ChatMessage> messages;

  /// True while it sits in the pinned group above the rest (SRS 3.5, Pinning A conversation).
  final bool pinned;

  /// How many of the other student's messages the owner has not read yet.
  final int unread;

  /// The newest message, or null for a copy with none yet.
  ChatMessage? get latest => messages.isEmpty ? null : messages.last;

  /// When something last happened in it: what orders Chat Archives ("ordered by recent messages", SRS 3.5).
  DateTime get lastActivity => latest?.at ?? startedAt;

  Conversation copyWith({List<ChatMessage>? messages, bool? pinned, int? unread, ChatSubject? subject}) =>
      Conversation(
        id: id,
        ownerId: ownerId,
        peerId: peerId,
        peerName: peerName,
        subject: subject ?? this.subject,
        startedAt: startedAt,
        messages: messages ?? this.messages,
        pinned: pinned ?? this.pinned,
        unread: unread ?? this.unread,
      );

  @override
  bool operator ==(Object other) =>
      other is Conversation &&
      other.id == id &&
      other.ownerId == ownerId &&
      other.peerId == peerId &&
      other.peerName == peerName &&
      other.subject == subject &&
      other.startedAt == startedAt &&
      listEquals(other.messages, messages) &&
      other.pinned == pinned &&
      other.unread == unread;

  @override
  int get hashCode =>
      Object.hash(id, ownerId, peerId, peerName, subject, startedAt, Object.hashAll(messages), pinned, unread);

  @override
  String toString() => 'Conversation($id of $ownerId with $peerId, ${messages.length} messages)';
}

/// What Chat Archives shows, already in order (SRS 3.5, Accessing Previous Messages): the pinned group, then the
/// rest, each newest first. Value-equal, so the tab redraws only when the list really changed.
@immutable
class ChatArchive {
  const ChatArchive({required this.pinned, required this.others});

  static const ChatArchive empty = ChatArchive(pinned: <Conversation>[], others: <Conversation>[]);

  final List<Conversation> pinned;
  final List<Conversation> others;

  bool get isEmpty => pinned.isEmpty && others.isEmpty;

  /// Every conversation, in the order the page shows them.
  List<Conversation> get all => <Conversation>[...pinned, ...others];

  @override
  bool operator ==(Object other) =>
      other is ChatArchive && listEquals(other.pinned, pinned) && listEquals(other.others, others);

  @override
  int get hashCode => Object.hash(Object.hashAll(pinned), Object.hashAll(others));
}

/// Puts [copies] in Chat Archives' order: pinned ones in their own group on top, then the rest; each group newest
/// activity first. Unpinning puts a conversation back in its date slot, because the order is worked out from the
/// dates every time (SRS 3.5, Unpinning). A conversation with no messages is not shown. A plain function, so a test
/// needs no screen.
ChatArchive archiveOrder(Iterable<Conversation> copies) {
  final List<Conversation> shown = <Conversation>[for (final Conversation c in copies) if (c.messages.isNotEmpty) c];
  int newestFirst(Conversation a, Conversation b) {
    final int byTime = b.lastActivity.compareTo(a.lastActivity);
    // The same moment (two made in one test tick): the newer conversation id first, so the order never wobbles.
    return byTime != 0 ? byTime : b.id.compareTo(a.id);
  }

  final List<Conversation> pinned = <Conversation>[for (final Conversation c in shown) if (c.pinned) c]
    ..sort(newestFirst);
  final List<Conversation> others = <Conversation>[for (final Conversation c in shown) if (!c.pinned) c]
    ..sort(newestFirst);
  return ChatArchive(pinned: List<Conversation>.unmodifiable(pinned), others: List<Conversation>.unmodifiable(others));
}
