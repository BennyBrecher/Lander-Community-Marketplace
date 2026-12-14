// The Messaging module's rules: starting or reusing a conversation, saving and publishing messages, and each
// participant's pin, read position and delete-for-me (SDD table T-server, Messaging; UC-1; 5.4).
// It owns conversation, conversation_participant and message.
// Serverpod's web layer also has a class called Message; LCM's is the chat message row.
import 'package:serverpod/serverpod.dart' hide Message;

import '../accounts/accounts_service.dart';
import '../businesses/businesses_contexts.dart';
import '../generated/protocol.dart';
import '../listings/listings_service.dart';
import '../notifications/notifications_service.dart';
import '../recommendations/recommendations_service.dart';
import '../requests/requests_service.dart';
import '../shared/cursor.dart';
import '../shared/rule_failure.dart';
import 'conversation_context.dart';

const maxMessageLength = 2000;

/// How much of the newest message the Chats list shows under a name.
const previewLength = 120;

class MessagingService {
  const MessagingService();

  static const _accounts = AccountsService();
  static const _requests = RequestsService();
  static const _notifications = NotificationsService();
  static const _recommendations = RecommendationsService();
  static const _startOperation = 'startConversation';
  static const _sendOperation = 'sendMessage';

  /// Who answers for each kind of thing a chat can be about.
  static const Map<ConversationContextKind, ConversationContextSource>
  contextSources = {
    ConversationContextKind.listing: ListingsService(),
    ConversationContextKind.service: ServiceContexts(),
    ConversationContextKind.looking_for: LookingForContexts(),
  };

  /// The channel an open conversation screen listens on.
  static String conversationChannel(int conversationId) =>
      'lcm-conversation-$conversationId';

  /// The channel a student's Chats list listens on: every message in any of their conversations.
  static String studentChannel(int studentId) => 'lcm-chats-of-$studentId';

  // ---------------------------------------------------------------------------------------------------------
  // Writing
  // ---------------------------------------------------------------------------------------------------------

  /// Message Seller: creates, or reuses, the one conversation this student has with the owner of a listing,
  /// service or post, and saves the first message.
  ///
  /// Everything happens in one transaction that first locks the context's own row. Two taps arrive as two
  /// transactions; the second waits at the lock, then finds the conversation the first one committed, so both
  /// messages land in one conversation (SDD 5.4, Start a conversation; decision D8).
  Future<StartConversationResult> start(
    Session session,
    Student sender, {
    required ConversationContextKind contextKind,
    required int contextId,
    required String text,
    required String requestId,
  }) async {
    _requests.checkRequestId(requestId);
    final body = _validText(text);
    final source = contextSources[contextKind]!;

    final _Saved<StartConversationResult> saved;
    try {
      saved = await session.db.transaction((tx) async {
        final context = await source.lock(session, tx, contextId);
        if (context == null || context.collegeId != sender.collegeId) {
          throw RuleFailure.forbidden();
        }
        final stored = await _requests.find(
          session,
          tx,
          studentId: sender.id!,
          operation: _startOperation,
          requestId: requestId,
        );
        if (stored != null) {
          return _Saved.replay(StartConversationResult.fromJson(stored));
        }
        if (context.ownerId == sender.id) {
          throw RuleFailure.forbidden("You can't message yourself.");
        }

        var conversation = await _between(
          session,
          tx,
          contextKind,
          contextId,
          sender.id!,
        );
        if (conversation == null) {
          if (!context.available) {
            throw RuleFailure.forbidden('This is no longer available.');
          }
          conversation = await Conversation.db.insertRow(
            session,
            Conversation(
              collegeId: sender.collegeId,
              contextKind: contextKind,
              contextId: contextId,
            ),
            transaction: tx,
          );
          await ConversationParticipant.db.insert(
            session,
            [
              ConversationParticipant(
                conversationId: conversation.id!,
                studentId: sender.id!,
              ),
              ConversationParticipant(
                conversationId: conversation.id!,
                studentId: context.ownerId,
              ),
            ],
            transaction: tx,
          );
          final categoryId = context.interestCategoryId;
          if (categoryId != null) {
            await _recommendations.addPoints(
              session,
              tx,
              studentId: sender.id!,
              categoryId: categoryId,
              points: await _recommendations.conversationPointsNow(session),
            );
          }
        }

        final (message, notification) = await _save(
          session,
          tx,
          conversation: conversation,
          senderId: sender.id!,
          recipientId: context.ownerId,
          body: body,
        );
        final result = StartConversationResult(
          outcome: successOutcome(),
          conversationId: conversation.id,
          message: message,
        );
        await _requests.store(
          session,
          tx,
          studentId: sender.id!,
          operation: _startOperation,
          requestId: requestId,
          result: result.toJson(),
        );
        return _Saved(result, message, notification, [
          sender.id!,
          context.ownerId,
        ]);
      });
    } on DatabaseException {
      // Two copies of the same request ran at once and the other one committed; answer with what it saved.
      final stored = await _requests.findCommitted(
        session,
        studentId: sender.id!,
        operation: _startOperation,
        requestId: requestId,
      );
      if (stored != null) return StartConversationResult.fromJson(stored);
      rethrow;
    }
    await _afterCommit(session, saved);
    return saved.result;
  }

