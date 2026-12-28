// The real [ChatApi]: the Chat calls of server_chat.dart, through the generated Serverpod client, and the
// translation between Serverpod's chat shapes and the app's own (server build only).
//
// Serverpod's ids are numbers and the app's are text, so "42" stands for 42. What a conversation is about arrives
// as a kind and an id; the app turns that into its ChatSubject, with the address of the page that opens it.
//
// A message the server marks as a STATUS line (one LCM wrote itself, chat_message.dart) becomes the app's status
// line: its sender is the student whose doing it reports, not an author, and the conversation shows it without a
// bubble. A chat that began with one (a hefker meal one student gave the other) is filed under "something else",
// with the word and the address this file gives it; nobody starts such a chat by writing.
//
// A chat outlives what it began from: when the server sends no title, the listing, service, post or meal is gone
// for good (LCM deletes a taken-down listing or service after its days, and an old meal after 30). The subject is
// then marked gone, and the chat's title says what is gone ("Item no longer available").
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import 'chat_message.dart';
import 'conversation.dart';
import 'server_chat.dart';

/// Rows per request (conversations: the contract's 30; messages: 50, the most a page holds), and the most pages one
/// fetch follows, so a fault on the server can never make the app loop for ever.
const int _conversationsPage = 30;
const int _messagesPage = 50;
const int _mostPages = 20;

class ServerpodChatApi implements ChatApi {
  const ServerpodChatApi(this._client);

  final api.Client _client;

  /// The word in front of a meal chat's title ("Meal · Lunch, Tue 15 Dec"), as the practice copy's is.
  static const String mealLabel = 'Meal';

  static ChatMessage _message(api.MessageView m) => ChatMessage(
        id: '${m.id}',
        senderId: '${m.senderId}',
        text: m.body,
        at: m.createdAt.toLocal(),
        statusLine: m.kind == api.MessageKind.status,
      );

  /// What the conversation [c] is about. (Not private only so that a test can read the translation.)
  static ChatSubject subjectOf(api.ConversationView c) {
    final String id = '${c.contextId}';
    // The thing the chat began from may have been deleted since (the server then sends no title); the chat itself
    // stays, and its title says what is gone.
    final bool gone = c.contextTitle == null;
    String title(ChatSubjectKind kind, {String? label}) => c.contextTitle ?? goneSubjectWords(kind, label: label);
    return switch (c.contextKind) {
      api.ConversationContextKind.listing => ChatSubject(
          kind: ChatSubjectKind.item,
          id: id,
          title: title(ChatSubjectKind.item),
          route: RoutePaths.listing(id),
          gone: gone,
        ),
      api.ConversationContextKind.service => ChatSubject(
          kind: ChatSubjectKind.service,
          id: id,
          title: title(ChatSubjectKind.service),
          route: RoutePaths.service(id),
          gone: gone,
        ),
      // A request chat in which the other student sold the reader a listing through the request names it, so the
      // chat offers "rate the seller".
      api.ConversationContextKind.looking_for => ChatSubject(
          kind: ChatSubjectKind.lookingFor,
          id: id,
          title: title(ChatSubjectKind.lookingFor),
          route: RoutePaths.bounty(id),
          saleListingId: c.saleListingId == null ? null : '${c.saleListingId}',
          gone: gone,
        ),
      // A hefker meal: its id is the meal's, its title the server's ("Lunch, Tue 15 Dec"), and it opens the pass.
      api.ConversationContextKind.meal => ChatSubject(
          kind: ChatSubjectKind.other,
          id: id,
          title: title(ChatSubjectKind.other, label: mealLabel),
          route: RoutePaths.mealPass(id),
          label: mealLabel,
          icon: AppIcons.mealPass,
          gone: gone,
        ),
    };
  }

  /// The server's name for what a NEW conversation is about, or null for a kind nobody starts by writing (the
  /// server opens such a conversation itself, with a status line).
  static api.ConversationContextKind? _kind(ChatSubjectKind kind) => switch (kind) {
        ChatSubjectKind.item => api.ConversationContextKind.listing,
        ChatSubjectKind.service => api.ConversationContextKind.service,
        ChatSubjectKind.lookingFor => api.ConversationContextKind.looking_for,
        ChatSubjectKind.other => null,
      };

  static const NotAllowed _gone = NotAllowed('This conversation is no longer in your Chat Archives.');

