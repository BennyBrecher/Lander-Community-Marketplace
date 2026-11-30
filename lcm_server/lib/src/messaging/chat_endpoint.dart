// The Chat endpoints of SDD table T-api: listMyConversations, startConversation, getMessages, sendMessage,
// watchConversation, pinConversation, deleteMyConversation, plus markConversationRead and watchMyConversations.
// Authority: participants only.
import 'package:serverpod/serverpod.dart';

import '../accounts/accounts_service.dart';
import '../generated/protocol.dart';
import '../shared/guard.dart';
import '../shared/rate_limiter.dart';
import '../shared/rule_failure.dart';
import 'messaging_service.dart';

class ChatEndpoint extends Endpoint {
  static const _accounts = AccountsService();
  static const _messaging = MessagingService();

  @override
  bool get requireLogin => true;

  /// A page of the caller's Chats list, pinned first, with unread counts.
  Future<ConversationListResult> listMyConversations(
    Session session, {
    String? cursor,
    int pageSize = 30,
  }) => guard(
    session,
    'listMyConversations',
    onFailure: (outcome) => ConversationListResult(outcome: outcome, items: []),
    body: () async {
      final student = await _accounts.currentStudent(session);
      return _messaging.conversations(
        session,
        student,
        cursor: cursor,
        pageSize: pageSize,
      );
    },
  );

  /// Message Seller: starts, or reuses, the caller's conversation about a listing, service or post and saves
  /// the first message. Needs onboarding. At most 30 messages a minute. A retry with the same request ID
  /// returns the first answer.
  Future<StartConversationResult> startConversation(
    Session session,
    ConversationContextKind contextKind,
    int contextId,
    String text,
    String requestId,
  ) => guard(
    session,
    'startConversation',
    requestId: requestId,
    onFailure: (outcome) => StartConversationResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.message);
      return _messaging.start(
        session,
        student,
        contextKind: contextKind,
        contextId: contextId,
        text: text,
        requestId: requestId,
      );
    },
  );

  /// A page of one conversation's messages, oldest first. No cursor: the newest page. afterMessageId: the
  /// messages newer than that one, for catching up after a dropped connection.
  Future<MessagesResult> getMessages(
    Session session,
    int conversationId, {
    String? cursor,
    int? afterMessageId,
    int pageSize = 50,
  }) => guard(
    session,
    'getMessages',
    onFailure: (outcome) => MessagesResult(outcome: outcome, messages: []),
    body: () async {
      final student = await _accounts.currentStudent(session);
      return _messaging.messages(
        session,
        student,
        conversationId: conversationId,
        cursor: cursor,
        afterMessageId: afterMessageId,
        pageSize: pageSize,
      );
    },
  );

  /// Sends a message in a conversation the caller takes part in. Needs onboarding. At most 30 messages a
  /// minute. A retry with the same request ID returns the first answer.
  Future<SendMessageResult> sendMessage(
    Session session,
    int conversationId,
    String text,
    String requestId,
  ) => guard(
    session,
    'sendMessage',
    requestId: requestId,
    onFailure: (outcome) => SendMessageResult(outcome: outcome),
    body: () async {
      final student = await _accounts.onboardedStudent(session);
      RateLimiter.instance.check(student.id!, RateLimitKind.message);
      return _messaging.send(
        session,
        student,
        conversationId: conversationId,
        text: text,
        requestId: requestId,
      );
    },
  );

  /// Tells LCM how far the caller has read, which lowers the unread count and clears the matching alerts.
  Future<ActionResult> markConversationRead(
    Session session,
    int conversationId,
    int lastReadMessageId,
  ) => guard(
    session,
    'markConversationRead',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final student = await _accounts.currentStudent(session);
      await _messaging.markRead(
        session,
        student,
        conversationId: conversationId,
        lastReadMessageId: lastReadMessageId,
      );
      return ActionResult(outcome: successOutcome());
    },
  );

  /// The live stream of one conversation: an event for each message once it is saved, for both participants.
  /// A stream is for speed, not storage: after a dropped connection the app calls getMessages with the last
  /// message ID it holds, and ignores a message ID it already shows.
  Stream<MessageView> watchConversation(
    Session session,
    int conversationId,
  ) async* {
    await _orFail(session, 'watchConversation', () async {
      final student = await _accounts.currentStudent(session);
      await _messaging.participant(session, student.id!, conversationId);
    });
    yield* session.messages.createStream<MessageView>(
      MessagingService.conversationChannel(conversationId),
    );
  }

  /// The live stream behind the Chats list: an event for each saved message in any of the caller's
  /// conversations, including a brand-new conversation someone else just started with them.
  Stream<ConversationEvent> watchMyConversations(Session session) async* {
    final studentId = await _orFail(session, 'watchMyConversations', () async {
      final student = await _accounts.currentStudent(session);
      return student.id!;
    });
    yield* session.messages.createStream<ConversationEvent>(
      MessagingService.studentChannel(studentId),
    );
  }

  /// Pins a conversation to the top of the caller's Chats list, or unpins it.
  Future<ActionResult> pinConversation(
    Session session,
    int conversationId,
    bool pinned,
  ) => guard(
    session,
    'pinConversation',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final student = await _accounts.currentStudent(session);
      await _messaging.pin(
        session,
        student,
        conversationId: conversationId,
        pinned: pinned,
      );
      return ActionResult(outcome: successOutcome());
    },
  );

  /// Delete-for-me: hides the conversation's messages so far from the caller only.
  Future<ActionResult> deleteMyConversation(
    Session session,
    int conversationId,
  ) => guard(
    session,
    'deleteMyConversation',
    onFailure: (outcome) => ActionResult(outcome: outcome),
    body: () async {
      final student = await _accounts.currentStudent(session);
      await _messaging.deleteForMe(
        session,
        student,
        conversationId: conversationId,
      );
      return ActionResult(outcome: successOutcome());
    },
  );

  /// The checks a stream runs before it starts. A stream cannot return an outcome, so a refusal ends it with
  /// an LcmFailure the app can read; anything unexpected becomes temporary_failure, as everywhere else.
  Future<T> _orFail<T>(
    Session session,
    String operation,
    Future<T> Function() checks,
  ) async {
    try {
      return await checks();
    } on RuleFailure catch (failure) {
      throw LcmFailure(
        code: failure.outcome.code,
        reason: failure.outcome.reason ?? Reasons.notAllowedHere,
      );
    } catch (error, stackTrace) {
      session.log(
        '$operation failed: ${error.runtimeType}',
        level: LogLevel.error,
        stackTrace: stackTrace,
      );
      throw LcmFailure(
        code: OutcomeCode.temporary_failure,
        reason: Reasons.didNotGoThrough,
      );
    }
  }
}
