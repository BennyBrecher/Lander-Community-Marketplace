// Chat in the SERVER build (SDD 4.4, "TB1: messaging"; use case UC-1). The demo build's pretend server lives in
// messages_repository.dart; this file is its real counterpart. Both write to the same store (MessagesStore), so the
// Chats tab and the conversation page are the same screens in both builds.
//
// What this file does, in the SDD's own order:
//   1. SENDING. A message goes into the chat at once as "Sending…". The request carries a REQUEST ID the app makes
//      up. When Serverpod accepts it, the message is marked sent and takes the id and time Serverpod gave it. When
//      the request does not get through, the message is marked "Not sent" with its words kept, and Try again sends
//      it with the SAME request id, so a message whose answer was lost on the way back is never saved twice.
//   2. LIVE UPDATES. While a conversation is open the app holds a stream from Serverpod (a WebSocket: a connection
//      that stays open so the server can push to it). Every message saved in that conversation arrives on it.
//   3. CATCH-UP. A stream gives speed, not storage. When it drops, the page says "Reconnecting…", the app connects
//      again, and then asks for every message newer than the last one it holds. Nothing sent in the gap is missed.
//      On a network that lets such calls through and blocks the stream for good, the page says that instead
//      (core/backend/live_link.dart).
//   4. NO DOUBLES. A message can reach the app twice: once as the answer to its own send, once on the stream, and
//      again in a catch-up. Every saved message has an id, and the app keeps one copy per id ([mergeMessages]).
//
// Chat Archives (the list) is fetched when a student signs in. A second stream then reports every message saved in
// ANY of the student's conversations; each one makes the app fetch the list again, so the list and the number on
// the Chats tab follow new messages within a moment. The list is also fetched every [listRefreshEvery] while LCM is
// open, which keeps it right on a network that blocks live streams (SDD table T-cc1).
//
// [ChatApi] is the short list of calls this file makes. server_chat_api.dart fills it in with the generated
// Serverpod client; a test fills it in with a fake, so every rule above is checked without a server.
import 'dart:async';
import 'dart:math' show min;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/live_link.dart';
import '../../../core/backend/request_id.dart';
import '../../../core/backend/server_outcome.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/outcome.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import 'chat_message.dart';
import 'conversation.dart';
import 'messages_repository.dart';

/// How often Chat Archives is fetched again while LCM is open.
const Duration listRefreshEvery = Duration(seconds: 15);

/// The waits between tries to reconnect a dropped stream: quick at first, then every ten seconds.
const List<Duration> reconnectWaits = <Duration>[
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 5),
  Duration(seconds: 10),
];

/// How long a chat's stream has to hold after a drop before it counts as back. The stream says nothing when it opens,
/// only when a message arrives, and on a network that swallows live links the try to open it can take about ten
/// seconds to fail. Until then the app cannot tell a quiet stream from a blocked one.
const Duration streamHolds = Duration(seconds: 15);

/// The longest message LCM takes (SDD table T-tbmethods: "text up to 2,000 characters").
const int messageMaxLength = 2000;

/// The id of the stand-in "latest message" a conversation carries before its history has been fetched. The list
/// call gives the latest message's words and time but not its id, so until the conversation is opened that one line
/// is all the app has. It is dropped as soon as real messages arrive.
const String previewMessageId = 'preview';

/// True for an id Serverpod gave (a whole number). The app's own ids for messages still on their way
/// ("pending-3") and for the stand-in above are not.
bool isServerMessageId(String id) => int.tryParse(id) != null;

/// True for a conversation that exists only in this app so far: its first message has not been accepted yet, so
/// Serverpod has given it no id.
bool isProvisionalConversation(String id) => id.startsWith('new-');

/// The newest message id Serverpod gave among [messages], or null. Catch-up asks for everything after it.
String? lastServerMessageId(List<ChatMessage> messages) {
  int? newest;
  for (final ChatMessage m in messages) {
    final int? id = int.tryParse(m.id);
    if (id != null && (newest == null || id > newest)) newest = id;
  }
  return newest?.toString();
}

