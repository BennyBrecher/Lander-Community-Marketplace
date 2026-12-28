// Every conversation and every message (SRS 3.5), kept the way a server would keep them: one copy of each
// conversation per student. Sending, trying again, pinning, unpinning and deleting go through here.
//
// THERE IS NO SERVER YET, so this file plays its part, in the order a server would work:
//   1. a message is put in the sender's copy as "Sending…" (SRS 4.4: never shown as sent before LCM accepts it);
//   2. it travels for a moment (messageSendLatency) through the demo connection (Settings → Demo controls), which can
//      stop it: then it is marked "Not sent", its words kept for Try again (SRS 4.1.3, Message status; 4.4,
//      Connection failure);
//   3. accepted, it is marked sent, added to the other student's copy (made if they have none, or deleted theirs),
//      and they are notified (SRS 3.5; SRS 6.1, the messaging tracer bullet);
//   4. if the other student is simulated, their reply follows a few seconds later (demo_peers.dart).
// Everything is in the phone's memory: gone when LCM closes, but signing out keeps it, so you can sign in as the
// other student and read their copy. It starts with a few made-up conversations of the demo business owner's
// (demo_conversations.dart) and the demo student's practice chats about listings he bought or sold; everyone else
// starts with none. When the AWS backend arrives, each write becomes a call to it, and the screens
// keep reading the same Outcomes.
//
// This feature imports neither listings nor businesses (AGENTS.md rule 7): a conversation names what it is about
// with plain values (conversation.dart).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_network.dart';
import '../../../core/demo/demo_simulation.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/router/route_paths.dart';
import '../../auth/data/account.dart';
import '../../auth/data/people.dart';
import '../../auth/data/session.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../settings/data/notification_settings.dart';
import 'chat_message.dart';
import 'conversation.dart';
import 'demo_conversations.dart';
import 'demo_peers.dart';
import 'practice_subjects.dart';
import 'server_chat.dart';

/// How long a message takes to reach LCM in the demo: long enough to see "Sending…", short enough not to wait.
const Duration messageSendLatency = Duration(milliseconds: 600);

/// The field name an empty message's sentence is filed under.
const String messageTextField = 'text';

/// The answer to pressing Send with nothing written.
const Invalid _emptyMessage = Invalid(<String, String>{messageTextField: 'Write a message first.'});

/// The answer about a conversation the student has deleted (or never had).
const NotAllowed _notInArchive = NotAllowed('This conversation is no longer in your Chat Archives.');

/// The not-sent copy of [words] that [me] already has in [copy] ("Not sent ... Try again"), or null. Sending exactly
/// those words again sends THAT copy (the same message, the same request id) instead of adding a second bubble: a
/// student who sent, lost the connection, and pressed "Message seller" again with the same words in the box used to
/// end up with the words twice, and Try again on the first sent them a second time (found 2026-12-17). Both builds.
ChatMessage? unsentCopyOf(Conversation copy, String me, String words) {
  for (final ChatMessage m in copy.messages.reversed) {
    if (m.senderId == me && m.status == MessageStatus.failed && m.text.trim() == words) return m;
  }
  return null;
}

/// One press of Send: where the message went (so it can be tried again), and the answer, which arrives once LCM
/// accepted or refused it. A refusal before anything was written (an empty box, messaging yourself) has no ids.
@immutable
class SendAttempt {
  const SendAttempt({required this.outcome, this.conversationId, this.messageId});

  /// An attempt refused at once, before any message was made.
  SendAttempt.refused(Outcome refusal) : this(outcome: Future<Outcome>.value(refusal));

  final Future<Outcome> outcome;
  final String? conversationId;
  final String? messageId;
}

/// What the store holds when the app opens. The server build starts with nothing (the signed-in student's own
/// conversations are fetched). The demo build starts with the demo business owner's made-up conversations
/// (demo_conversations.dart), dated back from when the app was opened: the wall clock, read once, so a demo clock
/// that jumps ahead does not move them. A test of the server's chat, which runs in the demo build, hands in none.
final Provider<List<Conversation>> startingConversationsProvider = Provider<List<Conversation>>(
  (Ref ref) => usesServer
      ? const <Conversation>[]
      : List<Conversation>.unmodifiable(<Conversation>[
          ...demoConversations(ref.read(wallClockProvider)()),
          ...demoCustomerConversations(ref.read(wallClockProvider)()),
          ...demoSaleConversations(ref.read(wallClockProvider)()),
        ]),
);