  /// Saves one more message in a conversation the sender takes part in. The message, the conversation's
  /// last-message time, the recipient's notification and the request ID commit together (SDD 5.4).
  Future<SendMessageResult> send(
    Session session,
    Student sender, {
    required int conversationId,
    required String text,
    required String requestId,
  }) async {
    _requests.checkRequestId(requestId);
    final body = _validText(text);

    final _Saved<SendMessageResult> saved;
    try {
      saved = await session.db.transaction((tx) async {
        await participant(session, sender.id!, conversationId, tx: tx);
        final stored = await _requests.find(
          session,
          tx,
          studentId: sender.id!,
          operation: _sendOperation,
          requestId: requestId,
        );
        if (stored != null) {
          return _Saved.replay(SendMessageResult.fromJson(stored));
        }

        final conversation = await Conversation.db.findById(
          session,
          conversationId,
          transaction: tx,
        );
        final others = await ConversationParticipant.db.find(
          session,
          where: (t) =>
              t.conversationId.equals(conversationId) &
              t.studentId.notEquals(sender.id!),
          transaction: tx,
        );
        if (conversation == null || others.isEmpty) {
          throw RuleFailure.forbidden();
        }
        final recipientId = others.first.studentId;

        final (message, notification) = await _save(
          session,
          tx,
          conversation: conversation,
          senderId: sender.id!,
          recipientId: recipientId,
          body: body,
        );
        final result = SendMessageResult(
          outcome: successOutcome(),
          message: message,
        );
        await _requests.store(
          session,
          tx,
          studentId: sender.id!,
          operation: _sendOperation,
          requestId: requestId,
          result: result.toJson(),
        );
        return _Saved(result, message, notification, [
          sender.id!,
          recipientId,
        ]);
      });
    } on DatabaseException {
      final stored = await _requests.findCommitted(
        session,
        studentId: sender.id!,
        operation: _sendOperation,
        requestId: requestId,
      );
      if (stored != null) return SendMessageResult.fromJson(stored);
      rethrow;
    }
    await _afterCommit(session, saved);
    return saved.result;
  }

  /// The rows every message writes: the message, the conversation's last-message time, and the recipient's
  /// notification (through the Notifications service).
  Future<(MessageView, Notification)> _save(
    Session session,
    Transaction tx, {
    required Conversation conversation,
    required int senderId,
    required int recipientId,
    required String body,
  }) async {
    final message = await Message.db.insertRow(
      session,
      Message(
        conversationId: conversation.id!,
        senderId: senderId,
        body: body,
      ),
      transaction: tx,
    );
    await Conversation.db.updateRow(
      session,
      conversation.copyWith(lastMessageAt: message.createdAt),
      transaction: tx,
    );
    final notification = await _notifications.addInTransaction(
      session,
      tx,
      recipientId: recipientId,
      actorId: senderId,
      kind: NotificationKind.message,
      subjectKind: NotificationSubjectKind.conversation,
      subjectId: conversation.id!,
    );
    return (_view(message), notification);
  }