/// [held] with [incoming] added: one copy of each saved message, in the order Serverpod saved them (its ids only
/// ever grow), followed by the app's own messages that are still on their way or failed, in the order they were
/// written. The stand-in preview line is dropped once any saved message is held. A plain function, so a test can
/// check every case (a repeat, a catch-up that overlaps, an out-of-order arrival) without a screen.
List<ChatMessage> mergeMessages(List<ChatMessage> held, Iterable<ChatMessage> incoming) {
  final Map<int, ChatMessage> saved = <int, ChatMessage>{};
  final List<ChatMessage> own = <ChatMessage>[];
  ChatMessage? preview;
  for (final ChatMessage m in <ChatMessage>[...held, ...incoming]) {
    final int? id = int.tryParse(m.id);
    if (id != null) {
      saved[id] = m;
    } else if (m.id == previewMessageId) {
      preview = m;
    } else if (!own.any((ChatMessage o) => o.id == m.id)) {
      own.add(m);
    }
  }
  final List<int> order = saved.keys.toList()..sort();
  return List<ChatMessage>.unmodifiable(<ChatMessage>[
    if (saved.isEmpty) ?preview,
    for (final int id in order) saved[id]!,
    ...own,
  ]);
}

/// One row of Chat Archives as Serverpod lists it.
@immutable
class ChatSummary {
  const ChatSummary({
    required this.id,
    required this.peerId,
    required this.peerName,
    required this.subject,
    required this.lastAt,
    required this.unread,
    required this.pinned,
    this.lastText,
    this.lastSenderId,
    this.lastIsStatusLine = false,
  });

  final String id;
  final String peerId;
  final String peerName;
  final ChatSubject subject;

  /// When the newest message was saved, its words and who wrote it.
  final DateTime lastAt;
  final String? lastText;
  final String? lastSenderId;

  /// True when the newest message is a status line (one LCM wrote itself, chat_message.dart): then nobody "said" its
  /// words, and the row in Chat Archives shows them as they are.
  final bool lastIsStatusLine;

  final int unread;
  final bool pinned;
}

/// The answer to "send this": the outcome, and when it succeeded the saved message and its conversation's id.
@immutable
class SentAnswer {
  const SentAnswer(this.outcome, {this.conversationId, this.message});

  final Outcome outcome;
  final String? conversationId;
  final ChatMessage? message;
}

/// The calls chat makes to Serverpod's Messaging module (SDD table T-api, "Chat").
abstract interface class ChatApi {
  /// The signed-in student's conversations. Null means the request did not get through.
  Future<List<ChatSummary>?> conversations();

  /// startConversation: creates, or finds, the one conversation about [subject] and saves the first message.
  Future<SentAnswer> start({required ChatSubject subject, required String text, required String requestId});

  /// sendMessage.
  Future<SentAnswer> send({required String conversationId, required String text, required String requestId});

  /// getMessages: the newest page when [afterId] is null, otherwise every message newer than [afterId], oldest
  /// first. Null means the request did not get through.
  Future<List<ChatMessage>?> messages(String conversationId, {String? afterId});

  /// watchConversation: every message saved in the conversation from now on. An error or the stream ending means
  /// the connection dropped.
  Stream<ChatMessage> watch(String conversationId);

  /// watchMyConversations: every message saved in any of the student's conversations, a brand-new one included.
  Stream<({String conversationId, ChatMessage message})> watchAll();

  /// pinConversation.
  Future<Outcome> setPinned(String conversationId, {required bool pinned});

  /// deleteMyConversation.
  Future<Outcome> delete(String conversationId);

  /// Tells Serverpod the student has read up to [upToMessageId], which is what its unread count is counted from.
  Future<void> markRead(String conversationId, String upToMessageId);
}

/// The app's one [ChatApi]. The server build's real one is handed in from main.dart; a test hands in a fake.
final Provider<ChatApi> chatApiProvider = Provider<ChatApi>(
  (Ref ref) => throw StateError(
    'chatApiProvider was not overridden. The server build passes the real one from main.dart; a test passes a fake.',
  ),
);

/// The conversations whose stream is down right now, and what the page of each says: "Reconnecting…" (SDD table
/// T-uirules, "Live updates"), or that this network blocks live updates (T-cc1).
final NotifierProvider<LiveTroubles, Map<String, LiveTrouble>> chatLinkTroublesProvider =
    NotifierProvider<LiveTroubles, Map<String, LiveTrouble>>(LiveTroubles.new);

/// What a conversation page watches while it is open. In the server build, watching it opens the conversation's
/// stream and fetches its history, and the stream closes when the page goes. The demo build has no stream, and
/// nothing is opened.
///
/// It deliberately watches nothing that changes while the page is open. A provider that is rebuilt runs its
/// clean-up first, so if this one also watched "is the stream down?", every drop would close the stream and open a
/// new one at once, with no wait between tries. That question is [conversationLinkTroubleProvider]'s.
final conversationLiveProvider = Provider.autoDispose.family<void, String>((Ref ref, String conversationId) {
  if (!usesServer) return;
  final ServerChat chat = ref.watch(serverChatProvider);
  chat.open(conversationId);
  ref.onDispose(() => chat.close(conversationId));
});