/// The store: every student's copies of every conversation, in memory. Screens read it through the providers below
/// and change it only through [MessagesWrites].
class MessagesStore extends Notifier<List<Conversation>> {
  int _conversationsMade = 0;
  int _messagesMade = 0;
  final List<Timer> _timers = <Timer>[];

  /// The conversation the signed-in student has open on screen right now, or null. A message arriving in it is read
  /// at once (no count, no banner). A plain field, not part of the state: nothing needs to redraw when it changes.
  String? viewing;

  @override
  List<Conversation> build() {
    ref.onDispose(() {
      for (final Timer timer in _timers) {
        timer.cancel();
      }
    });
    if (usesServer) {
      // The server build holds only the signed-in student's own conversations, as Serverpod has them. A different
      // student signing in starts from nothing, and the list is fetched (and kept fresh) by server_chat.dart.
      final String? student = ref.watch(signedInStudentIdProvider);
      if (student != null) {
        unawaited(Future<void>.microtask(() {
          if (ref.mounted) ref.read(serverChatProvider).start();
        }));
      }
    }
    // Read, not watched: nothing may start the store again once it holds what people wrote.
    return ref.read(startingConversationsProvider);
  }

  /// [ownerId]'s copy of the conversation [id], or null.
  Conversation? copyOf(String ownerId, String id) {
    for (final Conversation c in state) {
      if (c.ownerId == ownerId && c.id == id) return c;
    }
    return null;
  }

  /// [ownerId]'s copy of the conversation with [peerId] about [subject], or null.
  Conversation? _copyAbout(String ownerId, String peerId, ChatSubject subject) {
    for (final Conversation c in state) {
      if (c.ownerId == ownerId && c.peerId == peerId && c.subject.sameAs(subject)) return c;
    }
    return null;
  }

  /// [me]'s copy of the conversation with [peerId] about [subject]: the one there is, or a new one. A new copy reuses
  /// the conversation's id when the other student still has theirs (you deleted yours and are writing again).
  Conversation _openFor(Account me, String peerId, String peerName, ChatSubject subject) {
    final Conversation? mine = _copyAbout(me.id, peerId, subject);
    if (mine != null) return mine;
    final Conversation? theirs = _copyAbout(peerId, me.id, subject);
    final Conversation made = Conversation(
      id: theirs?.id ?? _newConversationId(),
      ownerId: me.id,
      peerId: peerId,
      peerName: peerName,
      subject: subject,
      startedAt: _now,
    );
    put(made);
    return made;
  }

  DateTime get _now => ref.read(demoClockProvider)();

  String _newConversationId() {
    _conversationsMade += 1;
    return 'chat-$_conversationsMade';
  }

  String _newMessageId() {
    _messagesMade += 1;
    return 'm-$_messagesMade';
  }

  /// Puts [copy] in the store, in place of the copy it replaces. Only the writes in this file and the server
  /// build's chat (server_chat.dart) call this; a screen never does.
  void put(Conversation copy) {
    final List<Conversation> next = <Conversation>[];
    bool replaced = false;
    for (final Conversation c in state) {
      if (c.ownerId == copy.ownerId && c.id == copy.id) {
        next.add(copy);
        replaced = true;
      } else {
        next.add(c);
      }
    }
    if (!replaced) next.add(copy);
    state = List<Conversation>.unmodifiable(next);
  }

  /// Takes [ownerId]'s copy of the conversation [id] out of the store.
  void remove(String ownerId, String id) => state = List<Conversation>.unmodifiable(<Conversation>[
        for (final Conversation c in state)
          if (!(c.ownerId == ownerId && c.id == id)) c,
      ]);

