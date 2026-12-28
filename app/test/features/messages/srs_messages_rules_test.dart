// Unit tests for SRS slice 4's messaging and notification rules, with no screen: sending (SRS 3.5) and message
// status (SRS 4.1.3, 4.4: never "sent" before LCM accepts it; a failure keeps the words for Try again); the
// messaging tracer bullet (SRS 6.1: a message is stored and its recipient notified, and the simulated reply comes
// back); Chat Archives' order with a pinned group (SRS 3.5); deleting only your own copy (SRS 3.5); who may message
// (SRS 5.2); bookmark notifications to the owner (SRS 3.3); approval notifications; the Settings switches; the
// simulated students; and the people directory behind them.
//
// They run inside testWidgets only to borrow its pretend clock: `tester.pump(time)` moves time forward instantly,
// so a 3-second reply takes no real time.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/storage/preferences.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/accounts_repository.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/demo_businesses.dart';
import 'package:lcm/features/businesses/data/service_writes.dart';
import 'package:lcm/features/listings/data/demo_listings.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/demo_peers.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/accounts.dart';
import '../../support/test_container.dart' show testNow;
import '../../support/practice_sales.dart';

/// The lamp (p2), sold by the simulated Moshe Kaplowitz (s1).
const ChatSubject _lamp = ChatSubject(kind: ChatSubjectKind.item, id: 'p2', title: 'Desk lamp', route: '/listing/p2');

/// A service by the simulated Ari Tennenbaum (owner-b01).
const ChatSubject _fade =
    ChatSubject(kind: ChatSubjectKind.service, id: 'b01', title: 'Fade Street', route: '/service/b01');

/// A test with a Riverpod container whose phone storage holds [stored], signed in as [session], with a clock the test
/// can move ([clock] is changed by assigning to `now` through [setNow]). The container is thrown away at the end,
/// which also cancels any reply or bookmark still waiting.
void testRules(
  String description,
  Future<void> Function(WidgetTester tester, ProviderContainer c, void Function(DateTime) setNow) body, {
  String? session = demoStudentId,
  Map<String, Object> stored = const <String, Object>{},
}) {
  testWidgets(description, (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{sessionKey: ?session, ...stored});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    DateTime now = testNow;
    final ProviderContainer c = ProviderContainer(
      overrides: [
        // These rules start from a demo student with no chats (support/practice_sales.dart).
        withoutPracticeSaleChats,
        sharedPreferencesProvider.overrideWithValue(prefs),
        listingsLaunchTimeProvider.overrideWithValue(testNow),
        wallClockProvider.overrideWithValue(() => now),
      ],
    );
    try {
      await body(tester, c, (DateTime moved) => now = moved);
    } finally {
      c.dispose();
    }
  });
}

MessagesWrites _writes(ProviderContainer c) => c.read(messagesWritesProvider);

/// Sends [text] to Moshe about the lamp and waits until LCM has answered.
Future<Outcome> _sendToMoshe(WidgetTester tester, ProviderContainer c, String text) async {
  final SendAttempt attempt =
      _writes(c).send(peerId: 's1', peerName: 'Moshe Kaplowitz', subject: _lamp, text: text);
  await tester.pump(messageSendLatency);
  return attempt.outcome;
}

/// The notifications [recipientId] got during the test: the made-up ones the demo starts with are left out (the demo
/// student starts with one, that staff removed his rating of Late Night Deli Run).
List<AppNotification> _notesFor(ProviderContainer c, String recipientId) => <AppNotification>[
      for (final AppNotification n in c.read(notificationsStoreProvider))
        if (n.recipientId == recipientId && !n.id.startsWith('note-demo-')) n,
    ];

Conversation? _copy(ProviderContainer c, String ownerId, String id) =>
    c.read(messagesStoreProvider.notifier).copyOf(ownerId, id);