/// What the page says while the conversation's stream is down (server build); null while it is up, and always in the
/// demo build.
final conversationLinkTroubleProvider = Provider.family<LiveTrouble?, String>(
  (Ref ref, String conversationId) => usesServer
      ? ref.watch(chatLinkTroublesProvider.select((Map<String, LiveTrouble> down) => down[conversationId]))
      : null,
);

/// One open conversation's stream.
class _Link {
  StreamSubscription<ChatMessage>? stream;
  Timer? retry;

  /// The failures in a row: picks the wait from [reconnectWaits], and what the page says.
  final LiveLinkCount count = LiveLinkCount();

  /// Runs while the stream holds after a drop; when it ends ([streamHolds]) the stream counts as back.
  Timer? holding;
}

/// The server build's chat: fetching, the streams, catch-up and sending. One per signed-in student.
class ServerChat {
  ServerChat(this._ref);

  final Ref _ref;
  final Map<String, _Link> _links = <String, _Link>{};

  /// The request id each of the app's own unsent messages was (or will be) sent with, by that message's id.
  final Map<String, String> _requestIds = <String, String>{};

  /// How many sends are on their way, per conversation, and the student's own messages that arrived on the stream
  /// meanwhile. They are held back until the sends have answered: the answer is what turns "Sending…" into the
  /// saved message, and adding the stream's copy first would show the message twice for a moment.
  final Map<String, int> _sending = <String, int>{};
  final Map<String, List<ChatMessage>> _heldOwn = <String, List<ChatMessage>>{};

  /// The conversations whose newest page of history has been fetched since the app started.
  final Set<String> _historyFetched = <String>{};

  Timer? _poll;
  bool _started = false;
  bool _disposed = false;
  int _made = 0;

  /// The stream of every conversation's new messages, and the timer that reconnects it after a drop.
  StreamSubscription<({String conversationId, ChatMessage message})>? _all;
  Timer? _allRetry;
  int _allFailures = 0;

  /// True while Chat Archives is being fetched, and whether something asked for another fetch meanwhile.
  bool _refreshing = false;
  bool _refreshAgain = false;

  ChatApi get _api => _ref.read(chatApiProvider);

  MessagesStore get _store => _ref.read(messagesStoreProvider.notifier);

  String? get _me => _ref.read(signedInStudentIdProvider);

  DateTime get _now => _ref.read(demoClockProvider)();