  /// What happens only after the commit: the stream event and, if the recipient turned message push on, the
  /// push job. An event therefore always announces a saved record (SDD 3.4, publish and subscribe). A replayed
  /// request publishes nothing, because its first run already did.
  Future<void> _afterCommit(Session session, _Saved<Object> saved) async {
    final message = saved.message;
    if (message == null) return;
    await session.messages.postMessage(
      conversationChannel(message.conversationId),
      message,
    );
    final event = ConversationEvent(
      conversationId: message.conversationId,
      message: message,
    );
    for (final studentId in saved.participantIds) {
      await session.messages.postMessage(studentChannel(studentId), event);
    }
    final notification = saved.notification;
    if (notification != null) {
      await _notifications.queuePushIfWanted(session, notification);
    }
  }

  /// A message is 1 to 2,000 characters, not counting spaces around it.
  String _validText(String text) {
    final body = text.trim();
    if (body.isEmpty) {
      throw RuleFailure.invalid('text', 'Write a message first.');
    }
    if (body.length > maxMessageLength) {
      throw RuleFailure.invalid(
        'text',
        'A message is at most $maxMessageLength characters.',
      );
    }
    return body;
  }

  /// The conversation this student already has about this listing, service or post, if any.
  Future<Conversation?> _between(
    Session session,
    Transaction tx,
    ConversationContextKind kind,
    int contextId,
    int studentId,
  ) async {
    final rows = await session.db.unsafeQuery(
      'SELECT c.id FROM conversation c '
      'JOIN conversation_participant p ON p.conversation_id = c.id '
      'WHERE c.context_kind = @kind AND c.context_id = @context '
      'AND p.student_id = @student ORDER BY c.id LIMIT 1',
      parameters: QueryParameters.named({
        'kind': kind.name,
        'context': contextId,
        'student': studentId,
      }),
      transaction: tx,
    );
    if (rows.isEmpty) return null;
    return Conversation.db.findById(
      session,
      rows.first[0] as int,
      transaction: tx,
    );
  }

  // ---------------------------------------------------------------------------------------------------------
  // Membership
  // ---------------------------------------------------------------------------------------------------------

  /// The caller's own row in a conversation. Anyone who is not one of its two participants is refused, and a
  /// conversation that does not exist looks the same as one that is someone else's.
  Future<ConversationParticipant> participant(
    Session session,
    int studentId,
    int conversationId, {
    Transaction? tx,
  }) async {
    final row = await ConversationParticipant.db.findFirstRow(
      session,
      where: (t) =>
          t.conversationId.equals(conversationId) &
          t.studentId.equals(studentId),
      transaction: tx,
    );
    if (row == null) throw RuleFailure.forbidden();
    return row;
  }

  // ---------------------------------------------------------------------------------------------------------
  // Reading
  // ---------------------------------------------------------------------------------------------------------

  /// One page of a conversation, oldest first.
  ///
  /// Three ways to ask. Nothing: the newest page, with a cursor for the page of older messages. A cursor: the
  /// page it points at. [afterMessageId]: the messages newer than that ID, which is how a reconnecting app
  /// catches up on what it missed (SDD 4.4, TB1); if more remain than fit, the cursor continues forward.
  Future<MessagesResult> messages(
    Session session,
    Student reader, {
    required int conversationId,
    String? cursor,
    int? afterMessageId,
    required int pageSize,
  }) async {
    final mine = await participant(session, reader.id!, conversationId);
    final size = clampPageSize(pageSize);
    // Delete-for-me hides every message below this ID from this participant only.
    final firstVisible = mine.hiddenBeforeMessageId ?? 0;

    var newer = afterMessageId != null;
    var edge = afterMessageId;
    if (cursor != null) {
      final parts = decodeCursor(cursor, parts: 2);
      if (parts[0] != 'newer' && parts[0] != 'older') {
        throw RuleFailure.invalid('cursor', 'That page marker is not valid.');
      }
      newer = parts[0] == 'newer';
      edge = cursorInt(parts[1]);
    }

    final List<Message> rows;
    if (newer) {
      rows = await Message.db.find(
        session,
        where: (t) =>
            t.conversationId.equals(conversationId) &
            (t.id > edge!) &
            (t.id >= firstVisible),
        orderBy: (t) => t.id,
        limit: size + 1,
      );
    } else {
      rows = await Message.db.find(
        session,
        where: (t) => edge == null
            ? t.conversationId.equals(conversationId) & (t.id >= firstVisible)
            : t.conversationId.equals(conversationId) &
                  (t.id < edge) &
                  (t.id >= firstVisible),
        orderBy: (t) => t.id.desc(),
        limit: size + 1,
      );
    }
    final hasMore = rows.length > size;
    final page = hasMore ? rows.sublist(0, size) : rows;
    final ordered = newer ? page : page.reversed.toList();
    return MessagesResult(
      outcome: successOutcome(),
      messages: ordered.map(_view).toList(),
      nextCursor: !hasMore
          ? null
          : encodeCursor(
              newer
                  ? ['newer', ordered.last.id!]
                  : ['older', ordered.first.id!],
            ),
    );
  }

