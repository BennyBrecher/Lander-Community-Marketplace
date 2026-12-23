// A service's page keeps whether the student may rate it up to date (a reviewer's find in the practice copy,
// 2026-12-15): "To rate it, message the owner first" used to stay after the student messaged the owner from the page
// and got an answer, until the page was closed and opened again. Now the page reads its ratings again when a chat
// about a service starts or is answered (serviceRatingsChangedProvider), so coming back to it shows "Rate this
// service". The server build's side of the same signal is in test_server/services_test.dart.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/business_chat.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/service_ratings_providers.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Future<void> tapOnPaper(WidgetTester tester, String key) async {
  await tester.ensureVisible(keyed(key));
  await tester.pumpAndSettle();
  await tester.tap(keyed(key));
  await tester.pumpAndSettle();
}

/// The student's copy of a chat with the owner of [service] about it, holding [messages].
Conversation chatAbout(Business service, List<ChatMessage> messages) => Conversation(
      id: 'chat-refresh',
      ownerId: demoStudentId,
      peerId: service.ownerId,
      peerName: service.ownerName,
      subject: serviceChatSubject(service),
      startedAt: dashNow,
      messages: messages,
    );

void main() {
  testOnPhone('after the student messages the owner and is answered, the open page offers "Rate this service"', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoStudentId, clock: () => dashNow);
    await openAddress(tester, RoutePaths.service('b20'));
    await tapOnPaper(tester, 'flyer-ratings-fold');
    expect(keyed('flyer-rate-chat-first'), findsOneWidget);
    expect(keyed('flyer-rate'), findsNothing);

    final ProviderContainer c = containerOf(tester);
    final Business calc = c.read(businessByIdProvider('b20'))!;
    final Object? before = c.read(serviceRatingsChangedProvider);
    final ChatMessage asked = ChatMessage(id: 'm1', senderId: demoStudentId, text: 'Free Sunday?', at: dashNow);
    final ChatMessage answered = ChatMessage(id: 'm2', senderId: calc.ownerId, text: 'Yes, 3 pm.', at: dashNow);

    // The student wrote; the owner has not answered yet: still "message the owner first".
    c.read(messagesStoreProvider.notifier).put(chatAbout(calc, <ChatMessage>[asked]));
    await tester.pumpAndSettle();
    expect(c.read(serviceRatingsChangedProvider), isNot(before), reason: 'a chat about a service started');
    expect(keyed('flyer-rate-chat-first'), findsOneWidget);

    // The owner answers while the chat is open over the page: coming back, the page offers to rate.
    c.read(messagesStoreProvider.notifier).put(chatAbout(calc, <ChatMessage>[asked, answered]));
    await tester.pumpAndSettle();
    expect(keyed('flyer-rate-chat-first'), findsNothing);
    expect(keyed('flyer-rate'), findsOneWidget);
  });

  test('the signal changes only for the student\'s own chats about services, and when someone new writes', () {
    const ChatSubject lamp = ChatSubject(kind: ChatSubjectKind.item, id: 'l1', title: 'Lamp', route: '/listing/l1');
    final ChatMessage one = ChatMessage(id: 'a', senderId: demoStudentId, text: 'Hi', at: dashNow);
    final ChatMessage two = ChatMessage(id: 'b', senderId: demoStudentId, text: 'Still free?', at: dashNow);
    String progress(List<Conversation> all) {
      final ProviderContainer c = ProviderContainer(
        overrides: <Override>[
          messagesStoreProvider.overrideWith(() => _Held(all)),
          signedInStudentIdProvider.overrideWithValue(demoStudentId),
        ],
      );
      addTearDown(c.dispose);
      return c.read(serviceChatProgressProvider);
    }

    const Business service = Business(
      id: 'b20',
      name: 'Calc Clinic',
      category: BusinessCategory.tutoring,
      ownerId: 'owner-b20',
      ownerName: 'A tutor',
      tenantId: 'lander',
      description: '',
      priceNote: '',
      hours: '',
      area: '',
      vouchCount: 0,
    );
    final Conversation item = Conversation(
      id: 'c1',
      ownerId: demoStudentId,
      peerId: 's1',
      peerName: 'A seller',
      subject: lamp,
      startedAt: dashNow,
      messages: <ChatMessage>[one],
    );
    expect(progress(<Conversation>[item]), '', reason: 'a chat about a listing is not about a service');
    expect(progress(<Conversation>[chatAbout(service, <ChatMessage>[one])]), 'b20:1');
    expect(progress(<Conversation>[chatAbout(service, <ChatMessage>[one, two])]), 'b20:1', reason: 'nobody new');
  });
}

/// A messages store that starts with [_start].
class _Held extends MessagesStore {
  _Held(this._start);

  final List<Conversation> _start;

  @override
  List<Conversation> build() => _start;
}
