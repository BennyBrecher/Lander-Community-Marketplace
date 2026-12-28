// What a chat needs to know about a student business or a Looking For post. Besides this, the Student businesses
// and Looking For module has its tables, the business endpoints (business_endpoint.dart) and the Looking For
// endpoints (looking_for_endpoint.dart).
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import '../messaging/conversation_context.dart';

/// A chat about a student business: the other side is its owner, and it must be approved and listed.
class ServiceContexts implements ConversationContextSource {
  const ServiceContexts();

  @override
  Future<ConversationContext?> lock(
    Session session,
    Transaction tx,
    int id,
  ) async {
    final service = await Service.db.findById(
      session,
      id,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    return service == null ? null : _contextOf(service);
  }

  @override
  Future<Map<int, ConversationContext>> describe(
    Session session,
    Set<int> ids,
  ) async {
    if (ids.isEmpty) return const {};
    final rows = await Service.db.find(session, where: (t) => t.id.inSet(ids));
    return {for (final row in rows) row.id!: _contextOf(row)};
  }

  ConversationContext _contextOf(Service service) => ConversationContext(
    ownerId: service.ownerId,
    collegeId: service.collegeId,
    available: service.status == ServiceStatus.available,
    title: service.name,
    interestCategoryId: service.categoryId,
  );
}

/// A chat about a Looking For post: the other side is the requester, and the post must still be open and not past
/// its expiry (an open post past expires_at counts as expired even before the sweep marks it).
class LookingForContexts implements ConversationContextSource {
  const LookingForContexts();

  @override
  Future<ConversationContext?> lock(
    Session session,
    Transaction tx,
    int id,
  ) async {
    final post = await LookingForPost.db.findById(
      session,
      id,
      transaction: tx,
      lockMode: LockMode.forUpdate,
    );
    return post == null ? null : contextOf(post);
  }

  @override
  Future<Map<int, ConversationContext>> describe(
    Session session,
    Set<int> ids,
  ) async {
    if (ids.isEmpty) return const {};
    final rows = await LookingForPost.db.find(
      session,
      where: (t) => t.id.inSet(ids),
    );
    return {for (final row in rows) row.id!: contextOf(row)};
  }

  /// What the chat rules need to know about [post]; claimRequest reads it too, under its own lock.
  static ConversationContext contextOf(LookingForPost post) =>
      ConversationContext(
        ownerId: post.requesterId,
        collegeId: post.collegeId,
        available:
            post.status == LookingForStatus.open &&
            post.expiresAt.isAfter(DateTime.now().toUtc()),
        title: post.title,
        interestCategoryId: post.categoryId,
        endsAt: post.expiresAt,
      );
}