  @override
  Future<List<ChatSummary>?> conversations() async {
    final List<ChatSummary> found = <ChatSummary>[];
    String? cursor;
    try {
      for (int page = 0; page < _mostPages; page += 1) {
        final api.ConversationListResult result =
            await _client.chat.listMyConversations(cursor: cursor, pageSize: _conversationsPage);
        if (result.outcome.code != api.OutcomeCode.success) return null;
        for (final api.ConversationView c in result.items) {
          final int? lastSender = c.lastMessageSenderId;
          found.add(
            ChatSummary(
              id: '${c.id}',
              peerId: '${c.otherStudentId}',
              peerName: c.otherUsername,
              subject: subjectOf(c),
              lastAt: c.lastMessageAt.toLocal(),
              lastText: c.lastMessagePreview,
              lastSenderId: lastSender == null ? null : '$lastSender',
              lastIsStatusLine: c.lastMessageKind == api.MessageKind.status,
              unread: c.unreadCount,
              pinned: c.pinnedAt != null,
            ),
          );
        }
        cursor = result.nextCursor;
        if (cursor == null) break;
      }
    } on Object {
      return null;
    }
    return found;
  }

  @override
  Future<SentAnswer> start({required ChatSubject subject, required String text, required String requestId}) async {
    final int? contextId = int.tryParse(subject.id);
    final api.ConversationContextKind? kind = _kind(subject.kind);
    if (contextId == null || kind == null) {
      return const SentAnswer(NotAllowed('This is no longer available to message about.'));
    }
    try {
      final api.StartConversationResult result =
          await _client.chat.startConversation(kind, contextId, text, requestId);
      final int? conversationId = result.conversationId;
      final api.MessageView? message = result.message;
      return SentAnswer(
        outcomeFrom(result.outcome, id: conversationId == null ? null : '$conversationId'),
        conversationId: conversationId == null ? null : '$conversationId',
        message: message == null ? null : _message(message),
      );
    } on Object catch (error) {
      return SentAnswer(failureFromError(error));
    }
  }

  @override
  Future<SentAnswer> send({required String conversationId, required String text, required String requestId}) async {
    final int? id = int.tryParse(conversationId);
    if (id == null) return const SentAnswer(_gone);
    try {
      final api.SendMessageResult result = await _client.chat.sendMessage(id, text, requestId);
      final api.MessageView? message = result.message;
      return SentAnswer(
        outcomeFrom(result.outcome, id: conversationId),
        conversationId: conversationId,
        message: message == null ? null : _message(message),
      );
    } on Object catch (error) {
      return SentAnswer(failureFromError(error));
    }
  }

  @override
  Future<List<ChatMessage>?> messages(String conversationId, {String? afterId}) async {
    final int? id = int.tryParse(conversationId);
    if (id == null) return const <ChatMessage>[];
    final int? after = afterId == null ? null : int.tryParse(afterId);
    final List<ChatMessage> found = <ChatMessage>[];
    String? cursor;
    try {
      for (int page = 0; page < _mostPages; page += 1) {
        final api.MessagesResult result =
            await _client.chat.getMessages(id, cursor: cursor, afterMessageId: after, pageSize: _messagesPage);
        if (result.outcome.code != api.OutcomeCode.success) return null;
        found.addAll(result.messages.map(_message));
        cursor = result.nextCursor;
        // With no "after", the first page is the newest messages and further pages run back into older history,
        // which this build does not load. With "after", further pages are the rest of what was missed.
        if (cursor == null || after == null) break;
      }
    } on Object {
      return null;
    }
    return found;
  }

  @override
  Stream<ChatMessage> watch(String conversationId) {
    final int? id = int.tryParse(conversationId);
    if (id == null) return const Stream<ChatMessage>.empty();
    return _client.chat.watchConversation(id).map(_message);
  }

  @override
  Stream<({String conversationId, ChatMessage message})> watchAll() => _client.chat
      .watchMyConversations()
      .map((api.ConversationEvent e) => (conversationId: '${e.conversationId}', message: _message(e.message)));

  @override
  Future<Outcome> setPinned(String conversationId, {required bool pinned}) async {
    final int? id = int.tryParse(conversationId);
    if (id == null) return _gone;
    try {
      return outcomeFrom((await _client.chat.pinConversation(id, pinned)).outcome);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<Outcome> delete(String conversationId) async {
    final int? id = int.tryParse(conversationId);
    if (id == null) return _gone;
    try {
      return outcomeFrom((await _client.chat.deleteMyConversation(id)).outcome);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<void> markRead(String conversationId, String upToMessageId) async {
    final int? id = int.tryParse(conversationId);
    final int? upTo = int.tryParse(upToMessageId);
    if (id == null || upTo == null) return;
    try {
      await _client.chat.markConversationRead(id, upTo);
    } on Object {
      // Not worth a message to the student: the next time the conversation is on screen it is sent again.
    }
  }
}