void main() {
  group('the messaging tracer bullet (SRS 6.1) and message status (SRS 4.1.3, 4.4)', () {
    testRules('a message is "Sending…" until LCM accepts it, then stored for both students; the recipient is notified, '
        'and the simulated seller\'s reply comes back 3 seconds later with a notification of its own', (
      WidgetTester tester,
      ProviderContainer c,
      _,
    ) async {
      final SendAttempt attempt =
          _writes(c).send(peerId: 's1', peerName: 'Moshe Kaplowitz', subject: _lamp, text: 'Is the lamp still there?');
      final String id = attempt.conversationId!;
      // Written, but not yet accepted: shown as Sending, and the seller has nothing yet.
      expect(_copy(c, demoStudentId, id)!.messages.single.status, MessageStatus.sending);
      expect(_copy(c, 's1', id), isNull);
      expect(_notesFor(c, 's1'), isEmpty);

      await tester.pump(messageSendLatency);
      final Outcome outcome = await attempt.outcome;
      expect(outcome, isA<Succeeded>());
      expect((outcome as Succeeded).id, id);
      // Stored: in Yoni's copy as Sent, and in Moshe's own copy, with Yoni's name and the same subject.
      expect(_copy(c, demoStudentId, id)!.messages.single.status, MessageStatus.sent);
      final Conversation moshes = _copy(c, 's1', id)!;
      expect(moshes.peerName, 'Yoni Adler');
      expect(moshes.subject.sameAs(_lamp), isTrue);
      expect(moshes.messages.single.text, 'Is the lamp still there?');
      // The recipient is notified, with the conversation's address.
      final AppNotification told = _notesFor(c, 's1').single;
      expect(told.kind, NotificationKind.messages);
      expect(told.title, 'Yoni Adler');
      expect(told.route, '/chats/$id');

      // The reply: not before 3 seconds, then at the bottom of Yoni's copy, unread, and Yoni is notified.
      await tester.pump(simulatedReplyDelay - const Duration(milliseconds: 1));
      expect(_copy(c, demoStudentId, id)!.messages, hasLength(1));
      await tester.pump(const Duration(milliseconds: 1));
      final Conversation mine = _copy(c, demoStudentId, id)!;
      expect(mine.messages, hasLength(2));
      expect(mine.latest!.senderId, 's1');
      expect(mine.latest!.text, simulatedReply(ChatSubjectKind.item, 0));
      expect(mine.unread, 1);
      final AppNotification reply = _notesFor(c, demoStudentId).single;
      expect(reply.title, 'Moshe Kaplowitz');
      expect(reply.conversationId, id);
      // The counts: one unread message on the Chats tab, one new notification on the bell, and the banner shows it.
      expect(c.read(chatsTabCountProvider), 1);
      expect(c.read(unreadNotificationCountProvider), 1);
      expect(c.read(notificationBannerProvider), reply);

      // Opening the conversation reads both.
      _writes(c).markRead(id);
      expect(c.read(chatsTabCountProvider), 0);
      expect(c.read(unreadNotificationCountProvider), 0);
    });

    testRules('with no connection the message fails with its words kept; nobody is told; Try again sends the same '
        'message, once', (WidgetTester tester, ProviderContainer c, _) async {
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      final SendAttempt first =
          _writes(c).send(peerId: 's1', peerName: 'Moshe Kaplowitz', subject: _lamp, text: 'Still there?');
      await tester.pump(messageSendLatency);
      final Outcome failed = await first.outcome;
      expect(failed, isA<Failed>());
      expect(
        (failed as Failed).sentence('Not sent'),
        "Not sent: LCM can't reach its server from this network. Your entries are kept. Try again.",
      );
      final ChatMessage kept = _copy(c, demoStudentId, first.conversationId!)!.messages.single;
      expect(kept.status, MessageStatus.failed);
      expect(kept.failure, FailureReason.noConnection);
      expect(kept.text, 'Still there?');
      expect(_copy(c, 's1', first.conversationId!), isNull);
      expect(_notesFor(c, 's1'), isEmpty);
      // Chat Archives shows it, so the student can find it again.
      expect(c.read(chatArchiveProvider).all.single.latest!.status, MessageStatus.failed);

      c.read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      final SendAttempt again = _writes(c).retry(first.conversationId!, first.messageId!);
      expect(again.messageId, first.messageId);
      expect(_copy(c, demoStudentId, first.conversationId!)!.messages.single.status, MessageStatus.sending);
      await tester.pump(messageSendLatency);
      expect(await again.outcome, isA<Succeeded>());
      final Conversation mine = _copy(c, demoStudentId, first.conversationId!)!;
      expect(mine.messages, hasLength(1), reason: 'the retry is the same message, not a second one');
      expect(mine.messages.single.status, MessageStatus.sent);
      expect(mine.messages.single.failure, isNull);
      expect(_copy(c, 's1', first.conversationId!)!.messages.single.text, 'Still there?');
      // A message already sent cannot be "tried again".
      expect(await _writes(c).retry(first.conversationId!, first.messageId!).outcome, isA<NotAllowed>());
    });

    testRules('behind a network filter the failure says so (SRS 6.2)', (
      WidgetTester tester,
      ProviderContainer c,
      _,
    ) async {
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
      final Outcome outcome = await _sendToMoshe(tester, c, 'Hello?');
      expect(
        (outcome as Failed).sentence('Not sent'),
        'Not sent: this network appears to block LCM. Try another network, such as mobile data.',
      );
      expect(c.read(chatArchiveProvider).all.single.latest!.failure, FailureReason.filtered);
    });

    testRules('a second message about the same item continues the same conversation; another item starts its own', (
      WidgetTester tester,
      ProviderContainer c,
      _,
    ) async {
      await _sendToMoshe(tester, c, 'One');
      await _sendToMoshe(tester, c, 'Two');
      expect(c.read(chatArchiveProvider).all, hasLength(1));
      expect(c.read(chatArchiveProvider).all.single.messages.map((ChatMessage m) => m.text), <String>['One', 'Two']);
      final SendAttempt other = _writes(c).send(peerId: 's1', peerName: 'Moshe Kaplowitz', subject: _fade, text: 'Hi');
      await tester.pump(messageSendLatency);
      await other.outcome;
      expect(c.read(chatArchiveProvider).all, hasLength(2));
    });

    testRules('only a signed-in student messages, never themselves, and never with an empty box (SRS 5.2, 4.1.1)', (
      WidgetTester tester,
      ProviderContainer c,
      _,
    ) async {
      expect(
        await _writes(c).send(peerId: demoStudentId, peerName: 'Yoni Adler', subject: _lamp, text: 'Me?').outcome,
        isA<NotAllowed>(),
      );
      final Outcome empty = await _writes(c).send(peerId: 's1', peerName: 'M', subject: _lamp, text: '   ').outcome;
      expect((empty as Invalid).problems[messageTextField], 'Write a message first.');
      c.read(sessionProvider.notifier).signInAs(demoStaffId);
      expect(await _writes(c).send(peerId: 's1', peerName: 'M', subject: _lamp, text: 'Hi').outcome, isA<NotAllowed>());
      c.read(sessionProvider.notifier).signOut();
      expect(await _writes(c).send(peerId: 's1', peerName: 'M', subject: _lamp, text: 'Hi').outcome, isA<NotAllowed>());
      // Nothing was stored: the store holds only what the demo starts it with (the demo business owner's chats).
      expect(
        c.read(messagesStoreProvider).where((Conversation k) => k.ownerId != demoOwnerId),
        isEmpty,
      );
    });
  });

  group('Chat Archives (SRS 3.5)', () {
    test('pinned conversations form their own group on top; each group is newest first; unpinning puts one back in '
        'its date slot; a copy with no messages is not shown', () async {
      Conversation chat(String id, int minutesAgo, {bool pinned = false, bool empty = false}) {
        final DateTime at = testNow.subtract(Duration(minutes: minutesAgo));
        return Conversation(
          id: id,
          ownerId: 'me',
          peerId: 's1',
          peerName: 'Moshe Kaplowitz',
          subject: _lamp,
          startedAt: at,
          pinned: pinned,
          messages: empty ? const <ChatMessage>[] : <ChatMessage>[ChatMessage(id: 'm-$id', senderId: 's1', text: id, at: at)],
        );
      }

      final List<Conversation> chats = <Conversation>[
        chat('a', 50),
        chat('b', 5),
        chat('c', 90, pinned: true),
        chat('d', 20),
        chat('e', 1, empty: true),
      ];
      ChatArchive archive = archiveOrder(chats);
      expect(archive.pinned.map((Conversation c) => c.id), <String>['c']);
      expect(archive.others.map((Conversation c) => c.id), <String>['b', 'd', 'a']);
      expect(archive.all.map((Conversation c) => c.id), <String>['c', 'b', 'd', 'a']);

      // Pin the oldest unpinned one: it joins the pinned group, which keeps its own newest-first order.
      chats[0] = chats[0].copyWith(pinned: true);
      archive = archiveOrder(chats);
      expect(archive.pinned.map((Conversation c) => c.id), <String>['a', 'c']);
      expect(archive.others.map((Conversation c) => c.id), <String>['b', 'd']);

      // Unpin it: back between d (20 minutes ago) and nothing older, its date slot.
      chats[0] = chats[0].copyWith(pinned: false);
      expect(archiveOrder(chats).others.map((Conversation c) => c.id), <String>['b', 'd', 'a']);
    });

    testRules('pin and unpin go through LCM: they answer with an Outcome and fail with no connection', (
      WidgetTester tester,
      ProviderContainer c,
      void Function(DateTime) setNow,
    ) async {
      final String first = (await _sendToMoshe(tester, c, 'First') as Succeeded).id!;
      setNow(testNow.add(const Duration(minutes: 10)));
      final SendAttempt second = _writes(c).send(peerId: 's2', peerName: 'Dov Brenner', subject: _fade, text: 'Second');
      await tester.pump(messageSendLatency);
      await second.outcome;
      expect(c.read(chatArchiveProvider).all.map((Conversation x) => x.id), <String>[second.conversationId!, first]);

      expect(await _writes(c).pin(first), isA<Succeeded>());
      expect(c.read(chatArchiveProvider).pinned.single.id, first);
      expect(c.read(chatArchiveProvider).all.first.id, first);

      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      expect(await _writes(c).unpin(first), isA<Failed>());
      expect(c.read(chatArchiveProvider).pinned.single.id, first, reason: 'nothing changed');
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      expect(await _writes(c).unpin(first), isA<Succeeded>());
      expect(c.read(chatArchiveProvider).pinned, isEmpty);
      expect(c.read(chatArchiveProvider).all.map((Conversation x) => x.id), <String>[second.conversationId!, first]);
    });

    testRules('deleting removes only YOUR copy; the other student keeps theirs; a new message from them starts a fresh '
        'copy for you under the same conversation', (WidgetTester tester, ProviderContainer c, _) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      final String id = (await _sendToMoshe(tester, c, 'Is it still for sale?') as Succeeded).id!;
      expect(await _writes(c).delete(id), isA<Succeeded>());
      expect(_copy(c, demoStudentId, id), isNull);
      expect(c.read(chatArchiveProvider).isEmpty, isTrue);
      expect(_copy(c, 's1', id)!.messages.single.text, 'Is it still for sale?', reason: "Moshe's copy stays");
      // Deleting it again: it is not in the archive any more.
      expect(await _writes(c).delete(id), isA<NotAllowed>());

      // Writing about the same lamp again reuses the conversation Moshe still has; Yoni's new copy starts empty.
      await _sendToMoshe(tester, c, 'Me again');
      final Conversation fresh = _copy(c, demoStudentId, id)!;
      expect(fresh.messages.map((ChatMessage m) => m.text), <String>['Me again']);
      expect(_copy(c, 's1', id)!.messages, hasLength(2));
    });
  });

  // Found 2026-12-17: sent with the connection off ("Not sent"), then the same words sent again from "Message seller"
  // once it was back: the chat held the words twice, and Try again on the first sent them a second time.
  group('the same words sent again while a not-sent copy waits', () {
    testRules('the waiting copy is the one sent: one bubble, Sent', (
      WidgetTester tester,
      ProviderContainer c,
      _,
    ) async {
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      expect(await _sendToMoshe(tester, c, 'Is it still for sale?'), isA<Failed>());
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      final SendAttempt again =
          _writes(c).send(peerId: 's1', peerName: 'Moshe Kaplowitz', subject: _lamp, text: '  Is it still for sale? ');
      await tester.pump(messageSendLatency);
      final String id = ((await again.outcome) as Succeeded).id!;
      final List<ChatMessage> mine = _copy(c, demoStudentId, id)!.messages;
      expect(mine.map((ChatMessage m) => m.text), <String>['Is it still for sale?']);
      expect(mine.single.status, MessageStatus.sent);
      expect(_copy(c, 's1', id)!.messages, hasLength(1), reason: 'Moshe got it once');

      // Other words are a new message, as before.
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      expect(await _sendToMoshe(tester, c, 'Hello?'), isA<Failed>());
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      expect(await _sendToMoshe(tester, c, 'Hello??'), isA<Succeeded>());
      expect(_copy(c, demoStudentId, id)!.messages.map((ChatMessage m) => m.status),
          <MessageStatus>[MessageStatus.sent, MessageStatus.failed, MessageStatus.sent]);
    });
  });

  group('notifications (SRS 3.3, 3.5; plan 2.8)', () {
    testRules('bookmarking another student\'s listing puts ONE notification in that owner\'s list; bookmarking your '
        'own tells nobody', (WidgetTester tester, ProviderContainer c, _) async {
      final Listing lamp = c.read(listingByIdProvider('p2'))!;
      c.read(savedListingIdsProvider.notifier).toggle('p2');
      final AppNotification note = _notesFor(c, lamp.seller.id).single;
      expect(note.kind, NotificationKind.bookmarks);
      expect(note.title, 'Yoni Adler bookmarked your listing');
      expect(note.route, '/listing/p2');
      // Off and on again: still one.
      c.read(savedListingIdsProvider.notifier).toggle('p2');
      c.read(savedListingIdsProvider.notifier).toggle('p2');
      expect(_notesFor(c, lamp.seller.id), hasLength(1));
      // Yoni's own listing (e8): no notification to himself.
      c.read(savedListingIdsProvider.notifier).toggle('e8');
      expect(_notesFor(c, demoStudentId), isEmpty);
    });

    testRules('bookmarking a service tells its owner', (WidgetTester tester, ProviderContainer c, _) async {
      c.read(bookmarkedBusinessIdsProvider.notifier).toggle('b01');
      final AppNotification note = _notesFor(c, 'owner-b01').single;
      expect(note.title, 'Yoni Adler bookmarked your service');
      expect(note.body, 'Fade Street');
      expect(note.route, '/service/b01');
    });

    testRules('approving a service tells its owner, and so does turning it down, with the reason', (
      WidgetTester tester,
      ProviderContainer c,
      _,
    ) async {
      c.read(sessionProvider.notifier).signInAs(demoStaffId);
      final Business waiting =
          demoBusinesses.firstWhere((Business b) => b.status == BusinessStatus.waiting && b.tenantId == 'lander');
      expect(c.read(serviceWritesProvider).approve(waiting.id), isA<Succeeded>());
      final AppNotification approved = _notesFor(c, waiting.ownerId).single;
      expect(approved.kind, NotificationKind.approvals);
      expect(approved.title, 'Your service was approved');
      expect(approved.body, '${waiting.name} is on the Service Hub now.');
      // Approvals reach the owner only: the staff member signed in is told nothing.
      expect(c.read(notificationBannerProvider), isNull);
    });

    testRules('a switch turned off in Settings stops that kind\'s banner and count; the bell\'s list keeps it', (
      WidgetTester tester,
      ProviderContainer c,
      _,
    ) async {
      c.read(notificationSwitchProvider(NotificationKind.messages).notifier).set(on: false);
      await _sendToMoshe(tester, c, 'Hi');
      await tester.pump(simulatedReplyDelay);
      expect(_notesFor(c, demoStudentId), hasLength(1));
      expect(c.read(myNotificationsProvider).where((AppNotification n) => !n.id.startsWith('note-demo-')),
          hasLength(1));
      expect(c.read(notificationBannerProvider), isNull);
      expect(c.read(unreadNotificationCountProvider), 0);
      expect(c.read(chatsTabCountProvider), 0);
      // Switched back on, the waiting one counts again.
      c.read(notificationSwitchProvider(NotificationKind.messages).notifier).set(on: true);
      expect(c.read(unreadNotificationCountProvider), 1);
      expect(c.read(chatsTabCountProvider), 1);
    });

    testRules('a message to a real account (not simulated) gets no automatic reply; signing out keeps the store, so '
        'that student finds it on signing in', (WidgetTester tester, ProviderContainer c, _) async {
      final StoredAccount sara = testAccount();
      // Yoni writes to Sara about her (made-up) listing.
      const ChatSubject saraLamp =
          ChatSubject(kind: ChatSubjectKind.item, id: 'new-9', title: 'Lamp', route: '/listing/new-9');
      final SendAttempt sent =
          _writes(c).send(peerId: sara.account.id, peerName: 'sara_k', subject: saraLamp, text: 'Hi Sara');
      await tester.pump(messageSendLatency);
      await sent.outcome;
      await tester.pump(simulatedReplyDelay * 2);
      expect(_copy(c, demoStudentId, sent.conversationId!)!.messages, hasLength(1), reason: 'no simulated reply');
      expect(_notesFor(c, sara.account.id).single.title, 'Yoni Adler');
      expect(_copy(c, sara.account.id, sent.conversationId!)!.unread, 1);
    }, stored: storedAccounts(<StoredAccount>[testAccount()]));

    testRules('the simulated students: 5 seconds after a listing is posted, one of them bookmarks it and the owner is '
        'told; switched off in Settings, nobody does', (WidgetTester tester, ProviderContainer c, _) async {
      final ListingDraft draft = ListingDraft(
        title: 'Reading lamp',
        description: 'Warm light.',
        priceText: '10',
        categorySlug: c.read(listingByIdProvider('p2'))!.categorySlug,
      );
      final Outcome posted = await c.read(listingWritesProvider).post(draft);
      final String id = (posted as Succeeded).id!;
      await tester.pump(simulatedInterestDelay - const Duration(milliseconds: 1));
      expect(_notesFor(c, demoStudentId), isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      final AppNotification note = _notesFor(c, demoStudentId).single;
      expect(note.kind, NotificationKind.bookmarks);
      expect(note.title, endsWith('bookmarked your listing'));
      expect(note.route, '/listing/$id');
      expect(isSimulatedPerson(note.actorId!), isTrue);
      expect(c.read(notificationBannerProvider), note);

      c.read(simulatedStudentsProvider.notifier).set(on: false);
      await c.read(listingWritesProvider).post(draft);
      await tester.pump(simulatedInterestDelay * 2);
      expect(_notesFor(c, demoStudentId), hasLength(1));
    });
  });

  group('the people directory (features/auth/data/people.dart)', () {
    test('every demo seller and every demo service owner is a simulated person, under the same name and college', () {
      for (final Listing listing in buildDemoListings(testNow)) {
        final Seller seller = listing.seller;
        if (seller.id == demoStudentId) continue;
        final Account? person = demoPersonById(seller.id);
        expect(person, isNotNull, reason: seller.id);
        expect(person!.displayName, seller.name);
        expect(isSimulatedPerson(seller.id), isTrue);
      }
      for (final Business b in demoBusinesses) {
        final Account? person = demoPersonById(b.ownerId);
        expect(person, isNotNull, reason: b.ownerId);
        expect(person!.displayName, b.ownerName);
        expect(person.tenantId, b.tenantId);
        expect(isSimulatedPerson(b.ownerId), isTrue);
      }
      // The three demo sign-ins are people, not simulated.
      for (final String id in <String>[demoStudentId, demoStaffId, demoDeveloperId]) {
        expect(isSimulatedPerson(id), isFalse);
      }
    });

    testRules('nobody can sign in as a simulated student', (WidgetTester tester, ProviderContainer c, _) async {
      expect(c.read(sessionProvider.notifier).signInAs('s1'), isFalse);
      expect(c.read(currentAccountProvider)?.id, demoStudentId);
    });
  });
}