  /// Practice copy only: takes everyone's copy of every conversation about [kind] [id] out of the store, as the server
  /// does when a developer deletes the post for good. Returns the conversations' ids.
  Set<String> removeAbout(ChatSubjectKind kind, String id) {
    bool about(Conversation c) => c.subject.kind == kind && c.subject.id == id;
    final Set<String> gone = <String>{
      for (final Conversation c in state)
        if (about(c)) c.id,
    };
    if (gone.isNotEmpty) {
      state = List<Conversation>.unmodifiable(state.where((Conversation c) => !about(c)));
    }
    return gone;
  }

  /// Changes the message [messageId] in [ownerId]'s copy of [id] with [change], and returns it changed.
  ChatMessage? changeMessage(String ownerId, String id, String messageId, ChatMessage Function(ChatMessage) change) {
    final Conversation? copy = copyOf(ownerId, id);
    if (copy == null) return null;
    ChatMessage? changed;
    put(copy.copyWith(messages: <ChatMessage>[
      for (final ChatMessage m in copy.messages)
        if (m.id == messageId) changed = change(m) else m,
    ]));
    return changed;
  }

  /// Adds [message] to [ownerId]'s copy of [id] (made from [template] if they have none), counting it unread unless
  /// it is their own or they have the conversation open. [alreadySeen] is for a status line about something
  /// [ownerId] did themselves: nobody wrote it, but it is no news to them.
  void _receive(
    String ownerId,
    String id,
    ChatMessage message,
    Conversation Function() template, {
    bool alreadySeen = false,
  }) {
    final Conversation copy = copyOf(ownerId, id) ?? template();
    final bool seen = alreadySeen ||
        message.senderId == ownerId ||
        (viewing == id && ref.read(currentAccountProvider)?.id == ownerId);
    put(copy.copyWith(messages: <ChatMessage>[...copy.messages, message], unread: copy.unread + (seen ? 0 : 1)));
  }

  /// Waits [time], unless the store is thrown away first (a test ending, LCM closing): then it never finishes.
  Future<void> _wait(Duration time) {
    final Completer<void> done = Completer<void>();
    _timers.add(Timer(time, done.complete));
    return done.future;
  }

  void _later(Duration time, VoidCallback action) => _timers.add(Timer(time, action));
}

final NotifierProvider<MessagesStore, List<Conversation>> messagesStoreProvider =
    NotifierProvider<MessagesStore, List<Conversation>>(MessagesStore.new);

/// Every change to a conversation. Each answers with an [Outcome] (SRS 4.4, "Request outcomes").
///
/// This is the interface the screens know. [DemoMessagesWrites] below is the demo build's pretend server;
/// ServerMessagesWrites (server_chat.dart) sends each one to Serverpod. A send answers in two parts either way: the
/// "Sending…" message is in the chat at once, and the [SendAttempt]'s outcome arrives when LCM accepted or refused
/// it.
abstract interface class MessagesWrites {
  /// Sends [text] to [peerId] about [subject]: "Message Seller" on an item, Message on a service's flyer (SRS 3.5,
  /// Sending A Message). It continues the conversation about the same thing if there is one, or starts one.
  /// [bounty] tags a Looking For claim (SRS 3.7; slice 5).
  SendAttempt send({
    required String peerId,
    required String peerName,
    required ChatSubject subject,
    required String text,
    bool bounty = false,
  });

  /// Sends [text] in the conversation [conversationId] (SRS 3.5, Continuing A conversation).
  SendAttempt sendIn(String conversationId, String text);

  /// Sends the message [messageId] again after it failed, with [text] when the words were changed first. It keeps
  /// its place: nothing is written twice.
  SendAttempt retry(String conversationId, String messageId, {String? text});

  /// Moves the conversation into the pinned group at the top of Chat Archives (SRS 3.5, Pinning A conversation).
  Future<Outcome> pin(String conversationId);

  /// Moves it back to its date slot (SRS 3.5, Unpinning A conversation).
  Future<Outcome> unpin(String conversationId);

  /// Deletes the signed-in student's copy of the conversation, and only theirs (SRS 3.5, Deleting A conversation).
  Future<Outcome> delete(String conversationId);

