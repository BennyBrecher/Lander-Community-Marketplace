// What Messaging needs to know about the thing a chat is about, and the door each owning module provides for
// it. A conversation always begins from a listing, a service or a Looking For post (SDD 6.2, startConversation).
import 'package:serverpod/serverpod.dart';

/// The facts about one listing, service or post that the chat rules use.
class ConversationContext {
  const ConversationContext({
    required this.ownerId,
    required this.collegeId,
    required this.available,
    required this.title,
    this.interestCategoryId,
    this.endsAt,
  });

  /// The seller, business owner or requester: the other side of any chat about it.
  final int ownerId;
  final int collegeId;

  /// False once it was unlisted, rejected, settled or expired; a new chat about it is then refused.
  final bool available;
  final String title;

  /// The category of the listing, service or post: starting a chat about it adds interest points there
  /// (SDD 4.7; recommendations_service.dart lists every action that scores).
  final int? interestCategoryId;

  /// When it runs out by itself: a Looking For post's expiry. Null for a thing that has no such end.
  final DateTime? endsAt;
}

/// Implemented by the module that owns a kind of context. Messaging never reads those tables itself.
abstract interface class ConversationContextSource {
  /// Locks the row (SELECT ... FOR UPDATE) for the rest of [tx] and describes it, or returns null when there
  /// is no such row. The lock is what stops two taps on Message Seller from creating two conversations: the
  /// second transaction waits here until the first commits, then finds the conversation the first one made.
  Future<ConversationContext?> lock(Session session, Transaction tx, int id);

  /// Describes several rows without locking, for the Chats list.
  Future<Map<int, ConversationContext>> describe(Session session, Set<int> ids);
}
