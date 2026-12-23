// "Did it sell?" in the practice copy lists the second way a buyer and a seller meet (2026-12-20): a student asked
// on the Bounty Board, the seller's listing answers the request, and the seller messaged them from the request. The
// made-up case: Avi Lerner asked for a "White bookshelf", the demo student answered from the request, both wrote, and
// the demo student's bookshelf is up, so taking it down lists Avi beside the two students who asked about the shelf
// itself. Each student once; a request the listing does not answer does not count; picking Avi asks him to rate.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/data/listing_sales.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';

import '../support/pump_app.dart';

Future<List<String>> candidateIds(ProviderContainer c) async =>
    <String>[for (final SaleCandidate s in (await c.read(listingSalesApiProvider).candidates(demoShelfListingId)).candidates) s.studentId];

/// A chat of the demo student's with [peerId] about [subject], both writing, the last line [ago] before noon.
Conversation chatWith(String id, String peerId, ChatSubject subject, Duration ago) => Conversation(
      id: id,
      ownerId: demoStudentId,
      peerId: peerId,
      peerName: demoPersonById(peerId)!.displayName,
      subject: subject,
      startedAt: appTestNow.subtract(ago + const Duration(hours: 1)),
      messages: <ChatMessage>[
        ChatMessage(id: '$id-1', senderId: demoStudentId, text: 'Hi', at: appTestNow.subtract(ago + const Duration(hours: 1))),
        ChatMessage(id: '$id-2', senderId: peerId, text: 'Hello', at: appTestNow.subtract(ago)),
      ],
    );

ChatSubject requestSubject(String id, String title, String requesterId) => ChatSubject(
      kind: ChatSubjectKind.lookingFor,
      id: id,
      title: title,
      route: RoutePaths.bounty(id),
      ownerId: requesterId,
    );

void main() {
  testOnPhone('the bookshelf lists Avi, who met the seller through his request, with the two who asked about it', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    final ProviderContainer c = containerOf(tester);
    final List<String> ids = await candidateIds(c);
    expect(ids.toSet(), <String>{...demoShelfAskerIds, demoShelfRequesterId});
    expect(ids.length, 3, reason: 'each student once');
  });

  testOnPhone('a student who came both ways is listed once', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    final ProviderContainer c = containerOf(tester);
    // Avi also wrote about the bookshelf itself.
    c.read(messagesStoreProvider.notifier).put(
          chatWith(
            'chat-both',
            demoShelfRequesterId,
            ChatSubject(
              kind: ChatSubjectKind.item,
              id: demoShelfListingId,
              title: demoShelfListingTitle,
              route: RoutePaths.listing(demoShelfListingId),
            ),
            const Duration(hours: 3),
          ),
        );
    final List<String> ids = await candidateIds(c);
    expect(ids.where((String id) => id == demoShelfRequesterId), hasLength(1));
    expect(ids.length, 3);
  });

  testOnPhone('a request the listing does not answer, or a chat the requester never wrote in, does not count', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    final ProviderContainer c = containerOf(tester);
    final MessagesStore store = c.read(messagesStoreProvider.notifier);
    // Shmuel's hat box request: the bookshelf does not answer it.
    store.put(chatWith('chat-hat', 's3', requestSubject('lf-2', 'Hat box for a black hat', 's3'), const Duration(hours: 2)));
    // A chat through a request where the other student is not the one who asked.
    store.put(chatWith('chat-other', 's10', requestSubject(demoShelfRequestId, demoShelfRequestTitle, 's5'),
        const Duration(hours: 2)));
    final List<String> ids = await candidateIds(c);
    expect(ids, isNot(contains('s3')));
    expect(ids, isNot(contains('s10')));
  });

  testOnPhone('picking Avi saves the sale and asks him to rate, in the chat where they met', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    final ProviderContainer c = containerOf(tester);
    // Taken down first, as "Did it sell?" asks after the listing comes down.
    expect(await c.read(listingWritesProvider).remove(demoShelfListingId), isA<Succeeded>());
    await tester.pump();
    final Outcome saved = await c.read(listingSalesApiProvider).setSale(
          demoShelfListingId,
          SaleOutcome.soldToStudent,
          buyerId: demoShelfRequesterId,
        );
    expect(saved, isA<Succeeded>());
    final List<AppNotification> asks = <AppNotification>[
      for (final AppNotification n in c.read(notificationsStoreProvider))
        if (n.recipientId == demoShelfRequesterId && n.route.contains(demoShelfRequestChatId)) n,
    ];
    expect(asks, hasLength(1));
    expect(asks.single.route, RoutePaths.chatRateSeller(demoShelfRequestChatId, demoShelfListingId));
  });
}
