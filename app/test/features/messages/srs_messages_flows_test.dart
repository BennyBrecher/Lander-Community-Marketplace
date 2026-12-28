// Widget tests for SRS slice 4, driven the way a student would on the phone: "Message seller" on an item and
// Message on a service's flyer (SRS 3.5) with the sheet's "Sending…", "Message sent" and "Open chat"; the simulated
// reply arriving as a calm banner with counts on the Chats tab and the bell (SRS 3.5, 6.1); the conversation page
// with what it is about at the top and the newest message at the bottom (SRS 4.1.3); Chat Archives with its pinned
// group, swipe and hold to pin and unpin (SRS 3.5); delete asking twice and leaving the other student's copy (SRS
// 3.5); a failed send that keeps its words and is tried again (SRS 4.1.3, 4.4, 6.2); the Settings switch that stops
// a kind's banner and count; and the bell's list.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/businesses/presentation/business_flyer.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:lcm/features/listings/presentation/listing_detail_screen.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/demo_peers.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/presentation/conversation_screen.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/presentation/notification_banner.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';

import '../../support/pump_app.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import '../../support/practice_sales.dart';

ProviderContainer _c(WidgetTester tester) => containerOf(tester);

Future<void> _tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Opens [address] over whatever is showing, the way a tap would.
Future<void> _open(WidgetTester tester, String address) async {
  GoRouter.of(tester.element(find.byType(HomeScreen))).push(address);
  await tester.pumpAndSettle();
}

/// Lets LCM answer a message that was just sent (the demo's short trip to the server).
Future<void> _accepted(WidgetTester tester) async {
  await tester.pump(messageSendLatency);
  await tester.pumpAndSettle();
}

/// Writes [text] in the open message sheet and presses Send, then waits for LCM's answer.
Future<void> _sendInSheet(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('message-box')), text);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('message-send')));
  await tester.pump();
}

/// Sends [text] straight through the store, as if typed on another page, and waits for LCM to accept it.
Future<String> _sendDirect(
  WidgetTester tester, {
  required String peerId,
  required String peerName,
  required ChatSubject subject,
  required String text,
}) async {
  final SendAttempt attempt =
      _c(tester).read(messagesWritesProvider).send(peerId: peerId, peerName: peerName, subject: subject, text: text);
  await _accepted(tester);
  return attempt.conversationId!;
}

/// The count drawn on [of] (a tab or the bell), or null when there is none.
String? _countOn(Finder of) {
  for (final String text in <String>['1', '2', '3', '9+']) {
    if (find.descendant(of: of, matching: find.text(text)).evaluate().isNotEmpty) return text;
  }
  return null;
}

const ChatSubject _lamp = ChatSubject(
  kind: ChatSubjectKind.item,
  id: 'p2',
  title: 'Desk lamp with USB charging port',
  route: '/listing/p2',
);
const ChatSubject _monitor =
    ChatSubject(kind: ChatSubjectKind.item, id: 'e2', title: 'Monitor', route: '/listing/e2');