  /// Moves the reader's read position forward (never back) and marks this conversation's message alerts read.
  Future<void> markRead(
    Session session,
    Student reader, {
    required int conversationId,
    required int lastReadMessageId,
  }) async {
    final mine = await participant(session, reader.id!, conversationId);
    final newest = await _newestMessageId(session, conversationId);
    final position = lastReadMessageId > newest ? newest : lastReadMessageId;
    if (position > (mine.lastReadMessageId ?? 0)) {
      await ConversationParticipant.db.updateRow(
        session,
        mine.copyWith(lastReadMessageId: position),
      );
    }
    await _notifications.markSubjectRead(
      session,
      recipientId: reader.id!,
      subjectKind: NotificationSubjectKind.conversation,
      subjectId: conversationId,
    );
  }

  /// Pins a conversation to the top of the caller's own Chats list, or unpins it.
  Future<void> pin(
    Session session,
    Student owner, {
    required int conversationId,
    required bool pinned,
  }) async {
    final mine = await participant(session, owner.id!, conversationId);
    if (pinned == (mine.pinnedAt != null)) return;
    await ConversationParticipant.db.updateRow(
      session,
      mine.copyWith(pinnedAt: pinned ? DateTime.now().toUtc() : null),
    );
  }

  /// Delete-for-me: hides every message so far from the caller only, and unpins. The other participant still
  /// sees everything. The conversation returns to the caller's list if a new message arrives.
  Future<void> deleteForMe(
    Session session,
    Student owner, {
    required int conversationId,
  }) async {
    final mine = await participant(session, owner.id!, conversationId);
    final newest = await _newestMessageId(session, conversationId);
    await ConversationParticipant.db.updateRow(
      session,
      mine.copyWith(
        hiddenBeforeMessageId: newest + 1,
        lastReadMessageId: newest,
        pinnedAt: null,
      ),
    );
    await _notifications.markSubjectRead(
      session,
      recipientId: owner.id!,
      subjectKind: NotificationSubjectKind.conversation,
      subjectId: conversationId,
    );
  }

  Future<int> _newestMessageId(Session session, int conversationId) async {
    final newest = await Message.db.findFirstRow(
      session,
      where: (t) => t.conversationId.equals(conversationId),
      orderBy: (t) => t.id.desc(),
    );
    return newest?.id ?? 0;
  }

