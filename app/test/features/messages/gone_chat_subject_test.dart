// A chat whose subject is gone for good says what is gone (export F, spec 4.8): the words are written once, in the
// messages feature both builds share, and the practice copy's pages draw them as the server build's do, on a phone
// and in a laptop's window. (The server build marks a subject gone when the server sends no title for it:
// test_server/gone_chat_test.dart.)
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/presentation/message_someone.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

ChatSubject subject(ChatSubjectKind kind, {bool gone = false, String? label}) => ChatSubject(
      kind: kind,
      id: 'x1',
      title: 'Desk lamp',
      route: '/nowhere/x1',
      label: label,
      gone: gone,
    );

/// Puts a chat of the signed-in demo student's about a listing that is gone into the phone's memory.
void putGoneChat(WidgetTester tester) {
  containerOf(tester).read(messagesStoreProvider.notifier).put(
        Conversation(
          id: 'chat-gone',
          ownerId: demoStudentId,
          peerId: 'peer-1',
          peerName: 'Dov Brenner',
          subject: subject(ChatSubjectKind.item, gone: true),
          startedAt: appTestNow,
          // The newest words in the archive, so its row is at the top of the list.
          messages: <ChatMessage>[
            ChatMessage(id: 'm-gone-1', senderId: 'peer-1', text: 'Is it still there?', at: appTestNow),
          ],
        ),
      );
}

String? said(WidgetTester tester, String key) {
  final Finder holder = find.byKey(Key(key), skipOffstage: false);
  return tester.widget<Text>(find.descendant(of: holder, matching: find.byType(Text), matchRoot: true).first).data;
}

void main() {
  test('FA 4.8: each kind of subject that is gone, in the spec\'s words', () {
    expect(subjectLine(subject(ChatSubjectKind.item, gone: true)), 'Item no longer available');
    expect(subjectLine(subject(ChatSubjectKind.service, gone: true)), 'Service no longer available');
    expect(subjectLine(subject(ChatSubjectKind.lookingFor, gone: true)), 'Post no longer available');
    expect(subjectLine(subject(ChatSubjectKind.other, gone: true, label: 'Meal')), 'Meal no longer available');
    // A subject with no word of its own still says something true.
    expect(subjectLine(subject(ChatSubjectKind.other, gone: true)), 'No longer available');
  });

  test('a subject that is still there reads as before: its kind, a dot and its name', () {
    expect(subjectLine(subject(ChatSubjectKind.item)), 'Item · Desk lamp');
    expect(subjectLine(subject(ChatSubjectKind.lookingFor)), 'Looking For · Desk lamp');
    expect(subjectLine(subject(ChatSubjectKind.other, label: 'Meal')), 'Meal · Desk lamp');
    expect(subject(ChatSubjectKind.item).gone, isFalse);
    expect(subject(ChatSubjectKind.item) == subject(ChatSubjectKind.item, gone: true), isFalse);
  });

  testOnPhone('FA 4.8, phone: the row in Chat Archives and the open chat\'s chip say what is gone', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    putGoneChat(tester);
    await tester.tap(tab('Chats'));
    await tester.pumpAndSettle();
    expect(said(tester, 'chat-subject-chat-gone'), 'Item no longer available');
    await openAddress(tester, RoutePaths.chat('chat-gone'));
    expect(said(tester, 'chat-subject'), 'Item no longer available');
    expect(tester.takeException(), isNull);
  });

  testWidgets('FA 4.8, laptop: the list pane and the open chat\'s link say what is gone', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    await useWindow(tester, const Size(1280, 800));
    putGoneChat(tester);
    await openAddress(tester, RoutePaths.chat('chat-gone'));
    expect(said(tester, 'chat-subject-chat-gone'), 'Item no longer available');
    expect(said(tester, 'chat-subject'), 'Item no longer available');
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
