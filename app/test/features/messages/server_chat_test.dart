// The server build's chat (features/messages/data/server_chat.dart), with a fake Serverpod: sending, Try again with
// the same request id, the live stream, catch-up after a drop, and one copy per message whatever way it arrives
// (SDD 4.4, TB1; use case UC-1).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/live_link.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The signed-in student in these tests (the demo student's id stands in for a server id) and the other one.
const String _me = demoStudentId;
const String _covy = '31';

final DateTime _noon = DateTime(2026, 11, 30, 12);

const ChatSubject _lamp = ChatSubject(kind: ChatSubjectKind.item, id: '12', title: 'Desk lamp', route: '/listing/12');

ChatMessage _saved(int id, String from, String text) =>
    ChatMessage(id: '$id', senderId: from, text: text, at: _noon.add(Duration(seconds: id)));

/// Serverpod's Messaging module, as far as the app can tell. It keeps what it "saved", so a fetch and a stream can
/// both hand out the same message, the way the real server does.
class _FakeChat implements ChatApi {
  /// What the list call answers; null = it does not get through.
  List<ChatSummary>? list = <ChatSummary>[];

  /// The messages saved per conversation, oldest first.
  final Map<String, List<ChatMessage>> saved = <String, List<ChatMessage>>{};

  /// One live stream per watch call, newest last.
  final Map<String, List<StreamController<ChatMessage>>> streams = <String, List<StreamController<ChatMessage>>>{};
  final StreamController<({String conversationId, ChatMessage message})> all =
      StreamController<({String conversationId, ChatMessage message})>.broadcast();

  /// Every request id a send or start arrived with, in order, and what each one saved (a repeat gets the same).
  final List<String> requestIds = <String>[];
  final Map<String, ChatMessage> _byRequest = <String, ChatMessage>{};

  /// Every "give me messages after X" that arrived: the X (null = the newest page).
  final List<String?> askedAfter = <String?>[];
  final List<String> readUpTo = <String>[];

  /// Set to make the next send answer this instead of saving.
  Outcome? nextSend;

  /// Set to hold sends back until completed, so a test can act while one is on its way.
  Completer<void>? gate;
  bool messagesFail = false;
  int _nextId = 100;

  /// The stream the app currently holds for [conversationId].
  StreamController<ChatMessage> streamOf(String conversationId) => streams[conversationId]!.last;

  Future<SentAnswer> _save(String conversationId, String text, String requestId) async {
    requestIds.add(requestId);
    final Completer<void>? held = gate;
    if (held != null) await held.future;
    final Outcome? refusal = nextSend;
    if (refusal != null) {
      nextSend = null;
      return SentAnswer(refusal);
    }
    final ChatMessage message = _byRequest[requestId] ??= () {
      final ChatMessage made = _saved(_nextId++, _me, text);
      (saved[conversationId] ??= <ChatMessage>[]).add(made);
      return made;
    }();
    return SentAnswer(Succeeded(id: conversationId), conversationId: conversationId, message: message);
  }

  @override
  Future<List<ChatSummary>?> conversations() async => list;

  @override
  Future<SentAnswer> start({required ChatSubject subject, required String text, required String requestId}) =>
      _save('7', text, requestId);

  @override
  Future<SentAnswer> send({required String conversationId, required String text, required String requestId}) =>
      _save(conversationId, text, requestId);

  @override
  Future<List<ChatMessage>?> messages(String conversationId, {String? afterId}) async {
    askedAfter.add(afterId);
    if (messagesFail) return null;
    final int after = int.tryParse(afterId ?? '') ?? -1;
    return <ChatMessage>[
      for (final ChatMessage m in saved[conversationId] ?? const <ChatMessage>[])
        if (int.parse(m.id) > after) m,
    ];
  }

  @override
  Stream<ChatMessage> watch(String conversationId) {
    final StreamController<ChatMessage> controller = StreamController<ChatMessage>();
    (streams[conversationId] ??= <StreamController<ChatMessage>>[]).add(controller);
    return controller.stream;
  }

  @override
  Stream<({String conversationId, ChatMessage message})> watchAll() => all.stream;

  @override
  Future<Outcome> setPinned(String conversationId, {required bool pinned}) async => const Succeeded();

  @override
  Future<Outcome> delete(String conversationId) async => const Succeeded();

  @override
  Future<void> markRead(String conversationId, String upToMessageId) async => readUpTo.add(upToMessageId);
}