  /// One page of the caller's Chats list: pinned conversations first (most recently pinned on top), then the
  /// rest by newest message. A conversation the caller deleted stays hidden until a new message arrives.
  ///
  /// The cursor holds the last row's place in that order, so the next page continues exactly after it.
  Future<ConversationListResult> conversations(
    Session session,
    Student owner, {
    String? cursor,
    required int pageSize,
  }) async {
    final size = clampPageSize(pageSize);
    final parameters = <String, Object?>{'me': owner.id};
    var after = '';
    if (cursor != null) {
      final parts = decodeCursor(cursor, parts: 3);
      parameters['rank'] = cursorInt(parts[0]);
      parameters['time'] = parts[1];
      parameters['id'] = cursorInt(parts[2]);
      after =
          'AND (v.rank > @rank OR (v.rank = @rank AND '
          '(v.sort_time < @time::timestamp OR '
          '(v.sort_time = @time::timestamp AND v.id < @id))))';
    }

    // rank is 0 for a pinned conversation and 1 otherwise; sort_time is when it was pinned, or its newest
    // message. unread counts the other person's messages past the caller's read position.
    final rows = await session.db.unsafeQuery('''
SELECT v.id, v.context_kind, v.context_id, v.last_message_at, v.pinned_at, v.other_id,
       v.last_sender_id, v.last_body, v.unread, v.rank,
       to_char(v.sort_time, 'YYYY-MM-DD HH24:MI:SS.US') AS sort_key
FROM (
  SELECT c.id, c.context_kind, c.context_id, c.last_message_at, p.pinned_at,
         o.student_id AS other_id, lm.sender_id AS last_sender_id, lm.body AS last_body,
         (SELECT count(*) FROM message m
           WHERE m.conversation_id = c.id AND m.sender_id <> @me
             AND m.id > COALESCE(p.last_read_message_id, 0)
             AND m.id >= COALESCE(p.hidden_before_message_id, 0)) AS unread,
         CASE WHEN p.pinned_at IS NULL THEN 1 ELSE 0 END AS rank,
         COALESCE(p.pinned_at, c.last_message_at) AS sort_time
  FROM conversation_participant p
  JOIN conversation c ON c.id = p.conversation_id
  JOIN conversation_participant o
    ON o.conversation_id = c.id AND o.student_id <> @me
  JOIN LATERAL (
    SELECT m.id, m.sender_id, m.body FROM message m
    WHERE m.conversation_id = c.id ORDER BY m.id DESC LIMIT 1
  ) lm ON TRUE
  WHERE p.student_id = @me
    AND lm.id >= COALESCE(p.hidden_before_message_id, 0)
) v
WHERE TRUE $after
ORDER BY v.rank ASC, v.sort_time DESC, v.id DESC
LIMIT ${size + 1}
''', parameters: QueryParameters.named(parameters));

    final hasMore = rows.length > size;
    final shown = hasMore ? rows.sublist(0, size) : rows.toList();

    // Names come from Accounts and titles from the module that owns each context; Messaging reads neither
    // table itself (SDD 4.2: a module touches only its own tables).
    final others = await _accounts.studentsById(session, {
      for (final row in shown) row[5] as int,
    });
    final contexts = <ConversationContextKind, Map<int, ConversationContext>>{};
    for (final kind in ConversationContextKind.values) {
      final ids = {
        for (final row in shown)
          if (row[1] == kind.name) row[2] as int,
      };
      contexts[kind] = await contextSources[kind]!.describe(session, ids);
    }

    final items = <ConversationView>[];
    for (final row in shown) {
      final kind = ConversationContextKind.fromJson(row[1] as String);
      final contextId = row[2] as int;
      final context = contexts[kind]![contextId];
      final body = row[7] as String;
      items.add(
        ConversationView(
          id: row[0] as int,
          contextKind: kind,
          contextId: contextId,
          contextTitle: context?.title,
          contextAvailable: context?.available ?? false,
          otherStudentId: row[5] as int,
          otherUsername: others[row[5] as int]?.username ?? '',
          lastMessageAt: (row[3] as DateTime).toUtc(),
          lastMessagePreview: body.length > previewLength
              ? '${body.substring(0, previewLength)}…'
              : body,
          lastMessageSenderId: row[6] as int,
          unreadCount: row[8] as int,
          pinnedAt: (row[4] as DateTime?)?.toUtc(),
        ),
      );
    }
    final last = shown.isEmpty ? null : shown.last;
    return ConversationListResult(
      outcome: successOutcome(),
      items: items,
      nextCursor: !hasMore || last == null
          ? null
          : encodeCursor([last[9] as int, last[10] as String, last[0] as int]),
    );
  }

  MessageView _view(Message message) => MessageView(
    id: message.id!,
    conversationId: message.conversationId,
    senderId: message.senderId,
    body: message.body,
    createdAt: message.createdAt,
  );
}

/// What a write hands from inside its transaction to the code that runs after the commit.
class _Saved<R extends Object> {
  const _Saved(
    this.result,
    this.message,
    this.notification,
    this.participantIds,
  );

  /// A retried request: answer with the first outcome and publish nothing.
  const _Saved.replay(this.result)
    : message = null,
      notification = null,
      participantIds = const [];

  final R result;
  final MessageView? message;
  final Notification? notification;
  final List<int> participantIds;
}