  /// The signed-in student opened the conversation: its messages and their notifications are read now.
  void markRead(String conversationId);

  /// Demo only: a simulated student writes first (slice 5). The server build simulates nobody.
  String simulatedMessage({
    required Account from,
    required String toId,
    required String toName,
    required ChatSubject subject,
    required String text,
    bool bounty = false,
  });

  /// Practice copy only: LCM itself writes [text] as a status line (chat_message.dart) in the conversation between
  /// the students [firstId] and [secondId] about [subject], in both their copies. The conversation is made if they
  /// have none about it. Nobody is notified here: the feature that asks for the line tells whom it wants told.
  /// [causedBy] is the student whose own doing the line reports, when it is one of the two: it is no news to them,
  /// so it is not counted unread for them. Returns the conversation's id.
  ///
  /// In the server build the server writes such a line itself, as part of the request that caused it, and it arrives
  /// with the conversation's other messages.
  String statusLine({
    required String firstId,
    required String firstName,
    required String secondId,
    required String secondName,
    required ChatSubject subject,
    required String text,
    String? causedBy,
  });
}

/// The demo build's writes: the pretend server described at the top of this file.
class DemoMessagesWrites implements MessagesWrites {
  DemoMessagesWrites(this._ref);

  final Ref _ref;

  MessagesStore get _store => _ref.read(messagesStoreProvider.notifier);

  Account? get _me => _ref.read(currentAccountProvider);

  /// Why the signed-in person may not message anyone, or null when they may.
  NotAllowed? get _cannotMessage {
    final Account? me = _me;
    if (me == null) return const NotAllowed('Sign in to send messages.');
    if (me.role.usesDashboardOnly) {
      return const NotAllowed('College staff accounts review LCM; they do not message students.');
    }
    return null;
  }

  /// [bounty] tags a Looking For claim (SRS 3.7, Claiming A Bounty: "sent with BOUNTY metadata"; slice 5); the
  /// requester's notification then says it is a claim.
  @override
  SendAttempt send({
    required String peerId,
    required String peerName,
    required ChatSubject subject,
    required String text,
    bool bounty = false,
  }) {
    final NotAllowed? refused = _cannotMessage;
    if (refused != null) return SendAttempt.refused(refused);
    final Account me = _me!;
    if (peerId == me.id) return SendAttempt.refused(const NotAllowed('This is yours, so there is nobody to message.'));
    final String words = text.trim();
    if (words.isEmpty) return SendAttempt.refused(_emptyMessage);
    final Conversation copy = _store._openFor(me, peerId, peerName, subject);
    // The same words already wait in the chat as "Not sent": that copy is the one sent ([unsentCopyOf]).
    final ChatMessage? unsent = unsentCopyOf(copy, me.id, words);
    if (unsent != null) return retry(copy.id, unsent.id, text: words);
    final ChatMessage message = ChatMessage(
      id: _store._newMessageId(),
      senderId: me.id,
      text: words,
      at: _store._now,
      status: MessageStatus.sending,
      bounty: bounty,
    );
    _store.put(copy.copyWith(messages: <ChatMessage>[...copy.messages, message]));
    return SendAttempt(
      conversationId: copy.id,
      messageId: message.id,
      outcome: _deliver(me, copy.id, message.id),
    );
  }

  @override
  SendAttempt sendIn(String conversationId, String text) {
    final NotAllowed? refused = _cannotMessage;
    if (refused != null) return SendAttempt.refused(refused);
    final Conversation? copy = _store.copyOf(_me!.id, conversationId);
    if (copy == null) {
      return SendAttempt.refused(_notInArchive);
    }
    return send(peerId: copy.peerId, peerName: copy.peerName, subject: copy.subject, text: text);
  }

