// The one opener every "Message" button uses (features/messages/presentation/message_someone.dart,
// showMessageSheetTo) can start the box with words, call the other student by what they are when it has no name for
// them, and say when a message got through. "Message seller" on a row of "Is it already on LCM?"
// (features/bounties/presentation/message_suggestion.dart) used to carry a copy of the opener's Send and "Try again"
// wiring, because the opener took no words; it now hands over to the opener, and holds no wiring of its own.
//
// What the copy did, the opener now does: the words are in the box; changed words are what is sent; after a failure
// "Try again" sends the same message again, so one conversation holds one message; the sheet says "the seller"
// while the new chat is named "Seller". (The row's own flow, from the request form to the chat, is in
// bounties/looking_for_matches_test.dart and test_server/looking_for_matches_test.dart, unchanged.)
import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/presentation/message_someone.dart';

import '../../support/practice_sales.dart';
import '../../support/pump_app.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Presses Send on the message sheet and waits for the practice copy's pretend server to answer.
Future<void> _send(WidgetTester tester) async {
  await tester.tap(_keyed('message-send'));
  await tester.pump(messageSendLatency);
  await tester.pumpAndSettle();
}

String _inTheBox(WidgetTester tester) => tester
    .widget<EditableText>(find.descendant(of: _keyed('message-box'), matching: find.byType(EditableText)))
    .controller
    .text;

/// A listing of a made-up seller's, as the subject of a conversation.
const ChatSubject _lamp =
    ChatSubject(kind: ChatSubjectKind.item, id: 'p2', title: 'Desk lamp with USB charging port', route: '/listing/p2');

/// The demo student's conversations about [_lamp].
List<Conversation> _chats(WidgetTester tester) => <Conversation>[
      for (final Conversation c in containerOf(tester).read(chatArchiveProvider).all)
        if (c.subject.id == _lamp.id) c,
    ];

void main() {
  testOnPhone('the box starts with the words given, and what is in the box when Send is pressed is what is sent', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    int sent = 0;
    unawaited(
      showMessageSheetTo(
        tester.element(find.byType(HomeScreen)),
        peerId: 's1',
        peerName: 'Moshe Kaplowitz',
        subject: _lamp,
        startingText: 'Hi, I am looking for: a desk lamp.',
        onSent: () => sent += 1,
      ),
    );
    await tester.pumpAndSettle();
    expect(_inTheBox(tester), 'Hi, I am looking for: a desk lamp.');
    expect(find.text('Message Moshe Kaplowitz'), findsOneWidget);

    await tester.enterText(
      find.descendant(of: _keyed('message-box'), matching: find.byType(EditableText)),
      'Hi, I am looking for: a desk lamp. Is yours still there?',
    );
    await tester.pumpAndSettle();
    // No connection: nothing is said to have been sent, the words stay, and the button offers to try again.
    containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
    await _send(tester);
    expect(
      tester.widget<ErrorLine>(_keyed('message-problem')).message,
      contains("LCM can't reach its server from this network"),
    );
    expect(sent, 0);
    expect(_inTheBox(tester), 'Hi, I am looking for: a desk lamp. Is yours still there?');

    // "Try again" sends the same message again: one conversation, one message, the words as they were in the box.
    containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
    await _send(tester);
    expect(find.text('Message sent'), findsOneWidget);
    expect(sent, 1);
    final List<Conversation> chats = _chats(tester);
    expect(chats, hasLength(1));
    expect(chats.single.peerName, 'Moshe Kaplowitz');
    final List<String> mine = <String>[
      for (final ChatMessage m in chats.single.messages)
        if (m.senderId == demoStudentId) m.text,
    ];
    expect(mine, <String>['Hi, I am looking for: a desk lamp. Is yours still there?']);
  });

  testOnPhone('with no name for the other student the sheet says what they are; the new chat is still named', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    unawaited(
      showMessageSheetTo(
        tester.element(find.byType(HomeScreen)),
        peerId: 's1',
        peerName: 'Seller',
        addressedAs: 'the seller',
        subject: _lamp,
        startingText: 'Hi, I am looking for: a desk lamp.',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Message the seller'), findsOneWidget);
    expect(tester.widget<Text>(_keyed('message-about')).data, 'Item · Desk lamp with USB charging port');
    // The practice copy's line about who answers names them the same way.
    expect(tester.widget<Text>(_keyed('message-note')).data, contains('the seller'));
    await _send(tester);
    expect(_chats(tester).single.peerName, 'Seller');
  });

  testOnPhone('without starting words the box is empty, as it always was', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    containerOf(tester).read(appRouterProvider).push(RoutePaths.listing('p2'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(_keyed('detail-message'));
    await tester.pumpAndSettle();
    await tester.tap(_keyed('detail-message'));
    await tester.pumpAndSettle();
    expect(_inTheBox(tester), '');
  });

  test('the suggestion\'s file holds no send or retry wiring of its own', () {
    final String source = File('lib/features/bounties/presentation/message_suggestion.dart').readAsStringSync();
    expect(source, contains('showMessageSheetTo('));
    for (final String copied in <String>['messagesWritesProvider', '.retry(', 'SendAttempt', 'showMessageSheet(']) {
      expect(source, isNot(contains(copied)), reason: 'the copy of message_someone.dart\'s wiring: $copied');
    }
  });
}