  /// Fetches Chat Archives and keeps it fresh. Called once a student is signed in.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    unawaited(refreshList());
    _poll = Timer.periodic(listRefreshEvery, (_) => unawaited(refreshList()));
    _watchAll();
  }

  /// Listens for new messages in any conversation. One for the conversation on screen is added at once (its own
  /// stream brings it too; one copy is kept). Any other means Chat Archives changed: it is fetched again, which
  /// brings the new line and the unread count as Serverpod counts them.
  void _watchAll() {
    if (_disposed) return;
    _all = _api.watchAll().listen(
      (({String conversationId, ChatMessage message}) event) {
        _allFailures = 0;
        if (_links.containsKey(event.conversationId)) {
          _arrived(event.conversationId, event.message);
        } else {
          unawaited(refreshList());
        }
      },
      onError: (Object _) => _allDropped(),
      onDone: _allDropped,
      cancelOnError: true,
    );
  }

  void _allDropped() {
    if (_disposed || (_allRetry?.isActive ?? false)) return;
    unawaited(_all?.cancel());
    _all = null;
    final Duration wait = reconnectWaits[min(_allFailures, reconnectWaits.length - 1)];
    _allFailures += 1;
    _allRetry = Timer(wait, () {
      _watchAll();
      // Whatever was saved while the stream was down is in the list.
      unawaited(refreshList());
    });
  }

  void dispose() {
    _disposed = true;
    _poll?.cancel();
    _allRetry?.cancel();
    unawaited(_all?.cancel());
    for (final _Link link in _links.values) {
      unawaited(link.stream?.cancel());
      link.retry?.cancel();
      link.holding?.cancel();
    }
    _links.clear();
  }

  // ─── Chat Archives ──────────────────────────────────────────────────────────

  /// Fetches the student's conversations and brings the store in line with them. A conversation's fetched
  /// messages are kept; one that is not open gets its newest line from the list. Returns false when the request did
  /// not get through (the store is left as it was).
  Future<bool> refreshList() async {
    // Checked first: once this chat is thrown away (the student signed out) it may not read anything any more.
    if (_disposed) return false;
    final String? me = _me;
    if (me == null) return false;
    if (_refreshing) {
      // One fetch at a time: this one is remembered, and runs when the fetch on its way has answered.
      _refreshAgain = true;
      return false;
    }
    _refreshing = true;
    final List<ChatSummary>? chats;
    try {
      chats = await _api.conversations();
    } finally {
      _refreshing = false;
      if (_refreshAgain) {
        _refreshAgain = false;
        unawaited(Future<void>.microtask(refreshList));
      }
    }
    if (chats == null || _disposed || _me != me) return false;
    final MessagesStore store = _store;
    final Set<String> listed = <String>{};
    for (final ChatSummary chat in chats) {
      listed.add(chat.id);
      final Conversation? held = store.copyOf(me, chat.id);
      final List<ChatMessage> messages = _withNewestLine(held?.messages ?? const <ChatMessage>[], chat);
      store.put(
        Conversation(
          id: chat.id,
          ownerId: me,
          peerId: chat.peerId,
          peerName: chat.peerName,
          subject: chat.subject,
          startedAt: held?.startedAt ?? chat.lastAt,
          messages: messages,
          pinned: chat.pinned,
          // A conversation on screen is being read as it arrives.
          unread: store.viewing == chat.id ? 0 : chat.unread,
        ),
      );
    }
    // A conversation Serverpod no longer lists was deleted (from another device): it leaves this one too. One that
    // exists only here so far, because its first message is still on its way or failed, stays.
    for (final Conversation c in List<Conversation>.of(_ref.read(messagesStoreProvider))) {
      if (c.ownerId == me && !listed.contains(c.id) && !isProvisionalConversation(c.id)) store.remove(me, c.id);
    }
    return true;
  }

  /// [held] with the list's newest line standing in as the latest message, when the list knows of a message newer
  /// than any the app holds and the conversation is not open (an open one gets it from its stream).
  List<ChatMessage> _withNewestLine(List<ChatMessage> held, ChatSummary chat) {
    final String? text = chat.lastText;
    if (text == null || _links.containsKey(chat.id)) return held;
    DateTime? newestHeld;
    for (final ChatMessage m in held) {
      if (isServerMessageId(m.id) && (newestHeld == null || m.at.isAfter(newestHeld))) newestHeld = m.at;
    }
    if (newestHeld != null && !chat.lastAt.isAfter(newestHeld)) return held;
    final ChatMessage line = ChatMessage(
      id: previewMessageId,
      senderId: chat.lastSenderId ?? chat.peerId,
      text: text,
      at: chat.lastAt,
      statusLine: chat.lastIsStatusLine,
    );
    if (newestHeld == null) return mergeMessages(held.where((ChatMessage m) => m.id != previewMessageId).toList(), <ChatMessage>[line]);
    // Real messages are held, and a newer one exists that is not: show its line last until the history is fetched.
    return List<ChatMessage>.unmodifiable(<ChatMessage>[
      for (final ChatMessage m in held)
        if (m.id != previewMessageId) m,
      line,
    ]);
  }

  // ─── One open conversation ──────────────────────────────────────────────────

  /// The conversation page opened: connect its stream and fetch its history.
  void open(String conversationId) {
    if (_disposed || isProvisionalConversation(conversationId) || _links.containsKey(conversationId)) return;
    _links[conversationId] = _Link();
    // Connecting changes providers, which may not happen while the page is being built: so just after.
    unawaited(Future<void>.microtask(() => _connect(conversationId)));
  }

  /// The conversation page closed.
  void close(String conversationId) {
    final _Link? link = _links.remove(conversationId);
    if (link == null) return;
    unawaited(link.stream?.cancel());
    link.retry?.cancel();
    link.holding?.cancel();
    if (!_disposed) {
      // Clearing the "Reconnecting…" flag changes a provider, which may not happen while the page is being torn
      // down: so just after.
      unawaited(Future<void>.microtask(() {
        if (!_disposed) _say(conversationId, null);
      }));
    }
  }

  void _say(String conversationId, LiveTrouble? trouble) =>
      _ref.read(chatLinkTroublesProvider.notifier).set(conversationId, trouble);

  Future<void> _connect(String conversationId) async {
    final _Link? link = _links[conversationId];
    if (link == null || _disposed) return;
    final String? me = _me;
    if (me == null) return;
    // The stream first, the history second: a message saved between the two then arrives on the stream, and a
    // message that arrives both ways is kept once.
    await link.stream?.cancel();
    final StreamSubscription<ChatMessage> stream = _api.watch(conversationId).listen(
          (ChatMessage message) {
            _returned(conversationId);
            _arrived(conversationId, message);
          },
          onError: (Object error) => _dropped(
            conversationId,
            isSignInRefusal(error) ? link.count.refusedForSignIn : link.count.failed,
          ),
          onDone: () => _dropped(conversationId, link.count.failed),
          cancelOnError: true,
        );
    link.stream = stream;
    if (_store.copyOf(me, conversationId) == null) {
      // Opened by its address before Chat Archives was fetched: the conversation itself is not known yet.
      await refreshList();
      if (_links[conversationId] != link || _disposed) return;
    }
    final Conversation? copy = _store.copyOf(me, conversationId);
    // The FIRST fetch for a conversation asks for its newest page of history. Only a later fetch (after a dropped
    // stream) asks for "everything after the newest id held". The app can hold a saved message of a conversation
    // whose history it never fetched: one that just arrived on the Chats list's stream, or one the student just
    // sent from a listing. Catching up from that id would skip everything before it, which is how a follow-up
    // sent from a listing showed a chat with only that one message (browser run of 2026-11-30).
    final bool haveHistory = _historyFetched.contains(conversationId);
    final List<ChatMessage>? fetched = await _api.messages(
      conversationId,
      afterId: haveHistory && copy != null ? lastServerMessageId(copy.messages) : null,
    );
    if (_links[conversationId] != link || _disposed) return;
    if (fetched == null) {
      // Unless this try's stream has failed meanwhile: then the try was counted already, and another may be on its way.
      if (link.stream == stream) _dropped(conversationId, link.count.callFailed);
      return;
    }
    _historyFetched.add(conversationId);
    _add(conversationId, fetched);
    _callSucceeded(conversationId, link);
    _tellRead(conversationId);
  }

  /// The history arrived, by an ordinary call, which proves that the network works and not that the stream does.
  void _callSucceeded(String conversationId, _Link link) {
    final bool first = !link.count.callWorked;
    link.count.callSucceeded();
    if (link.count.failures == 0) return;
    if (link.stream == null) {
      _say(conversationId, link.count.trouble);
      return;
    }
    // The stream has not failed so far. The first time, the page takes it to be back. A stream that failed again after
    // such an answer has to hold first: on a network that blocks it, the line would only go away and come back.
    if (first) _say(conversationId, null);
    link.holding?.cancel();
    link.holding = Timer(streamHolds, () => _returned(conversationId));
  }

  /// The stream is back: a message arrived on it, or it has held for [streamHolds].
  void _returned(String conversationId) {
    final _Link? link = _links[conversationId];
    if (link == null || _disposed) return;
    link.holding?.cancel();
    link.count.returned();
    _say(conversationId, null);
  }

  /// The stream ended or failed: say so on the page, and connect again after a wait that grows. [note] tells the
  /// link's count what happened.
  void _dropped(String conversationId, void Function() note) {
    final _Link? link = _links[conversationId];
    if (link == null || _disposed) return;
    unawaited(link.stream?.cancel());
    link.stream = null;
    link.holding?.cancel();
    if (link.retry?.isActive ?? false) return;
    final Duration wait = reconnectWaits[min(link.count.failures, reconnectWaits.length - 1)];
    note();
    _say(conversationId, link.count.trouble);
    link.retry = Timer(wait, () => unawaited(_connect(conversationId)));
  }

  /// A message arrived on the stream.
  void _arrived(String conversationId, ChatMessage message) {
    // (A status line names the student whose doing it reports as its sender, but nobody typed it: it is never the
    // echo of a message being sent.)
    if (!message.statusLine && message.senderId == _me && (_sending[conversationId] ?? 0) > 0) {
      (_heldOwn[conversationId] ??= <ChatMessage>[]).add(message);
      return;
    }
    _add(conversationId, <ChatMessage>[message]);
    if (_store.viewing == conversationId) _tellRead(conversationId);
  }

  /// Adds saved messages to the student's copy of the conversation, each once. Messages from the other student
  /// that are new to the app count as unread unless the conversation is on screen.
  void _add(String conversationId, List<ChatMessage> saved) {
    final String? me = _me;
    if (me == null) return;
    final Conversation? copy = _store.copyOf(me, conversationId);
    if (copy == null) return;
    final Set<String> known = <String>{for (final ChatMessage m in copy.messages) m.id};
    final bool hadPreview = known.contains(previewMessageId);
    int fresh = 0;
    for (final ChatMessage m in saved) {
      if (m.senderId != me && !known.contains(m.id)) fresh += 1;
    }
    final bool onScreen = _store.viewing == conversationId;
    _store.put(
      copy.copyWith(
        messages: mergeMessages(copy.messages, saved),
        // While only the list's stand-in line was held, the list's own unread count already covers these.
        unread: onScreen ? 0 : (hadPreview ? copy.unread : copy.unread + fresh),
      ),
    );
  }

  /// Tells Serverpod how far the student has read, when the conversation is on screen.
  void _tellRead(String conversationId) {
    final String? me = _me;
    if (me == null || _store.viewing != conversationId) return;
    final String? upTo = lastServerMessageId(_store.copyOf(me, conversationId)?.messages ?? const <ChatMessage>[]);
    if (upTo != null) unawaited(_api.markRead(conversationId, upTo));
  }

  // ─── Sending ────────────────────────────────────────────────────────────────

  String _newRequestId() => newRequestId();

  /// Puts [text] in [copy] as a "Sending…" message and sends it. [copy] may be a conversation that does not exist
  /// on the server yet (its first message): then the send is a startConversation.
  SendAttempt sendNew(Conversation copy, String text) {
    _made += 1;
    final ChatMessage message = ChatMessage(
      id: 'pending-$_made',
      senderId: copy.ownerId,
      text: text,
      at: _now,
      status: MessageStatus.sending,
    );
    _requestIds[message.id] = _newRequestId();
    _store.put(copy.copyWith(messages: <ChatMessage>[...copy.messages, message]));
    return SendAttempt(
      conversationId: copy.id,
      messageId: message.id,
      outcome: _deliver(copy.ownerId, copy.id, message.id),
    );
  }

  /// A conversation that exists only in the app until its first message is accepted.
  String newProvisionalId() {
    _made += 1;
    return 'new-$_made';
  }

  /// Sends the failed message [messageId] again. The same request id goes with it, unless its words were changed
  /// (then it is a different message, and a new id).
  SendAttempt sendAgain(String me, String conversationId, ChatMessage failed, String words) {
    if (words != failed.text || !_requestIds.containsKey(failed.id)) _requestIds[failed.id] = _newRequestId();
    _store.changeMessage(
      me,
      conversationId,
      failed.id,
      (ChatMessage m) => m.copyWith(status: MessageStatus.sending, text: words, at: _now),
    );
    return SendAttempt(
      conversationId: conversationId,
      messageId: failed.id,
      outcome: _deliver(me, conversationId, failed.id),
    );
  }

  Future<Outcome> _deliver(String me, String conversationId, String messageId) async {
    final Conversation? copy = _store.copyOf(me, conversationId);
    final ChatMessage? message = copy?.messages.where((ChatMessage m) => m.id == messageId).firstOrNull;
    final String? requestId = _requestIds[messageId];
    if (copy == null || message == null || requestId == null) {
      return const NotAllowed('This conversation is no longer in your Chat Archives.');
    }
    _sending[conversationId] = (_sending[conversationId] ?? 0) + 1;
    final SentAnswer answer;
    try {
      answer = isProvisionalConversation(conversationId)
          ? await _api.start(subject: copy.subject, text: message.text, requestId: requestId)
          : await _api.send(conversationId: conversationId, text: message.text, requestId: requestId);
    } finally {
      _sending[conversationId] = (_sending[conversationId] ?? 1) - 1;
    }
    if (_disposed || _me != me) return answer.outcome;
    final Outcome outcome = _settle(me, conversationId, messageId, answer);
    _releaseHeld(outcome is Succeeded ? (outcome.id ?? conversationId) : conversationId, from: conversationId);
    return outcome;
  }

  /// Applies Serverpod's answer to the message that was "Sending…".
  Outcome _settle(String me, String conversationId, String messageId, SentAnswer answer) {
    final Conversation? copy = _store.copyOf(me, conversationId);
    if (copy == null) return answer.outcome;
    final List<ChatMessage> without = <ChatMessage>[
      for (final ChatMessage m in copy.messages)
        if (m.id != messageId) m,
    ];
    switch (answer.outcome) {
      case Succeeded():
        final ChatMessage? saved = answer.message;
        final String realId = answer.conversationId ?? conversationId;
        if (saved == null) return const Failed(FailureReason.serviceDown);
        _requestIds.remove(messageId);
        if (realId != conversationId) {
          // The first message was accepted, so the conversation now has the id Serverpod gave it. The app's
          // provisional copy gives way to it (joined with a copy already held under that id, if any).
          _store.remove(me, conversationId);
          final Conversation? real = _store.copyOf(me, realId);
          _store.put(
            Conversation(
              id: realId,
              ownerId: me,
              peerId: copy.peerId,
              peerName: copy.peerName,
              subject: copy.subject,
              startedAt: real?.startedAt ?? copy.startedAt,
              messages: mergeMessages(<ChatMessage>[...?real?.messages, ...without], <ChatMessage>[saved]),
              pinned: real?.pinned ?? false,
              unread: real?.unread ?? 0,
            ),
          );
        } else {
          _store.put(copy.copyWith(messages: mergeMessages(without, <ChatMessage>[saved])));
        }
        return Succeeded(id: realId);
      case final Failed failed:
        // It did not get through: the words stay in the chat as "Not sent", ready for Try again.
        _store.changeMessage(
          me,
          conversationId,
          messageId,
          (ChatMessage m) => m.copyWith(status: MessageStatus.failed, failure: failed.reason),
        );
        return failed;
      case Invalid() || NotAllowed():
        // Serverpod refused it (too long, not onboarded, not a participant): sending it again would be refused the
        // same way, so it leaves the chat and the page says why. A conversation that held nothing else goes too.
        _requestIds.remove(messageId);
        if (without.isEmpty && isProvisionalConversation(conversationId)) {
          _store.remove(me, conversationId);
        } else {
          _store.put(copy.copyWith(messages: without));
        }
        return answer.outcome;
    }
  }

  /// Once no send is on its way in the conversation, the student's own messages that the stream delivered
  /// meanwhile are added, each once.
  void _releaseHeld(String conversationId, {required String from}) {
    if ((_sending[from] ?? 0) > 0) return;
    final List<ChatMessage>? held = _heldOwn.remove(from);
    if (held != null && held.isNotEmpty) _add(conversationId, held);
  }

  // ─── Pin, delete, read ──────────────────────────────────────────────────────

  Future<Outcome> setPinned(String me, String conversationId, {required bool pinned}) async {
    final Outcome outcome = await _api.setPinned(conversationId, pinned: pinned);
    if (!outcome.succeeded || _disposed) return outcome;
    final Conversation? copy = _store.copyOf(me, conversationId);
    if (copy != null) _store.put(copy.copyWith(pinned: pinned));
    return outcome;
  }

  Future<Outcome> delete(String me, String conversationId) async {
    if (isProvisionalConversation(conversationId)) {
      // Never reached Serverpod, so there is nothing to delete there.
      _store.remove(me, conversationId);
      return const Succeeded();
    }
    final Outcome outcome = await _api.delete(conversationId);
    if (!outcome.succeeded || _disposed) return outcome;
    close(conversationId);
    _store.remove(me, conversationId);
    return outcome;
  }

  void markRead(String me, String conversationId) {
    final Conversation? copy = _store.copyOf(me, conversationId);
    if (copy == null) return;
    if (copy.unread > 0) _store.put(copy.copyWith(unread: 0));
    final String? upTo = lastServerMessageId(copy.messages);
    if (upTo != null && !isProvisionalConversation(conversationId)) {
      unawaited(_api.markRead(conversationId, upTo));
    }
  }
}