  /// It keeps its place and its id.
  @override
  SendAttempt retry(String conversationId, String messageId, {String? text}) {
    final NotAllowed? refused = _cannotMessage;
    if (refused != null) return SendAttempt.refused(refused);
    final Account me = _me!;
    final Conversation? copy = _store.copyOf(me.id, conversationId);
    final ChatMessage? failed =
        copy?.messages.where((ChatMessage m) => m.id == messageId && m.senderId == me.id).firstOrNull;
    if (copy == null || failed == null || failed.status != MessageStatus.failed) {
      return SendAttempt.refused(const NotAllowed('That message was already sent.'));
    }
    final String words = (text ?? failed.text).trim();
    if (words.isEmpty) return SendAttempt.refused(_emptyMessage);
    _store.changeMessage(
      me.id,
      conversationId,
      messageId,
      (ChatMessage m) => m.copyWith(status: MessageStatus.sending, text: words, at: _store._now),
    );
    return SendAttempt(
      conversationId: conversationId,
      messageId: messageId,
      outcome: _deliver(me, conversationId, messageId),
    );
  }

  /// Steps 2 to 4 at the top of this file, for the message [messageId] that [sender] wrote in [conversationId].
  Future<Outcome> _deliver(Account sender, String conversationId, String messageId) async {
    await _store._wait(messageSendLatency);
    final Failed? down = demoNetworkFailure(_ref.read(demoConnectionProvider));
    if (down != null) {
      _store.changeMessage(
        sender.id,
        conversationId,
        messageId,
        (ChatMessage m) => m.copyWith(status: MessageStatus.failed, failure: down.reason),
      );
      return down;
    }
    final ChatMessage? accepted = _store.changeMessage(
      sender.id,
      conversationId,
      messageId,
      (ChatMessage m) => m.copyWith(status: MessageStatus.sent),
    );
    final Conversation? mine = _store.copyOf(sender.id, conversationId);
    if (accepted == null || mine == null) return _notInArchive;
    _hand(mine.subject, conversationId, accepted, from: sender.id, fromName: sender.displayName, to: mine.peerId);
    if (isSimulatedPerson(mine.peerId) && _ref.read(simulatedStudentsProvider)) {
      _store._later(
        simulatedReplyDelay,
        () => _simulatedAnswer(mine.peerId, mine.peerName, sender, mine.subject, conversationId),
      );
    }
    return Succeeded(id: conversationId);
  }

  /// Puts the accepted [message] from [from] in [to]'s copy of the conversation and notifies [to] (SRS 3.5: "The
  /// owner will receive a notification of the interaction").
  void _hand(
    ChatSubject subject,
    String conversationId,
    ChatMessage message, {
    required String from,
    required String fromName,
    required String to,
  }) {
    _store._receive(
      to,
      conversationId,
      message,
      () => Conversation(
        id: conversationId,
        ownerId: to,
        peerId: from,
        peerName: fromName,
        subject: subject,
        startedAt: message.at,
      ),
    );
    final bool watching = _store.viewing == conversationId && _me?.id == to;
    _ref.read(notificationsStoreProvider.notifier).raise(
          recipientId: to,
          // A claim on a Looking For post (slice 5) answers to its own switch and says what it is.
          kind: message.bounty ? NotificationKind.lookingFor : NotificationKind.messages,
          title: message.bounty ? '$fromName claimed your Looking For\u00A0post' : fromName,
          body: message.text,
          route: RoutePaths.chat(conversationId),
          actorId: from,
          conversationId: conversationId,
          alreadyRead: watching,
        );
  }

  /// A simulated student's answer: written in their copy, then handed to [student] like any other message.
  void _simulatedAnswer(String peerId, String peerName, Account student, ChatSubject subject, String conversationId) {
    final Conversation? theirs = _store.copyOf(peerId, conversationId);
    final int sentBefore = theirs?.messages.where((ChatMessage m) => m.senderId == peerId).length ?? 0;
    // About a Looking For post someone else asked for, the simulated student is the one who claimed it.
    final bool claimer = subject.kind == ChatSubjectKind.lookingFor && subject.ownerId != peerId;
    // About a service the conversation names someone else as the owner of, they are the customer.
    final bool customer =
        subject.kind == ChatSubjectKind.service && subject.ownerId != null && subject.ownerId != peerId;
    final ChatMessage reply = ChatMessage(
      id: _store._newMessageId(),
      senderId: peerId,
      text: simulatedReply(subject.kind, sentBefore, claimer: claimer, customer: customer),
      at: _store._now,
    );
    _store._receive(
      peerId,
      conversationId,
      reply,
      () => Conversation(
        id: conversationId,
        ownerId: peerId,
        peerId: student.id,
        peerName: student.displayName,
        subject: subject,
        startedAt: reply.at,
      ),
    );
    _hand(subject, conversationId, reply, from: peerId, fromName: peerName, to: student.id);
  }

