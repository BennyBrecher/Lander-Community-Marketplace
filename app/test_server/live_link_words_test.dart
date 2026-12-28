// What the two pages with a live link say while it is down (export F, spec 4.6), in the SERVER build, on a phone and
// in a laptop's window: "Reconnecting…" at first, and after three failed reconnects, while ordinary calls get through,
// that this network blocks live updates. It goes when the link returns. A link LCM refuses because the student's
// sign-in ran out is not the network's doing, and never says so. The rule itself is in
// test/core/backend/live_link_test.dart. Run with the command in README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart';
import '../test/support/pump_app.dart';
import 'auction_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The app on sara's chat with covy.
Future<void> _openChat(WidgetTester tester, FakeChat chat, {required bool laptop}) async {
  await pumpApp(
    tester,
    now: noon,
    overrides: <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(FakeListings()),
      chatApiProvider.overrideWithValue(chat),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
    ],
  );
  if (laptop) await useWindow(tester, laptopWindow);
  await openAddress(tester, RoutePaths.chat('7'));
}

/// The chat's line about its link, or null when there is none.
String? _chatLine(WidgetTester tester) => _keyed('chat-reconnecting').evaluate().isEmpty
    ? null
    : tester.widget<Text>(find.descendant(of: _keyed('chat-reconnecting'), matching: find.byType(Text))).data;

/// sara's one chat, with covy about a lamp.
FakeChat _chat() => FakeChat()
  ..list = <ChatSummary>[
    ChatSummary(
      id: '7',
      peerId: '31',
      peerName: 'covy',
      subject: const ChatSubject(kind: ChatSubjectKind.item, id: '40', title: 'Desk lamp', route: '/listing/40'),
      lastAt: noon,
      lastText: 'Still have it?',
      lastSenderId: '12',
      unread: 0,
      pinned: false,
    ),
  ]
  ..saved['7'] = <ChatMessage>[ChatMessage(id: '1', senderId: '12', text: 'Still have it?', at: noon)];

void main() {
  for (final bool laptop in <bool>[false, true]) {
    final String where = laptop ? 'laptop' : 'phone';
    final void Function(String, Future<void> Function(WidgetTester)) testHere = laptop ? testOnDesktop : testOnPhone;

    testHere('FA 4.6: a chat whose link keeps failing says that live updates are unavailable here, $where', (
      WidgetTester tester,
    ) async {
      final FakeChat chat = _chat();
      await _openChat(tester, chat, laptop: laptop);
      String? line() => _chatLine(tester);
      Future<void> drop() async {
        chat.streams['7']!.last.addError(StateError('blocked'));
        await tester.pump();
        await tester.pump();
      }

      expect(line(), isNull);
      for (int i = 0; i < 3; i++) {
        await drop();
        expect(
          line(),
          'Reconnecting… New messages show as soon as the connection is back.',
          reason: 'failure ${i + 1}',
        );
        await tester.pump(reconnectWaits[i]);
        await tester.pump();
      }
      await drop();
      expect(line(), 'Live updates are unavailable on this network. Reload to see new\u00A0messages.');
      // A message on the stream proves the link is back.
      await tester.pump(reconnectWaits.last);
      await tester.pump();
      chat.streams['7']!.last.add(ChatMessage(id: '2', senderId: '31', text: 'Yes', at: noon));
      await tester.pump();
      await tester.pump();
      expect(line(), isNull);
      expect(find.text('Yes'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testHere('FA 4.6: an auction whose link keeps failing says so too, $where', (WidgetTester tester) async {
      final AuctionApp app = await startAuctionApp(tester, deskAuction(), laptop: laptop);
      app.auctions.onRead = deskAuction;
      await app.openDesk();
      for (int i = 0; i < 3; i++) {
        app.auctions.drop();
        await app.pass(Duration.zero);
        expect(app.words('detail-auction-reconnecting'), 'Reconnecting…', reason: 'failure ${i + 1}');
        await app.pass(reconnectWaits[i]);
      }
      app.auctions.drop();
      await app.pass(Duration.zero);
      expect(
        app.words('detail-auction-reconnecting'),
        'Live updates are unavailable on this network. Reload to see new\u00A0bids.',
      );
      await app.pass(reconnectWaits.last);
      app.auctions.send(deskAuction(bid: 30, count: 2));
      await app.pass(Duration.zero);
      expect(_keyed('detail-auction-reconnecting'), findsNothing);
      expect(app.words('detail-next-bid'), '2 bids · next bid at least \$40');
      expect(tester.takeException(), isNull);
    });

    testHere('CM6: a chat whose link is refused for a run-out sign-in keeps saying "Reconnecting…", $where', (
      WidgetTester tester,
    ) async {
      final FakeChat chat = _chat();
      await _openChat(tester, chat, laptop: laptop);
      // The drop, then five reconnects LCM answers with "sign in again", while the history still gets through.
      for (int i = 0; i < 6; i++) {
        chat.streams['7']!.last.addError(i == 0 ? StateError('dropped') : api.ServerpodClientUnauthorized());
        await tester.pump();
        await tester.pump();
        expect(
          _chatLine(tester),
          'Reconnecting… New messages show as soon as the connection is back.',
          reason: 'failure ${i + 1}',
        );
        await tester.pump(reconnectWaits.last);
        await tester.pump();
      }
      expect(chat.streams['7'], hasLength(7), reason: 'it kept trying');
      expect(tester.takeException(), isNull);
    });

    testHere('CM6: an auction whose link is refused for a run-out sign-in does so too, $where', (
      WidgetTester tester,
    ) async {
      final AuctionApp app = await startAuctionApp(tester, deskAuction(), laptop: laptop);
      app.auctions.onRead = deskAuction;
      await app.openDesk();
      for (int i = 0; i < 6; i++) {
        i == 0 ? app.auctions.drop() : app.auctions.streams.last.addError(api.ServerpodClientUnauthorized());
        await app.pass(Duration.zero);
        expect(app.words('detail-auction-reconnecting'), 'Reconnecting…', reason: 'failure ${i + 1}');
        await app.pass(reconnectWaits.last);
      }
      expect(app.auctions.streams, hasLength(7), reason: 'it kept trying');
      expect(tester.takeException(), isNull);
    });
  }
}
