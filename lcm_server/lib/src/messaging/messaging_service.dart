// The Messaging module's rules: starting or reusing a conversation, saving and publishing messages, and each
// participant's pin, read position and delete-for-me (SDD table T-server, Messaging; UC-1; 5.4).
// It owns conversation, conversation_participant and message.
// Serverpod's web layer also has a class called Message; LCM's is the chat message row.
//
// A message has a KIND (message_kind.spy.yaml): text, which a student typed, or status, a line LCM itself wrote
// to say that something happened between the two. Every write a student can reach (start, send) saves a text
// message and has no way to say otherwise; the only writer of a status line is [MessagingService.statusLineLocked],
// which other server code calls from inside its own transaction. A status line notifies nobody as a "message" and
// never counts as someone having written: every rule that asks whether a student wrote in a chat (the ratings'
// "both wrote", a business's "who wrote last", the dashboard's message counts) reads kind = 'text' only.
import 'package:serverpod/serverpod.dart' hide Message;

import '../accounts/accounts_service.dart';
import '../businesses/businesses_contexts.dart';
import '../generated/protocol.dart';
import '../listings/listings_service.dart';
import '../meals/meal_contexts.dart';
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
  static const _listings = ListingsService();
  static const _startOperation = 'startConversation';
  static const _sendOperation = 'sendMessage';

  /// Who answers for each kind of thing a chat can be about.
  static const Map<ConversationContextKind, ConversationContextSource>
  contextSources = {
    ConversationContextKind.listing: ListingsService(),
    ConversationContextKind.service: ServiceContexts(),
    ConversationContextKind.looking_for: LookingForContexts(),
    ConversationContextKind.meal: MealContexts(),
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

        final started = await startLocked(
          session,
          tx,
          sender,
          contextKind: contextKind,
          contextId: contextId,
          context: context,
          body: body,
        );
        final result = StartConversationResult(
          outcome: successOutcome(),
          conversationId: started.conversationId,
          message: started.message,
        );
        await _requests.store(
          session,
          tx,
          studentId: sender.id!,
          operation: _startOperation,
          requestId: requestId,
          result: result.toJson(),
        );
        return _Saved(result, started.message, started.notification, [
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

  /// The heart of [start], for a caller that already holds the lock on the context's row in [tx] and has
  /// checked who may write (claimRequest is the other caller). Reuses the sender's conversation about this
  /// listing, service or post, or creates it with both participant rows and the sender's interest points;
  /// then saves [body] as a message. Interest points come only with a new conversation, so a later message
  /// about the same thing never scores twice. Call [publishStarted] after the commit.
  Future<StartedConversation> startLocked(
    Session session,
    Transaction tx,
    Student sender, {
    required ConversationContextKind contextKind,
    required int contextId,
    required ConversationContext context,
    required String body,
  }) async {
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
    return StartedConversation(
      conversationId: conversation.id!,
      message: message,
      notification: notification,
      participantIds: [sender.id!, context.ownerId],
    );
  }

  /// What [startLocked] publishes once its transaction committed: the stream events and the message's push.
  Future<void> publishStarted(Session session, StartedConversation started) =>
      _afterCommit(
        session,
        _Saved(
          started,
          started.message,
          started.notification,
          started.participantIds,
        ),
      );

  /// LCM itself writes [body] as a STATUS LINE in the chat between [ownerId] (the owner of the thing the chat is
  /// about) and [otherId] about [contextKind] [contextId], inside the caller's transaction [tx]. The caller holds
  /// the lock on that thing's row, which is what keeps two of these from making two chats. The chat is the one
  /// [otherId] already has about the thing, or a new one with both students in it.
  ///
  /// This is the only code that saves a message of kind status, and no endpoint leads here with words of a
  /// student's: the callers are server rules (a claimed meal), and [body] is a sentence the server put together.
  /// [causedById], one of the two, is the student whose action the line reports: the row keeps them as its
  /// sender so the line counts as unread for the other student only. Nobody typed it, so it earns no interest
  /// points and raises no "message" notification; the caller tells whoever should hear of it. [at] is the
  /// caller's clock. Call [publishStatusLine] after the commit.
  Future<StatusLine> statusLineLocked(
    Session session,
    Transaction tx, {
    required ConversationContextKind contextKind,
    required int contextId,
    required int collegeId,
    required int ownerId,
    required int otherId,
    required int causedById,
    required String body,
    required DateTime at,
  }) async {
    assert(causedById == ownerId || causedById == otherId);
    var conversation = await _between(
      session,
      tx,
      contextKind,
      contextId,
      otherId,
    );
    if (conversation == null) {
      conversation = await Conversation.db.insertRow(
        session,
        Conversation(
          collegeId: collegeId,
          contextKind: contextKind,
          contextId: contextId,
          lastMessageAt: at,
          createdAt: at,
        ),
        transaction: tx,
      );
      await ConversationParticipant.db.insert(
        session,
        [
          ConversationParticipant(
            conversationId: conversation.id!,
            studentId: otherId,
          ),
          ConversationParticipant(
            conversationId: conversation.id!,
            studentId: ownerId,
          ),
        ],
        transaction: tx,
      );
    }
    final message = await Message.db.insertRow(
      session,
      Message(
        conversationId: conversation.id!,
        senderId: causedById,
        body: body,
        kind: MessageKind.status,
        createdAt: at,
      ),
      transaction: tx,
    );
    await Conversation.db.updateRow(
      session,
      conversation.copyWith(lastMessageAt: message.createdAt),
      columns: (t) => [t.lastMessageAt],
      transaction: tx,
    );
    return StatusLine(
      conversationId: conversation.id!,
      message: _view(message),
      participantIds: [otherId, ownerId],
    );
  }

  /// What [statusLineLocked] publishes once its transaction committed: the stream events, so an open chat and
  /// both Chats lists show the line at once. There is no push: a status line is not a message from anyone.
  Future<void> publishStatusLine(Session session, StatusLine line) =>
      _afterCommit(
        session,
        _Saved(line, line.message, null, line.participantIds),
      );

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

  /// The rows every message a student typed writes: the message (kind text, the column's default: this is the
  /// path of every call a student can make), the conversation's last-message time, and the recipient's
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

  /// A message is 1 to 2,000 characters, not counting spaces around it. Returns the text as saved.
  String validText(String text) => _validText(text);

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
    final id = await chatAbout(
      session,
      kind: kind,
      contextId: contextId,
      studentId: studentId,
      tx: tx,
    );
    if (id == null) return null;
    return Conversation.db.findById(session, id, transaction: tx);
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
    // message. unread counts the other person's messages past the caller's read position; a status line counts
    // for the student whose action it does not report (its sender_id is the one who acted).
    final rows = await session.db.unsafeQuery('''
SELECT v.id, v.context_kind, v.context_id, v.last_message_at, v.pinned_at, v.other_id,
       v.last_sender_id, v.last_body, v.unread, v.rank,
       to_char(v.sort_time, 'YYYY-MM-DD HH24:MI:SS.US') AS sort_key, v.last_kind
FROM (
  SELECT c.id, c.context_kind, c.context_id, c.last_message_at, p.pinned_at,
         o.student_id AS other_id, lm.sender_id AS last_sender_id, lm.body AS last_body,
         lm.kind AS last_kind,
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
    SELECT m.id, m.sender_id, m.body, m.kind FROM message m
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
    // A request chat in which the other student sold the caller a listing through the caller's request: the
    // chat where the caller rates that seller (Listings answers; Messaging reads no listing table).
    final requestSales = await _listings.salesThroughRequests(
      session,
      buyerId: owner.id!,
      chats: {
        for (final row in shown)
          if (row[1] == ConversationContextKind.looking_for.name &&
              contexts[ConversationContextKind.looking_for]![row[2] as int]
                      ?.ownerId ==
                  owner.id)
            (postId: row[2] as int, sellerId: row[5] as int),
      },
    );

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
          lastMessageKind: MessageKind.fromJson(row[11] as String),
          unreadCount: row[8] as int,
          pinnedAt: (row[4] as DateTime?)?.toUtc(),
          saleListingId: kind == ConversationContextKind.looking_for
              ? requestSales[(postId: contextId, sellerId: row[5] as int)]
              : null,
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

  /// The title each conversation shows in the Chats list, for the notification list: the title of the listing,
  /// service or post it began from. Conversations missing, or whose context is gone, are left out.
  Future<Map<int, String>> conversationTitles(
    Session session,
    Set<int> conversationIds,
  ) async {
    if (conversationIds.isEmpty) return const {};
    final conversations = await Conversation.db.find(
      session,
      where: (t) => t.id.inSet(conversationIds),
    );
    final titles = <int, String>{};
    for (final kind in ConversationContextKind.values) {
      final ofKind = [
        for (final c in conversations)
          if (c.contextKind == kind) c,
      ];
      if (ofKind.isEmpty) continue;
      final contexts = await contextSources[kind]!.describe(session, {
        for (final c in ofKind) c.contextId,
      });
      for (final c in ofKind) {
        final title = contexts[c.contextId]?.title;
        if (title != null) titles[c.id!] = title;
      }
    }
    return titles;
  }

  /// For each of [conversationIds] that is about a thing of [kind]: that thing's id, by conversation id. The
  /// bell's list reads it to find the meal a meal notice's chat is about.
  Future<Map<int, int>> contextIdsOf(
    Session session,
    Set<int> conversationIds,
    ConversationContextKind kind,
  ) async {
    if (conversationIds.isEmpty) return const {};
    final rows = await Conversation.db.find(
      session,
      where: (t) => t.id.inSet(conversationIds) & t.contextKind.equals(kind),
    );
    return {for (final row in rows) row.id!: row.contextId};
  }

  /// The id of the chat [studentId] takes part in about this listing, service or post, or null.
  Future<int?> chatAbout(
    Session session, {
    required ConversationContextKind kind,
    required int contextId,
    required int studentId,
    Transaction? tx,
  }) async {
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
    return rows.isEmpty ? null : rows.first[0] as int;
  }

  MessageView _view(Message message) => MessageView(
    id: message.id!,
    conversationId: message.conversationId,
    senderId: message.senderId,
    body: message.body,
    createdAt: message.createdAt,
    kind: message.kind,
  );
}

/// What a write hands from inside its transaction to the code that runs after the commit.
/// What [MessagingService.startLocked] saved: the conversation, the message and its notification, and the two
/// students whose Chats lists hear about it.
class StartedConversation {
  const StartedConversation({
    required this.conversationId,
    required this.message,
    required this.notification,
    required this.participantIds,
  });

  final int conversationId;
  final MessageView message;
  final Notification notification;
  final List<int> participantIds;
}

/// What [MessagingService.statusLineLocked] saved: the chat, the line, and the two students whose Chats lists
/// hear about it.
class StatusLine {
  const StatusLine({
    required this.conversationId,
    required this.message,
    required this.participantIds,
  });

  final int conversationId;
  final MessageView message;
  final List<int> participantIds;
}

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
