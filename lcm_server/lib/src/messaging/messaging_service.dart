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
//
// LOCKS. A chat belongs to two students, so two writes can meet in it. Every transaction that locks more than one
// of these rows takes them in this order, and so do the deletes (admin/purge.dart, lockConversations):
//   1. the row of the thing the chat is about (listing, service, Looking For post, meal);
//   2. the chat's row (conversation): everyone who adds a message, through [MessagingService.lockConversation];
//   3. a participant row (conversation_participant): the read position, the pin and delete-for-me, each through
//      [MessagingService.participant] with lock: true. The chat's notices are written after it.
// A write may start further down (sending locks the chat only, a read mark the participant row only) but never
// goes back up.
//
// THE END OF A CHAT. Delete-for-me hides a chat from one student and deletes nothing. Once both students have
// deleted it nobody can see it, and the hourly clean-up deletes it for good ([MessagingService.sweepDeletedByBoth])
// unless something still rests on it: the five holds listed there.
import 'package:serverpod/serverpod.dart' hide Message;

import '../accounts/accounts_service.dart';
import '../admin/purge.dart';
import '../businesses/businesses_contexts.dart';
import '../generated/protocol.dart';
import '../listings/listings_service.dart';
import '../meals/meal_contexts.dart';
import '../notifications/notifications_service.dart';
import '../recommendations/recommendations_service.dart';
import '../requests/requests_service.dart';
import '../shared/cursor.dart';
import '../shared/guard.dart';
import '../shared/housekeeping.dart';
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
  static const _purge = Purge();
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
    // Read before the transaction: no setting is read while one is open.
    final newChatRules = await _recommendations.conversationRulesNow(session);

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
          newChatRules: newChatRules,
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
  /// about the same thing never scores twice. [newChatRules] is what they are worth
  /// (RecommendationsService.conversationRulesNow), which the caller read before it opened [tx].
  /// Call [publishStarted] after the commit.
  Future<StartedConversation> startLocked(
    Session session,
    Transaction tx,
    Student sender, {
    required ConversationContextKind contextKind,
    required int contextId,
    required ConversationContext context,
    required String body,
    required PointsRule newChatRules,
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
        await _recommendations.addPointsWith(
          session,
          tx,
          studentId: sender.id!,
          categoryId: categoryId,
          points: newChatRules.points,
          halfLifeSeconds: newChatRules.halfLifeSeconds,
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
  /// caller's clock. It was read before the wait for the chat's lock, so a message may have been saved since: the
  /// chat keeps the later of the two times (see [_moveLastMessageAt]). Call [publishStatusLine] after the commit.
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
    await _moveLastMessageAt(session, tx, conversation, message.createdAt);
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

        final conversation = await lockConversation(
          session,
          tx,
          conversationId,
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
  ///
  /// [conversation] is the chat's row as [lockConversation] read it, or one this transaction just made. The lock
  /// comes first because the message gets its time when it is built, below: two messages that land together then
  /// take turns, and the one saved later has the later time.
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
    await _moveLastMessageAt(session, tx, conversation, message.createdAt);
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

  /// Locks one chat's row for the rest of [tx] and returns it as it now is, or null when it is gone. Whoever adds
  /// a message holds this lock before they build it, and holds the row of the thing the chat is about first, if
  /// they lock that at all (see LOCKS at the top of this file). FOR NO KEY UPDATE, the lock an update of the row
  /// takes itself: it makes two writers take turns and does not block the foreign key check of a message.
  Future<Conversation?> lockConversation(
    Session session,
    Transaction tx,
    int conversationId,
  ) => Conversation.db.findById(
    session,
    conversationId,
    transaction: tx,
    lockMode: LockMode.forNoKeyUpdate,
  );

  /// Writes the time the Chats list sorts by, on a chat the caller has locked. Never an earlier time than the one
  /// stored: [at] can be a clock read before the wait for the lock.
  Future<void> _moveLastMessageAt(
    Session session,
    Transaction tx,
    Conversation conversation,
    DateTime at,
  ) => Conversation.db.updateRow(
    session,
    conversation.copyWith(
      lastMessageAt: at.isAfter(conversation.lastMessageAt)
          ? at
          : conversation.lastMessageAt,
    ),
    columns: (t) => [t.lastMessageAt],
    transaction: tx,
  );

  /// What happens only after the commit: the stream event and, unless the recipient switched messages off, the
  /// push job. An event therefore always announces a saved record (SDD 3.4, publish and subscribe). A replayed
  /// request publishes nothing, because its first run already did. A failure here is logged and never reaches the
  /// student: the message is saved.
  Future<void> _afterCommit(Session session, _Saved<Object> saved) async {
    final message = saved.message;
    if (message == null) return;
    await afterCommit(session, 'Publishing message ${message.id}', () async {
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
    });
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

  /// The conversation this student already has about this listing, service or post, if any, locked for a message
  /// ([lockConversation]). The caller holds the lock on the thing's row.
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
    return lockConversation(session, tx, id);
  }

  // ---------------------------------------------------------------------------------------------------------
  // Membership
  // ---------------------------------------------------------------------------------------------------------

  /// The caller's own row in a conversation. Anyone who is not one of its two participants is refused, and a
  /// conversation that does not exist looks the same as one that is someone else's.
  ///
  /// [lock] holds the row for the rest of [tx], for a caller about to change it: the read position, the pin and
  /// the hidden mark share one row, so a change made from an older copy could undo another one.
  Future<ConversationParticipant> participant(
    Session session,
    int studentId,
    int conversationId, {
    Transaction? tx,
    bool lock = false,
  }) async {
    assert(!lock || tx != null, 'A lock lasts as long as its transaction.');
    final row = await ConversationParticipant.db.findFirstRow(
      session,
      where: (t) =>
          t.conversationId.equals(conversationId) &
          t.studentId.equals(studentId),
      transaction: tx,
      lockMode: lock ? LockMode.forNoKeyUpdate : null,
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
  /// One transaction, so the chat can never be read with its alerts still unread.
  Future<void> markRead(
    Session session,
    Student reader, {
    required int conversationId,
    required int lastReadMessageId,
  }) => session.db.transaction((tx) async {
    final mine = await participant(
      session,
      reader.id!,
      conversationId,
      tx: tx,
      lock: true,
    );
    final newest = await _newestMessageId(session, tx, conversationId);
    final position = lastReadMessageId > newest ? newest : lastReadMessageId;
    if (position > (mine.lastReadMessageId ?? 0)) {
      await ConversationParticipant.db.updateRow(
        session,
        mine.copyWith(lastReadMessageId: position),
        columns: (t) => [t.lastReadMessageId],
        transaction: tx,
      );
    }
    await _notifications.markSubjectRead(
      session,
      recipientId: reader.id!,
      subjectKind: NotificationSubjectKind.conversation,
      subjectId: conversationId,
      tx: tx,
    );
  });

  /// Pins a conversation to the top of the caller's own Chats list, or unpins it.
  Future<void> pin(
    Session session,
    Student owner, {
    required int conversationId,
    required bool pinned,
  }) => session.db.transaction((tx) async {
    final mine = await participant(
      session,
      owner.id!,
      conversationId,
      tx: tx,
      lock: true,
    );
    if (pinned == (mine.pinnedAt != null)) return;
    await ConversationParticipant.db.updateRow(
      session,
      mine.copyWith(pinnedAt: pinned ? DateTime.now().toUtc() : null),
      columns: (t) => [t.pinnedAt],
      transaction: tx,
    );
  });

  /// Delete-for-me: hides every message so far from the caller only, and unpins. The other participant still
  /// sees everything. The conversation returns to the caller's list if a new message arrives. One transaction,
  /// so a deleted chat never leaves its alerts unread.
  Future<void> deleteForMe(
    Session session,
    Student owner, {
    required int conversationId,
  }) => session.db.transaction((tx) async {
    final mine = await participant(
      session,
      owner.id!,
      conversationId,
      tx: tx,
      lock: true,
    );
    final newest = await _newestMessageId(session, tx, conversationId);
    await ConversationParticipant.db.updateRow(
      session,
      mine.copyWith(
        hiddenBeforeMessageId: newest + 1,
        lastReadMessageId: newest,
        pinnedAt: null,
      ),
      columns: (t) => [
        t.hiddenBeforeMessageId,
        t.lastReadMessageId,
        t.pinnedAt,
      ],
      transaction: tx,
    );
    await _notifications.markSubjectRead(
      session,
      recipientId: owner.id!,
      subjectKind: NotificationSubjectKind.conversation,
      subjectId: conversationId,
      tx: tx,
    );
  });

  Future<int> _newestMessageId(
    Session session,
    Transaction tx,
    int conversationId,
  ) async {
    final newest = await Message.db.findFirstRow(
      session,
      where: (t) => t.conversationId.equals(conversationId),
      orderBy: (t) => t.id.desc(),
      transaction: tx,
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

  // ---------------------------------------------------------------------------------------------------------
  // The hourly clean-up (shared/housekeeper.dart)
  // ---------------------------------------------------------------------------------------------------------

  /// A chat both students deleted is left alone until its newest message is this old, for two reasons. A repeated
  /// startConversation, sendMessage or claimRequest is answered from its request ID for [requestMemory], and that
  /// answer names the chat. And the lifetime chart counts a day's messages from live rows until the day is
  /// written down, which the clean-up does before this step runs.
  static const deletedChatRests = requestMemory;

  /// The chats the clean-up may delete, as `c`: SELECT ... WHERE with nothing after it, so the search adds its
  /// order and limit and the check under lock adds "AND c.id = @chat". One piece of SQL for both, so the two can
  /// never disagree. It reads @before, the moment [deletedChatRests] ago.
  ///
  /// BOTH DELETED is worked out, not stored: the chat's newest message is below the hidden mark of both its
  /// participant rows ([deleteForMe] sets the mark to the newest message plus one). So a chat only one student
  /// deleted, a chat a new message brought back, and a chat with a participant row that has no mark are never
  /// here. Neither is a chat that does not have exactly two participant rows, or one about a kind of thing this
  /// list does not name.
  ///
  /// THE HOLDS. A chat both students deleted still carries rights, so it stays, seen by nobody, while any of
  /// these is true (SDD T-retention, the conversation row), in the order of the five NOT lines below:
  ///   1. It is about a listing that still exists. The seller names a buyer from it, the buyer rates the seller
  ///      and changes that rating with it, and an auction winner's answer in it stops "did not sell". It goes on
  ///      the first run after the listing itself is gone.
  ///   2. It is about a service that still exists. Rating the service and changing that rating ask for it, and
  ///      the owner's all-time chat count reads its row.
  ///   3. It is about a Looking For post that is not settled, and a claim on that post points at one of its
  ///      messages. A post that ran out or was closed can be renewed, and the requester then settles with that
  ///      student.
  ///   4. It is about a Looking For post, and a listing that still exists names that post as the way its buyer
  ///      was met (sale_via_post_id) and names one of the chat's two students as that buyer: the buyer rates the
  ///      seller through this chat.
  ///   5. It is about a meal whose row still exists.
  /// The holds are part of the search itself, so a held chat never takes one of a run's places.
  ///
  /// This is the one query in Messaging that reads other modules' tables, and it asks each only whether a row
  /// is still there. No comment is written inside the SQL: the statement's named parameters are found by reading
  /// its text, and a stray quote in a comment would mislead that.
  static const _deletedByBothSql = '''
SELECT c.id, c.context_kind, c.context_id
FROM conversation c
JOIN LATERAL (
  SELECT m.id, m.created_at FROM message m
  WHERE m.conversation_id = c.id ORDER BY m.id DESC LIMIT 1
) newest ON TRUE
WHERE newest.created_at < @before::timestamp
  AND c.context_kind IN ('listing', 'service', 'looking_for', 'meal')
  AND (SELECT count(*) FROM conversation_participant p
       WHERE p.conversation_id = c.id) = 2
  AND NOT EXISTS (
    SELECT 1 FROM conversation_participant p
    WHERE p.conversation_id = c.id
      AND COALESCE(p.hidden_before_message_id, 0) <= newest.id)
  AND NOT (c.context_kind = 'listing' AND EXISTS (
    SELECT 1 FROM listing l WHERE l.id = c.context_id))
  AND NOT (c.context_kind = 'service' AND EXISTS (
    SELECT 1 FROM service s WHERE s.id = c.context_id))
  AND NOT (c.context_kind = 'looking_for' AND EXISTS (
    SELECT 1 FROM looking_for_post lp
    JOIN bounty_claim bc ON bc.post_id = lp.id
    JOIN message cm ON cm.id = bc.message_id
    WHERE lp.id = c.context_id AND lp.status <> 'settled'
      AND cm.conversation_id = c.id))
  AND NOT (c.context_kind = 'looking_for' AND EXISTS (
    SELECT 1 FROM listing sold
    JOIN conversation_participant buyer
      ON buyer.conversation_id = c.id AND buyer.student_id = sold.sold_to_id
    WHERE sold.sale_via_post_id = c.context_id))
  AND NOT (c.context_kind = 'meal' AND EXISTS (
    SELECT 1 FROM meal_offer mo WHERE mo.id = c.context_id))
''';

  /// The table of the thing a chat of [kind] is about. A switch with no default on purpose: a new kind of chat
  /// does not compile here until someone has decided what holds such a chat and named it in [_deletedByBothSql].
  static String _thingTable(ConversationContextKind kind) => switch (kind) {
    ConversationContextKind.listing => 'listing',
    ConversationContextKind.service => 'service',
    ConversationContextKind.looking_for => 'looking_for_post',
    ConversationContextKind.meal => 'meal_offer',
  };

  /// Deletes for good the chats both students deleted, whose newest message is older than [deletedChatRests] and
  /// that no hold covers ([_deletedByBothSql]), the oldest chat first, [limit] a call at most, and returns how
  /// many went (SDD T-retention: "Conversation, deleted once both participants have deleted it"). A held chat is
  /// looked at again on a later run.
  ///
  /// Each chat goes in a transaction of its own, so one that fails never stops the next. The list is read without
  /// a lock, so each chat is asked about again under its locks before anything of it is deleted, and the locks
  /// are taken in the order every write to a chat uses (LOCKS, at the top of this file): the row of the thing the
  /// chat is about, the chat's row, then its two participant rows in id order. A message being sent at that
  /// moment holds the chat's row, so this waits for it, then finds the chat brought back and leaves it. With
  /// [countOnly] every lock, check and delete still happens and is then rolled back: nothing changes, and the
  /// answer is how many would go.
  Future<int> sweepDeletedByBoth(
    Session session, {
    bool countOnly = false,
    int limit = 100,
  }) async {
    final before = Housekeeping.sqlTime(
      DateTime.now().toUtc().subtract(deletedChatRests),
    );
    final found = await session.db.unsafeQuery(
      '$_deletedByBothSql ORDER BY c.id LIMIT @limit',
      parameters: QueryParameters.named({'before': before, 'limit': limit}),
    );
    var deleted = 0;
    for (final row in found) {
      final chatId = row[0] as int;
      final kind = ConversationContextKind.fromJson(row[1] as String);
      final contextId = row[2] as int;
      try {
        final went = await Housekeeping.inTransaction(
          session,
          countOnly: countOnly,
          work: (tx) async {
            // 1. The thing the chat is about, if it is still there. For a Looking For post this is the lock a
            //    claim, a settle and a renew take first, so none of them can change a hold while this looks.
            //    A meal also names the chat its status line went into (conversation_id), and the delete below
            //    empties that; those meals are things too, so they are locked here and not after the chat.
            await session.db.unsafeQuery(
              'SELECT id FROM "${_thingTable(kind)}" WHERE id = @context '
              '${kind == ConversationContextKind.meal ? 'OR conversation_id = @chat ' : ''}'
              'ORDER BY id FOR UPDATE',
              parameters: QueryParameters.named({
                'context': contextId,
                if (kind == ConversationContextKind.meal) 'chat': chatId,
              }),
              transaction: tx,
            );
            // 2 and 3. The chat's row, then its participant rows in id order.
            await _purge.lockConversations(session, tx, {chatId});
            // Asked again, in a statement of its own after the locks, so it sees what anyone did in between: a
            // new message, a hidden mark that moved, a hold that came to be.
            final still = await session.db.unsafeQuery(
              '$_deletedByBothSql AND c.id = @chat',
              parameters: QueryParameters.named({
                'before': before,
                'chat': chatId,
              }),
              transaction: tx,
            );
            if (still.isEmpty) return false;
            await _purge.conversations(session, tx, {chatId});
            return true;
          },
        );
        if (went) deleted++;
      } catch (error) {
        Housekeeping.rowFailed('chat', chatId, error);
      }
    }
    return deleted;
  }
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