final Provider<ServerMessagesWrites> _writesProvider = Provider<ServerMessagesWrites>(ServerMessagesWrites.new);

Future<ProviderContainer> _container(_FakeChat fake) async {
  SharedPreferences.setMockInitialValues(<String, Object>{sessionKey: _me});
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final ProviderContainer container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      wallClockProvider.overrideWithValue(() => _noon),
      chatApiProvider.overrideWithValue(fake),
      // The server build's store starts empty; these tests run in the demo build, whose store starts with the demo
      // business owner's made-up conversations.
      startingConversationsProvider.overrideWithValue(const <Conversation>[]),
    ],
  );
  addTearDown(container.dispose);
  container.listen(messagesStoreProvider, (_, _) {});
  return container;
}

/// Puts the student's copy of conversation 7 (with Covy, about the lamp) in the store, holding [messages].
void _hold(ProviderContainer c, List<ChatMessage> messages) => c.read(messagesStoreProvider.notifier).put(
      Conversation(
        id: '7',
        ownerId: _me,
        peerId: _covy,
        peerName: 'covy',
        subject: _lamp,
        startedAt: _noon,
        messages: messages,
      ),
    );

List<ChatMessage> _messages(ProviderContainer c, [String id = '7']) =>
    c.read(messagesStoreProvider.notifier).copyOf(_me, id)?.messages ?? const <ChatMessage>[];