/// The signed-in student's [ServerChat]. A different student signing in gets a new one: the old one's streams and
/// timer are closed first.
final Provider<ServerChat> serverChatProvider = Provider<ServerChat>((Ref ref) {
  ref.watch(signedInStudentIdProvider);
  final ServerChat chat = ServerChat(ref);
  ref.onDispose(chat.dispose);
  return chat;
});

/// The server build's writes: the same answers as the demo's, from Serverpod.
class ServerMessagesWrites implements MessagesWrites {
  ServerMessagesWrites(this._ref);

  final Ref _ref;

  static const Invalid _empty = Invalid(<String, String>{messageTextField: 'Write a message first.'});
  static const Invalid _tooLong = Invalid(<String, String>{
    messageTextField: 'A message can be at most 2,000 characters. Shorten it, or send it in two parts.',
  });
  static const NotAllowed _gone = NotAllowed('This conversation is no longer in your Chat Archives.');

  ServerChat get _chat => _ref.read(serverChatProvider);

  MessagesStore get _store => _ref.read(messagesStoreProvider.notifier);

  Account? get _me => _ref.read(currentAccountProvider);

  /// Why [text] cannot be sent, checked here so the student hears at once; Serverpod checks the same again.
  Outcome? _refusal(String text) {
    if (_me == null) return const NotAllowed('Sign in to send messages.');
    if (text.isEmpty) return _empty;
    if (text.length > messageMaxLength) return _tooLong;
    return null;
  }