  /// A simulated student [from] writes first to [toId] about [subject] (slice 5: a simulated student claiming your
  /// Looking For post, [bounty] true, so settling and rating can be shown on one phone). It is "someone else's
  /// phone", so the demo connection does not stop it. Returns the conversation's id.
  @override
  String simulatedMessage({
    required Account from,
    required String toId,
    required String toName,
    required ChatSubject subject,
    required String text,
    bool bounty = false,
  }) {
    final Conversation? theirs = _store._copyAbout(toId, from.id, subject);
    final Conversation? mine = _store._copyAbout(from.id, toId, subject);
    final String conversationId = theirs?.id ?? mine?.id ?? _store._newConversationId();
    final ChatMessage message = ChatMessage(
      id: _store._newMessageId(),
      senderId: from.id,
      text: text,
      at: _store._now,
      bounty: bounty,
    );
    _store._receive(
      from.id,
      conversationId,
      message,
      () => Conversation(
        id: conversationId,
        ownerId: from.id,
        peerId: toId,
        peerName: toName,
        subject: subject,
        startedAt: message.at,
      ),
    );
    _hand(subject, conversationId, message, from: from.id, fromName: from.displayName, to: toId);
    return conversationId;
  }

  /// Each student's copy gets the same line, with the same id. It is "LCM's own doing", so the demo connection does
  /// not stop it (the request that caused it has already got through).
  @override
  String statusLine({
    required String firstId,
    required String firstName,
    required String secondId,
    required String secondName,
    required ChatSubject subject,
    required String text,
    String? causedBy,
  }) {
    final Conversation? ofFirst = _store._copyAbout(firstId, secondId, subject);
    final Conversation? ofSecond = _store._copyAbout(secondId, firstId, subject);
    final String conversationId = ofFirst?.id ?? ofSecond?.id ?? _store._newConversationId();
    final ChatMessage line = ChatMessage(
      id: _store._newMessageId(),
      senderId: lcmSenderId,
      text: text,
      at: _store._now,
      statusLine: true,
    );
    void write(String ownerId, String peerId, String peerName) => _store._receive(
          ownerId,
          conversationId,
          line,
          () => Conversation(
            id: conversationId,
            ownerId: ownerId,
            peerId: peerId,
            peerName: peerName,
            subject: subject,
            startedAt: line.at,
          ),
          alreadySeen: causedBy == ownerId,
        );
    write(firstId, secondId, secondName);
    write(secondId, firstId, firstName);
    return conversationId;
  }

  @override
  Future<Outcome> pin(String conversationId) async => _setPinned(conversationId, pinned: true);

  @override
  Future<Outcome> unpin(String conversationId) async => _setPinned(conversationId, pinned: false);

  Outcome _setPinned(String conversationId, {required bool pinned}) {
    final Failed? down = demoNetworkFailure(_ref.read(demoConnectionProvider));
    if (down != null) return down;
    final NotAllowed? refused = _cannotMessage;
    if (refused != null) return refused;
    final Conversation? copy = _store.copyOf(_me!.id, conversationId);
    if (copy == null) return _notInArchive;
    _store.put(copy.copyWith(pinned: pinned));
    return const Succeeded();
  }

  /// The other student keeps their own copy until they delete it too. Its notifications are marked read.
  @override
  Future<Outcome> delete(String conversationId) async {
    final Failed? down = demoNetworkFailure(_ref.read(demoConnectionProvider));
    if (down != null) return down;
    final NotAllowed? refused = _cannotMessage;
    if (refused != null) return refused;
    final Account me = _me!;
    if (_store.copyOf(me.id, conversationId) == null) {
      return _notInArchive;
    }
    _store.remove(me.id, conversationId);
    _ref.read(notificationsStoreProvider.notifier).markConversationRead(me.id, conversationId);
    return const Succeeded();
  }