void main() {
  testOnPhone('the tracer bullet on screen: Message seller -> "Sending…" -> "Message sent" -> the simulated reply 3 s '
      'later as a banner, a count on Chats and on the bell -> tap the banner -> the conversation, newest at the '
      'bottom, and the counts go', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    await _open(tester, RoutePaths.listing('p2'));
    await _tapKey(tester, 'detail-message');
    await _sendInSheet(tester, 'Is the lamp still available?');
    // Not sent until LCM accepts it (SRS 4.4): the button says so and is not pressable.
    expect(find.text('Sending…'), findsOneWidget);
    expect(tester.widget<MainButton>(find.byKey(const Key('message-send'))).onPressed, isNull);
    await _accepted(tester);
    expect(find.text('Message sent'), findsOneWidget);
    expect(find.text('It is in your Chat Archives, and Moshe Kaplowitz has been told.'), findsOneWidget);
    await _tapKey(tester, 'sheet-done');
    // Stored, and the seller told (SRS 6.1).
    final List<Conversation> moshes = <Conversation>[
      for (final Conversation c in _c(tester).read(messagesStoreProvider))
        if (c.ownerId == 's1') c,
    ];
    expect(moshes.single.messages.single.text, 'Is the lamp still available?');
    expect(_c(tester).read(notificationsStoreProvider).where((n) => n.recipientId == 's1'), hasLength(1));
    // Back to Home before Moshe answers.
    await _tapKey(tester, 'page-back');
    expect(find.byKey(const Key('notification-banner')), findsNothing);
    expect(_countOn(tab('Chats')), isNull);

    // Moshe is simulated: his answer comes 3 seconds after LCM accepted the question, as a calm banner.
    await tester.pump(simulatedReplyDelay);
    await tester.pumpAndSettle();
    final Finder banner = find.byKey(const Key('notification-banner'));
    expect(banner, findsOneWidget);
    expect(find.descendant(of: banner, matching: find.text('Moshe Kaplowitz')), findsOneWidget);
    expect(find.descendant(of: banner, matching: find.text(simulatedReplyOne)), findsOneWidget);
    // It sits under the header row, so the header's buttons stay reachable.
    expect(tester.getRect(banner).top, greaterThan(tester.getRect(find.byKey(const Key('shell-settings'))).bottom));
    expect(_countOn(tab('Chats')), '1');
    expect(_countOn(find.byKey(const Key('shell-notifications'))), '1');
    expect(find.bySemanticsLabel('Chats, 1 unread'), findsOneWidget);

    // Tap the banner: the conversation opens, says what it is about, and has the reply BELOW the question.
    await _tapKey(tester, 'notification-banner');
    expect(find.byType(ConversationScreen), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('chat-subject')), matching: find.text('Item · ${_lamp.title}')),
      findsOneWidget,
    );
    final double question = tester.getRect(find.text('Is the lamp still available?')).top;
    final double answer = tester.getRect(find.text(simulatedReplyOne)).top;
    expect(answer, greaterThan(question), reason: 'newest at the bottom (SRS 4.1.3)');
    // The calm "simulated" line is said once, at the top of the chat, not on every bubble.
    expect(find.byKey(const Key('chat-simulated-note')), findsOneWidget);
    // Read now: both counts are gone.
    await _tapKey(tester, 'page-back');
    expect(_countOn(tab('Chats')), isNull);
    expect(_countOn(find.byKey(const Key('shell-notifications'))), isNull);
  });

  testOnPhone('the banner leaves by itself after five seconds', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    _c(tester).read(notificationsStoreProvider.notifier).bookmarked(
          ownerId: demoStudentId,
          actorId: 's2',
          actorName: 'Dov Brenner',
          what: 'listing',
          title: 'Something',
          route: RoutePaths.listing('e8'),
        );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('notification-banner')), findsOneWidget);
    await tester.pump(bannerStay - const Duration(milliseconds: 100));
    expect(find.byKey(const Key('notification-banner')), findsOneWidget, reason: 'never gone in under 4 seconds');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('notification-banner')), findsNothing);
    // Still counted on the bell until it is read.
    expect(_countOn(find.byKey(const Key('shell-notifications'))), '1');
  });

  testOnPhone('Open chat goes from the sheet to the conversation; its chip opens the item it is about', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    _c(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    await _open(tester, RoutePaths.listing('p2'));
    await _tapKey(tester, 'detail-message');
    await _sendInSheet(tester, 'Hi!');
    await _accepted(tester);
    await _tapKey(tester, 'sheet-open-chat');
    expect(find.byType(ConversationScreen), findsOneWidget);
    expect(find.text('Hi!'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    // With replies off, the line at the top says so.
    expect(find.textContaining('Their answers are switched off in Settings'), findsOneWidget);
    await _tapKey(tester, 'chat-subject');
    expect(find.byType(ListingDetailScreen), findsWidgets);
  });

  testOnPhone('Message on a service\'s flyer starts a conversation about that service; its chip opens the flyer', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    _c(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    await _open(tester, RoutePaths.service('b01'));
    await _tapKey(tester, 'flyer-message-button');
    expect(find.text('Service · Fade Street'), findsOneWidget);
    await _sendInSheet(tester, 'Any slots Thursday night?');
    await _accepted(tester);
    await _tapKey(tester, 'sheet-open-chat');
    expect(find.byKey(const Key('chat-subject')), findsOneWidget);
    expect(find.text('Service · Fade Street'), findsOneWidget);
    expect(find.text('Ari Tennenbaum'), findsWidgets); // the title pill
    await _tapKey(tester, 'chat-subject');
    expect(find.byType(BusinessFlyer), findsOneWidget);
  });

  testOnPhone('Chat Archives: newest first; swipe left to Pin moves a chat into the PINNED group on top; Unpin puts it '
      'back in its date slot; holding a row offers the same choice', (WidgetTester tester) async {
    DateTime now = appTestNow;
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats], clock: () => now);
    _c(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    final String older =
        await _sendDirect(tester, peerId: 's1', peerName: 'Moshe Kaplowitz', subject: _lamp, text: 'Older');
    now = appTestNow.add(const Duration(minutes: 5));
    final String newer =
        await _sendDirect(tester, peerId: 's2', peerName: 'Dov Brenner', subject: _monitor, text: 'Newer');
    await tester.tap(tab('Chats'));
    await tester.pumpAndSettle();
    expect(titlePill('Chat Archives'), findsOneWidget);
    double top(String id) => tester.getRect(find.byKey(Key('chat-row-$id'))).top;
    expect(top(newer), lessThan(top(older)), reason: 'ordered by most recent message');
    expect(find.byKey(const Key('chats-pinned')), findsNothing);
    expect(find.text('You: Older'), findsOneWidget);

    // Swipe the older one left: Pin and Delete show behind it.
    await tester.drag(find.byKey(Key('chat-row-$older')), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.byKey(Key('chat-pin-$older')), findsOneWidget);
    expect(find.byKey(Key('chat-delete-$older')), findsOneWidget);
    await _tapKey(tester, 'chat-pin-$older');
    expect(find.byKey(const Key('chats-pinned')), findsOneWidget);
    expect(find.text('PINNED'), findsOneWidget);
    expect(top(older), lessThan(top(newer)), reason: 'the pinned group sits above the rest');

    // Unpin with the same swipe: back below the newer one, where its date puts it.
    await tester.drag(find.byKey(Key('chat-row-$older')), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await _tapKey(tester, 'chat-unpin-$older');
    expect(find.byKey(const Key('chats-pinned')), findsNothing);
    expect(top(newer), lessThan(top(older)));

    // "Selecting": holding a row opens the choices; Pin to the top works from there too.
    await tester.longPress(find.byKey(Key('chat-row-$newer')));
    await tester.pumpAndSettle();
    expect(find.text('Chat with Dov Brenner'), findsOneWidget);
    await _tapKey(tester, 'chat-choice-pin');
    expect(_c(tester).read(chatArchiveProvider).pinned.single.id, newer);
  });

  testOnPhone('Delete asks twice, then the chat leaves YOUR archive only: the seller keeps their copy', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    _c(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    final String id =
        await _sendDirect(tester, peerId: 's1', peerName: 'Moshe Kaplowitz', subject: _lamp, text: 'Still there?');
    await tester.tap(tab('Chats'));
    await tester.pumpAndSettle();

    // First time: "Keep it" on the second question keeps it.
    await tester.drag(find.byKey(Key('chat-row-$id')), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await _tapKey(tester, 'chat-delete-$id');
    expect(find.text('Delete this conversation?'), findsOneWidget);
    await _tapKey(tester, 'chat-delete-confirm');
    expect(find.text('Delete for good?'), findsOneWidget);
    await _tapKey(tester, 'chat-delete-final-cancel');
    expect(find.byKey(Key('chat-row-$id')), findsOneWidget);

    // Second time, confirmed both times: gone from the archive.
    await tester.drag(find.byKey(Key('chat-row-$id')), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await _tapKey(tester, 'chat-delete-$id');
    await _tapKey(tester, 'chat-delete-confirm');
    await _tapKey(tester, 'chat-delete-final');
    expect(find.byKey(Key('chat-row-$id')), findsNothing);
    expect(find.byKey(const Key('chats-empty')), findsOneWidget);
    // Moshe still has his.
    final Conversation? his = _c(tester).read(messagesStoreProvider.notifier).copyOf('s1', id);
    expect(his!.messages.single.text, 'Still there?');
  });

  testOnPhone('with no connection a message in a conversation fails, keeps its words and says why; Try again sends it', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    _c(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    final String id =
        await _sendDirect(tester, peerId: 's1', peerName: 'Moshe Kaplowitz', subject: _lamp, text: 'First');
    await _open(tester, RoutePaths.chat(id));
    _c(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
    await tester.enterText(find.byKey(const Key('chat-box')), 'Can you do \$10?');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pump();
    expect(find.text('Sending…'), findsOneWidget);
    await _accepted(tester);
    final ChatMessage failed = _c(tester).read(conversationProvider(id))!.latest!;
    expect(failed.status, MessageStatus.failed);
    // The words are kept, in the chat, with the reason and a way to try again.
    expect(find.text('Can you do \$10?'), findsOneWidget);
    expect(
      find.text("Not sent: LCM can't reach its server from this network. Your entries are kept. Try again."),
      findsOneWidget,
    );
    expect(find.byKey(Key('chat-retry-${failed.id}')), findsOneWidget);
    expect(find.text('Sent'), findsNothing);

    _c(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
    await tester.tap(find.byKey(Key('chat-retry-${failed.id}')));
    await tester.pump();
    expect(find.text('Sending…'), findsOneWidget);
    await _accepted(tester);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.byKey(Key('chat-retry-${failed.id}')), findsNothing);
    expect(_c(tester).read(conversationProvider(id))!.messages, hasLength(2));
  });

  testOnPhone('behind a network filter the message sheet says so, keeps the words, and Try again sends it once', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    _c(tester).read(simulatedStudentsProvider.notifier).set(on: false);
    _c(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
    await _open(tester, RoutePaths.listing('p2'));
    await _tapKey(tester, 'detail-message');
    await _sendInSheet(tester, 'Hello');
    await _accepted(tester);
    expect(
      find.text('Not sent: this network appears to block LCM. Try another network, such as mobile data.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget, reason: 'the words stay in the box');
    _c(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
    await tester.tap(find.byKey(const Key('message-send')));
    await tester.pump();
    await _accepted(tester);
    expect(find.text('Message sent'), findsOneWidget);
    expect(_c(tester).read(chatArchiveProvider).all.single.messages, hasLength(1));
  });

  testOnPhone('Messages switched off in Settings: the reply comes with no banner and no count, but the bell\'s list '
      'keeps it', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    _c(tester).read(notificationSwitchProvider(NotificationKind.messages).notifier).set(on: false);
    await _sendDirect(tester, peerId: 's1', peerName: 'Moshe Kaplowitz', subject: _lamp, text: 'Hi');
    await tester.pump(simulatedReplyDelay);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('notification-banner')), findsNothing);
    expect(_countOn(tab('Chats')), isNull);
    expect(_countOn(find.byKey(const Key('shell-notifications'))), isNull);
    await _tapKey(tester, 'shell-notifications');
    expect(titlePill('Notifications'), findsOneWidget);
    expect(find.text('Moshe Kaplowitz'), findsOneWidget);
    expect(find.text(simulatedReplyOne), findsOneWidget);
  });

  testOnPhone('the bell\'s list: a bookmark on your listing shows as new; tapping it opens the listing and reads it; '
      'Mark all as read clears the rest', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
    final NotificationsStore store = _c(tester).read(notificationsStoreProvider.notifier);
    // Two simulated students bookmark Yoni's listings (e8 and e9 are his).
    store.bookmarked(
      ownerId: demoStudentId,
      actorId: 's2',
      actorName: 'Dov Brenner',
      what: 'listing',
      title: 'Yoni\'s e8',
      route: RoutePaths.listing('e8'),
    );
    store.bookmarked(
      ownerId: demoStudentId,
      actorId: 's3',
      actorName: 'Shmuel Tessler',
      what: 'listing',
      title: 'Yoni\'s e9',
      route: RoutePaths.listing('e9'),
    );
    await tester.pumpAndSettle();
    // The newest arrived as the banner.
    expect(
      find.descendant(
        of: find.byKey(const Key('notification-banner')),
        matching: find.text('Shmuel Tessler bookmarked your listing'),
      ),
      findsOneWidget,
    );
    expect(_countOn(find.byKey(const Key('shell-notifications'))), '2');
    expect(find.bySemanticsLabel('Notifications, 2 new'), findsOneWidget);
    // Let the banner leave first, so it covers none of the list.
    await tester.pump(bannerStay);
    await tester.pumpAndSettle();
    await _tapKey(tester, 'shell-notifications');
    expect(find.textContaining('New · '), findsNWidgets(2));
    // Yoni's first new one (the store starts with the made-up notifications: the demo business owner's, and Yoni's
    // read one that staff removed his rating).
    final String first = store.state
        .firstWhere((AppNotification n) => n.recipientId == demoStudentId && !n.id.startsWith('note-demo-'))
        .id;
    await _tapKey(tester, 'notification-$first');
    expect(find.byType(ListingDetailScreen), findsOneWidget);
    await _tapKey(tester, 'page-back');
    expect(find.textContaining('New · '), findsOneWidget);
    await _tapKey(tester, 'notifications-read-all');
    expect(find.textContaining('New · '), findsNothing);
    expect(find.byKey(const Key('notifications-read-all')), findsNothing);
    await _tapKey(tester, 'page-back');
    expect(_countOn(find.byKey(const Key('shell-notifications'))), isNull);
  });
}

/// The simulated seller's first answer about an item.
final String simulatedReplyOne = simulatedReply(ChatSubjectKind.item, 0);