  @override
  SendAttempt send({
    required String peerId,
    required String peerName,
    required ChatSubject subject,
    required String text,
    bool bounty = false,
  }) {
    final String words = text.trim();
    final Outcome? refused = _refusal(words);
    if (refused != null) return SendAttempt.refused(refused);
    final Account me = _me!;
    if (peerId == me.id) return SendAttempt.refused(const NotAllowed('This is yours, so there is nobody to message.'));
    // The same words already wait as "Not sent" in a chat about this with them (one the server has, or one that exists
    // only here because its first message did not get through): that copy is the one sent, with its own request id,
    // so the chat keeps one bubble ([unsentCopyOf]).
    for (final Conversation c in _ref.read(messagesStoreProvider)) {
      if (c.ownerId != me.id || c.peerId != peerId || !c.subject.sameAs(subject)) continue;
      final ChatMessage? unsent = unsentCopyOf(c, me.id, words);
      if (unsent != null) return _chat.sendAgain(me.id, c.id, unsent, words);
    }
    for (final Conversation c in _ref.read(messagesStoreProvider)) {
      if (c.ownerId == me.id && c.peerId == peerId && c.subject.sameAs(subject) && !isProvisionalConversation(c.id)) {
        return _chat.sendNew(c, words);
      }
    }
    // No conversation about this with them is known: the first message starts one (or, on the server, finds it).
    return _chat.sendNew(
      Conversation(
        id: _chat.newProvisionalId(),
        ownerId: me.id,
        peerId: peerId,
        peerName: peerName,
        subject: subject,
        startedAt: _ref.read(demoClockProvider)(),
      ),
      words,
    );
  }