  @override
  void markRead(String conversationId) {
    final Account? me = _me;
    if (me == null) return;
    final Conversation? copy = _store.copyOf(me.id, conversationId);
    if (copy != null && copy.unread > 0) _store.put(copy.copyWith(unread: 0));
    _ref.read(notificationsStoreProvider.notifier).markConversationRead(me.id, conversationId);
  }
}

final Provider<MessagesWrites> messagesWritesProvider = Provider<MessagesWrites>(
  (Ref ref) => usesServer ? ServerMessagesWrites(ref) : DemoMessagesWrites(ref),
);

/// The signed-in student's Chat Archives, in order: pinned group first, then the rest, newest first.
final Provider<ChatArchive> chatArchiveProvider = Provider<ChatArchive>((Ref ref) {
  final String? me = ref.watch(currentAccountProvider)?.id;
  if (me == null) return ChatArchive.empty;
  return archiveOrder(<Conversation>[
    for (final Conversation c in ref.watch(messagesStoreProvider))
      if (c.ownerId == me) usesServer ? c : asItStands(ref, c),
  ]);
});

/// The signed-in student's copy of the conversation [id], or null (deleted, or not theirs).
final conversationProvider = Provider.family<Conversation?, String>(
  (Ref ref, String id) {
    final String? me = ref.watch(currentAccountProvider)?.id;
    if (me == null) return null;
    for (final Conversation c in ref.watch(messagesStoreProvider)) {
      if (c.ownerId == me && c.id == id) return usesServer ? c : asItStands(ref, c);
    }
    return null;
  },
);

/// The number on the Chats tab: the signed-in student's unread messages, or 0 while the Messages switch in Settings
/// is off (the messages themselves are still marked unread in Chat Archives).
final Provider<int> chatsTabCountProvider = Provider<int>((Ref ref) {
  if (!ref.watch(notificationSwitchProvider(NotificationKind.messages))) return 0;
  int count = 0;
  for (final Conversation c in ref.watch(chatArchiveProvider).all) {
    count += c.unread;
  }
  return count;
});

/// "Now" for the times on Chat Archives and in a conversation ("5m", "2h"): read again whenever a message moves and
/// once a minute, so the times stay right without a timer per row.
final Provider<DateTime> chatsNowProvider = Provider<DateTime>((Ref ref) {
  ref.watch(messagesStoreProvider);
  final DateTime now = ref.watch(demoClockProvider)();
  // invalidateSelf throws this value away, so the next read works it out afresh.
  final Timer tick = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(tick.cancel);
  return now;
});

/// How long ago [at] was, short, for a chat row: "Now", "5m", "2h", "3d", then the date ("12 Oct").
String chatTimeShort(DateTime at, DateTime now) {
  final Duration ago = now.difference(at);
  if (ago.inMinutes < 1) return 'Now';
  if (ago.inHours < 1) return '${ago.inMinutes}m';
  if (ago.inDays < 1) return '${ago.inHours}h';
  if (ago.inDays < 7) return '${ago.inDays}d';
  return '${at.day} ${_months[at.month - 1]}';
}

/// The same, as VoiceOver should say it: "just now", "5 minutes ago", "on 12 October".
String chatTimeSpoken(DateTime at, DateTime now) {
  final Duration ago = now.difference(at);
  String plural(int n, String unit) => n == 1 ? '1 $unit ago' : '$n ${unit}s ago';
  if (ago.inMinutes < 1) return 'just now';
  if (ago.inHours < 1) return plural(ago.inMinutes, 'minute');
  if (ago.inDays < 1) return plural(ago.inHours, 'hour');
  if (ago.inDays < 7) return plural(ago.inDays, 'day');
  return 'on ${at.day} ${_monthNames[at.month - 1]}';
}

const List<String> _months = <String>[
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const List<String> _monthNames = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