/// Lets everything already queued run.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('one copy of each message, in order', () {
    test('a repeat is kept once, and saved messages sort by the id Serverpod gave them', () {
      final List<ChatMessage> merged = mergeMessages(
        <ChatMessage>[_saved(3, _covy, 'three'), _saved(1, _me, 'one')],
        <ChatMessage>[_saved(2, _covy, 'two'), _saved(3, _covy, 'three'), _saved(1, _me, 'one')],
      );
      expect(merged.map((ChatMessage m) => m.id), <String>['1', '2', '3']);
    });

    test('messages still on their way stay last, in the order they were written', () {
      final ChatMessage a = ChatMessage(id: 'pending-1', senderId: _me, text: 'a', at: _noon, status: MessageStatus.sending);
      final ChatMessage b = ChatMessage(id: 'pending-2', senderId: _me, text: 'b', at: _noon, status: MessageStatus.failed);
      final List<ChatMessage> merged = mergeMessages(<ChatMessage>[a, _saved(5, _covy, 'five'), b], <ChatMessage>[_saved(4, _covy, 'four')]);
      expect(merged.map((ChatMessage m) => m.id), <String>['4', '5', 'pending-1', 'pending-2']);
    });

    test("the list's stand-in line gives way as soon as a saved message is held", () {
      final ChatMessage line = ChatMessage(id: previewMessageId, senderId: _covy, text: 'hi', at: _noon);
      expect(mergeMessages(<ChatMessage>[line], const <ChatMessage>[]).single.id, previewMessageId);
      expect(mergeMessages(<ChatMessage>[line], <ChatMessage>[_saved(9, _covy, 'hi')]).single.id, '9');
    });

    test('catch-up asks from the newest id Serverpod gave, ignoring the app\'s own ids', () {
      expect(lastServerMessageId(const <ChatMessage>[]), isNull);
      expect(
        lastServerMessageId(<ChatMessage>[
          _saved(9, _covy, 'nine'),
          _saved(12, _me, 'twelve'),
          ChatMessage(id: 'pending-3', senderId: _me, text: 'x', at: _noon, status: MessageStatus.sending),
        ]),
        '12',
      );
    });
  });

  group('sending', () {
    test('a message shows as Sending at once, then as sent with the id and time Serverpod gave it', () async {
      final _FakeChat fake = _FakeChat()..gate = Completer<void>();
      final ProviderContainer c = await _container(fake);
      _hold(c, <ChatMessage>[_saved(1, _covy, 'Is it still there?')]);

      final SendAttempt attempt = c.read(_writesProvider).sendIn('7', '  Yes!  ');
      expect(_messages(c).last.status, MessageStatus.sending);
      expect(_messages(c).last.text, 'Yes!');
      expect(isServerMessageId(_messages(c).last.id), isFalse);

      fake.gate!.complete();
      expect(await attempt.outcome, isA<Succeeded>());
      expect(_messages(c).map((ChatMessage m) => m.id), <String>['1', '100']);
      expect(_messages(c).last.status, MessageStatus.sent);
      expect(fake.requestIds.single, isNotEmpty);
    });

    test('one that does not get through stays as Not sent; Try again sends the SAME request id, saving it once', () async {
      final _FakeChat fake = _FakeChat()..nextSend = const Failed(FailureReason.noConnection);
      final ProviderContainer c = await _container(fake);
      _hold(c, const <ChatMessage>[]);

      final SendAttempt first = c.read(_writesProvider).sendIn('7', 'Hello');
      expect(await first.outcome, isA<Failed>());
      expect(_messages(c).single.status, MessageStatus.failed);
      expect(_messages(c).single.failure, FailureReason.noConnection);
      expect(_messages(c).single.text, 'Hello', reason: 'the words are kept');

      final SendAttempt again = c.read(_writesProvider).retry('7', first.messageId!);
      expect(await again.outcome, isA<Succeeded>());
      expect(fake.requestIds, hasLength(2));
      expect(fake.requestIds[1], fake.requestIds[0]);
      expect(fake.saved['7'], hasLength(1));
      expect(_messages(c).single.status, MessageStatus.sent);
    });

    test('Try again with the words changed is a different message, so it gets a new request id', () async {
      final _FakeChat fake = _FakeChat()..nextSend = const Failed(FailureReason.serviceDown);
      final ProviderContainer c = await _container(fake);
      _hold(c, const <ChatMessage>[]);
      final SendAttempt first = c.read(_writesProvider).sendIn('7', 'Hello');
      await first.outcome;
      await c.read(_writesProvider).retry('7', first.messageId!, text: 'Hello there').outcome;
      expect(fake.requestIds[1], isNot(fake.requestIds[0]));
      expect(_messages(c).single.text, 'Hello there');
    });

    test('a message LCM refuses leaves the chat, and the answer says why', () async {
      final _FakeChat fake = _FakeChat()..nextSend = const NotAllowed('Finish setting up your profile to do this.');
      final ProviderContainer c = await _container(fake);
      _hold(c, <ChatMessage>[_saved(1, _covy, 'Hi')]);
      final Outcome outcome = await c.read(_writesProvider).sendIn('7', 'Hello').outcome;
      expect((outcome as NotAllowed).reason, 'Finish setting up your profile to do this.');
      expect(_messages(c).map((ChatMessage m) => m.id), <String>['1']);
    });

    test('an empty or over-long message is refused before anything is sent', () async {
      final _FakeChat fake = _FakeChat();
      final ProviderContainer c = await _container(fake);
      _hold(c, const <ChatMessage>[]);
      expect(await c.read(_writesProvider).sendIn('7', '   ').outcome, isA<Invalid>());
      final Outcome long = await c.read(_writesProvider).sendIn('7', 'x' * (messageMaxLength + 1)).outcome;
      expect((long as Invalid).problems[messageTextField], contains('2,000'));
      expect(fake.requestIds, isEmpty);
      expect(_messages(c), isEmpty);
    });

    test('the first message to a seller starts the conversation, which then has the id Serverpod gave it', () async {
      final _FakeChat fake = _FakeChat();
      final ProviderContainer c = await _container(fake);
      final SendAttempt attempt =
          c.read(_writesProvider).send(peerId: _covy, peerName: 'covy', subject: _lamp, text: 'Is it still there?');
      expect(isProvisionalConversation(attempt.conversationId!), isTrue);

      final Outcome outcome = await attempt.outcome;
      expect((outcome as Succeeded).id, '7');
      final List<Conversation> mine = c.read(messagesStoreProvider);
      expect(mine.single.id, '7');
      expect(mine.single.messages.single.id, '100');
      expect(mine.single.peerName, 'covy');
    });

    test('a first message that failed is sent again as the same start, and messaging yourself is refused', () async {
      final _FakeChat fake = _FakeChat()..nextSend = const Failed(FailureReason.filtered);
      final ProviderContainer c = await _container(fake);
      final ServerMessagesWrites writes = c.read(_writesProvider);
      final SendAttempt first = writes.send(peerId: _covy, peerName: 'covy', subject: _lamp, text: 'Hi');
      expect(await first.outcome, isA<Failed>());
      expect(await writes.retry(first.conversationId!, first.messageId!).outcome, isA<Succeeded>());
      expect(fake.requestIds[1], fake.requestIds[0]);
      expect(c.read(messagesStoreProvider).single.id, '7');

      expect(await writes.send(peerId: _me, peerName: 'me', subject: _lamp, text: 'Hi').outcome, isA<NotAllowed>());
    });
  });

  group('the live stream', () {
    test('opening a conversation fetches its history, and a message that arrives twice is kept once', () async {
      final _FakeChat fake = _FakeChat()..saved['7'] = <ChatMessage>[_saved(1, _covy, 'one'), _saved(2, _me, 'two')];
      final ProviderContainer c = await _container(fake);
      _hold(c, const <ChatMessage>[]);
      c.read(messagesStoreProvider.notifier).viewing = '7';

      c.read(serverChatProvider).open('7');
      await _settle();
      expect(_messages(c).map((ChatMessage m) => m.id), <String>['1', '2']);
      expect(fake.askedAfter, <String?>[null]);

      final ChatMessage three = _saved(3, _covy, 'three');
      fake.streamOf('7')
        ..add(three)
        ..add(three);
      fake.all.add((conversationId: '7', message: three));
      await _settle();
      expect(_messages(c).map((ChatMessage m) => m.id), <String>['1', '2', '3']);
      // On screen, so it is read as it arrives, and Serverpod is told how far.
      expect(c.read(messagesStoreProvider.notifier).copyOf(_me, '7')!.unread, 0);
      expect(fake.readUpTo.last, '3');
    });

    test('a conversation the app holds only one saved message of still fetches its whole history when opened', () async {
      // A follow-up sent from the listing, or a message that arrived while the student was on Home: the app
      // holds message 5 of a conversation whose earlier messages it never fetched.
      final _FakeChat fake = _FakeChat()
        ..saved['7'] = <ChatMessage>[_saved(3, _covy, 'three'), _saved(4, _me, 'four'), _saved(5, _me, 'five')];
      final ProviderContainer c = await _container(fake);
      _hold(c, <ChatMessage>[_saved(5, _me, 'five')]);
      c.read(messagesStoreProvider.notifier).viewing = '7';

      c.read(serverChatProvider).open('7');
      await _settle();
      // The first fetch asks for the newest page, not "after 5", so nothing before 5 is skipped.
      expect(fake.askedAfter, <String?>[null]);
      expect(_messages(c).map((ChatMessage m) => m.id), <String>['3', '4', '5']);
    });

    test("the student's own message arriving on the stream while its send is on its way shows once", () async {
      final _FakeChat fake = _FakeChat()..gate = Completer<void>();
      final ProviderContainer c = await _container(fake);
      _hold(c, const <ChatMessage>[]);
      c.read(serverChatProvider).open('7');
      await _settle();

      final SendAttempt attempt = c.read(_writesProvider).sendIn('7', 'Hello');
      // The stream delivers it before the send's own answer comes back.
      fake.streamOf('7').add(_saved(100, _me, 'Hello'));
      await _settle();
      expect(_messages(c), hasLength(1), reason: 'still just the Sending… message');

      fake.gate!.complete();
      await attempt.outcome;
      await _settle();
      expect(_messages(c).map((ChatMessage m) => m.id), <String>['100']);
      expect(_messages(c).single.status, MessageStatus.sent);
    });

    testWidgets('a dropped stream says Reconnecting, reconnects, and fetches what was missed', (WidgetTester tester) async {
      final _FakeChat fake = _FakeChat()..saved['7'] = <ChatMessage>[_saved(1, _covy, 'one')];
      final ProviderContainer c = await tester.runAsync(() => _container(fake)) as ProviderContainer;
      c.listen(chatLinkTroublesProvider, (_, _) {});
      _hold(c, const <ChatMessage>[]);
      c.read(serverChatProvider).open('7');
      await tester.pump();
      expect(_messages(c).map((ChatMessage m) => m.id), <String>['1']);
      expect(c.read(chatLinkTroublesProvider), isEmpty);

      // The connection drops; two messages are saved while it is down.
      fake.streamOf('7').addError(StateError('socket closed'));
      fake.saved['7']!.addAll(<ChatMessage>[_saved(2, _covy, 'two'), _saved(3, _covy, 'three')]);
      await tester.pump();
      expect(c.read(chatLinkTroublesProvider), <String, LiveTrouble>{'7': LiveTrouble.reconnecting});
      expect(_messages(c), hasLength(1));

      // After the first wait it connects again and asks for everything newer than the last message it holds.
      await tester.pump(reconnectWaits.first);
      await tester.pump();
      expect(fake.streams['7'], hasLength(2), reason: 'a new stream was opened');
      expect(fake.askedAfter.last, '1');
      expect(_messages(c).map((ChatMessage m) => m.id), <String>['1', '2', '3']);
      expect(c.read(chatLinkTroublesProvider), isEmpty);

      c.read(serverChatProvider).close('7');
      await tester.pump();
    });

    testWidgets('a history fetch that fails counts as a drop, and the wait before the next try grows', (WidgetTester tester) async {
      final _FakeChat fake = _FakeChat()..messagesFail = true;
      final ProviderContainer c = await tester.runAsync(() => _container(fake)) as ProviderContainer;
      c.listen(chatLinkTroublesProvider, (_, _) {});
      _hold(c, const <ChatMessage>[]);
      c.read(serverChatProvider).open('7');
      await tester.pump();
      expect(c.read(chatLinkTroublesProvider), <String, LiveTrouble>{'7': LiveTrouble.reconnecting});

      await tester.pump(reconnectWaits[0]);
      await tester.pump();
      expect(fake.streams['7'], hasLength(2));
      await tester.pump(reconnectWaits[0]);
      await tester.pump();
      expect(fake.streams['7'], hasLength(2), reason: 'the second wait is longer than the first');

      fake.messagesFail = false;
      await tester.pump(reconnectWaits[1]);
      await tester.pump();
      expect(c.read(chatLinkTroublesProvider), isEmpty);

      c.read(serverChatProvider).close('7');
      await tester.pump();
    });
  });

  group('Chat Archives', () {
    ChatSummary summary({int unread = 2, bool pinned = false, String? text = 'Is it still there?'}) => ChatSummary(
          id: '7',
          peerId: _covy,
          peerName: 'covy',
          subject: _lamp,
          lastAt: _noon,
          lastText: text,
          lastSenderId: _covy,
          unread: unread,
          pinned: pinned,
        );

    test('the list fills the store: who, about what, the newest line and the unread count', () async {
      final _FakeChat fake = _FakeChat()..list = <ChatSummary>[summary(pinned: true)];
      final ProviderContainer c = await _container(fake);
      expect(await c.read(serverChatProvider).refreshList(), isTrue);
      final Conversation copy = c.read(messagesStoreProvider).single;
      expect(copy.peerName, 'covy');
      expect(copy.subject, _lamp);
      expect(copy.unread, 2);
      expect(copy.pinned, isTrue);
      expect(copy.latest!.text, 'Is it still there?');
      expect(copy.latest!.id, previewMessageId);
      expect(c.read(chatArchiveProvider).pinned.single.id, '7');
    });

    test('fetched messages are kept by a later list fetch, and a conversation no longer listed leaves', () async {
      final _FakeChat fake = _FakeChat()..list = <ChatSummary>[summary(unread: 0)];
      final ProviderContainer c = await _container(fake);
      _hold(c, <ChatMessage>[_saved(1, _covy, 'Is it still there?')]);
      await c.read(serverChatProvider).refreshList();
      expect(_messages(c).map((ChatMessage m) => m.id), <String>['1'], reason: 'the real message, not a stand-in line');

      fake.list = <ChatSummary>[];
      await c.read(serverChatProvider).refreshList();
      expect(c.read(messagesStoreProvider), isEmpty);
    });

    test('a list fetch that does not get through leaves what is held alone', () async {
      final _FakeChat fake = _FakeChat()..list = null;
      final ProviderContainer c = await _container(fake);
      _hold(c, <ChatMessage>[_saved(1, _covy, 'Hi')]);
      expect(await c.read(serverChatProvider).refreshList(), isFalse);
      expect(_messages(c), hasLength(1));
    });

    test('pin and delete change the store only once Serverpod said yes', () async {
      final _FakeChat fake = _FakeChat();
      final ProviderContainer c = await _container(fake);
      _hold(c, <ChatMessage>[_saved(1, _covy, 'Hi')]);
      expect(await c.read(_writesProvider).pin('7'), isA<Succeeded>());
      expect(c.read(messagesStoreProvider).single.pinned, isTrue);
      expect(await c.read(_writesProvider).delete('7'), isA<Succeeded>());
      expect(c.read(messagesStoreProvider), isEmpty);
      expect(await c.read(_writesProvider).delete('7'), isA<NotAllowed>());
    });
  });
}