  @override
  SendAttempt sendIn(String conversationId, String text) {
    final String words = text.trim();
    final Outcome? refused = _refusal(words);
    if (refused != null) return SendAttempt.refused(refused);
    final Conversation? copy = _store.copyOf(_me!.id, conversationId);
    if (copy == null) return SendAttempt.refused(_gone);
    // The same words already wait in this chat as "Not sent": that copy is the one sent ([unsentCopyOf]).
    final ChatMessage? unsent = unsentCopyOf(copy, copy.ownerId, words);
    if (unsent != null) return _chat.sendAgain(copy.ownerId, conversationId, unsent, words);
    if (isProvisionalConversation(conversationId)) {
      return SendAttempt.refused(
        const NotAllowed('Your first message here has not been sent yet. Send it again before writing another.'),
      );
    }
    return _chat.sendNew(copy, words);
  }

  @override
  SendAttempt retry(String conversationId, String messageId, {String? text}) {
    final Account? me = _me;
    if (me == null) return SendAttempt.refused(const NotAllowed('Sign in to send messages.'));
    final Conversation? copy = _store.copyOf(me.id, conversationId);
    final ChatMessage? failed =
        copy?.messages.where((ChatMessage m) => m.id == messageId && m.senderId == me.id).firstOrNull;
    if (copy == null || failed == null || failed.status != MessageStatus.failed) {
      return SendAttempt.refused(const NotAllowed('That message was already sent.'));
    }
    final String words = (text ?? failed.text).trim();
    final Outcome? refused = _refusal(words);
    if (refused != null) return SendAttempt.refused(refused);
    return _chat.sendAgain(me.id, conversationId, failed, words);
  }

  @override
  Future<Outcome> pin(String conversationId) => _setPinned(conversationId, pinned: true);

  @override
  Future<Outcome> unpin(String conversationId) => _setPinned(conversationId, pinned: false);

  Future<Outcome> _setPinned(String conversationId, {required bool pinned}) async {
    final Account? me = _me;
    if (me == null) return const NotAllowed('Sign in first.');
    if (_store.copyOf(me.id, conversationId) == null) return _gone;
    return _chat.setPinned(me.id, conversationId, pinned: pinned);
  }

  @override
  Future<Outcome> delete(String conversationId) async {
    final Account? me = _me;
    if (me == null) return const NotAllowed('Sign in first.');
    if (_store.copyOf(me.id, conversationId) == null) return _gone;
    return _chat.delete(me.id, conversationId);
  }

  @override
  void markRead(String conversationId) {
    final Account? me = _me;
    if (me != null) _chat.markRead(me.id, conversationId);
  }

  @override
  String simulatedMessage({
    required Account from,
    required String toId,
    required String toName,
    required ChatSubject subject,
    required String text,
    bool bounty = false,
  }) =>
      throw UnsupportedError('The server build simulates nobody: every message comes from a real student.');

  @override
  String statusLine({
    required String firstId,
    required String firstName,
    required String secondId,
    required String secondName,
    required ChatSubject subject,
    required String text,
    String? causedBy,
  }) =>
      throw UnsupportedError('In the server build the server writes a status line itself; the app never does.');
}
