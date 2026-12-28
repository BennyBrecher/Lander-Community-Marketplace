// The SERVER build's bell for auctions (V13, V13b, V13c, V14): each of the nine notices as a row of the server's
// with the auction as its reader may see it now, the two lines the app words from it and the page a tap opens; what
// the listing's page says when a notice opens a listing the app holds no copy of (the loading sign, then that it is
// no longer available, or the listing; a read that failed, with "Try again"); and the Auctions switch in Settings,
// which stops the banner and keeps the row. Run with the command in README.md.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/listings/data/auction_words.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/data/server_notification_words.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm/features/notifications/presentation/notification_banner.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart' show testOnDesktop;
import '../test/support/pump_app.dart';
import 'auction_app.dart';
import 'auction_fakes.dart';
import 'auction_sides.dart';
import 'fakes.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

const api.NotificationKind _outbid = api.NotificationKind.outbid;
const api.NotificationKind _won = api.NotificationKind.auction_won;
const api.NotificationKind _closed = api.NotificationKind.auction_closed;
const api.NotificationKind _canceled = api.NotificationKind.auction_canceled;

final String _listing = RoutePaths.listing('40');
final String _chat = RoutePaths.chat('9');

/// One of the nine notices as the server sends it, and what sara must read and where a tap must lead.
typedef _Notice = ({String name, api.NotificationView row, String first, String second, String route});

/// N1 to N9 (N8 is N6 for a follower who never bid), each with the auction as its reader may see it.
List<_Notice> _nine() => <_Notice>[
      (
        name: 'N1',
        row: auctionRow(
          901,
          _outbid,
          auction: bellView(status: api.AuctionStatus.open, bidCents: 5000, bidCount: 4, iBid: true),
        ),
        first: 'Someone bid more than you',
        second: 'Oak desk · top bid \$50',
        route: _listing,
      ),
      (
        name: 'N2',
        row: auctionRow(902, _won, auction: bellView(iBid: true, iWon: true, chat: 9)),
        first: 'You won at \$45',
        second: 'Oak desk · message the seller to arrange pickup',
        route: _chat,
      ),
      (
        name: 'N3',
        row: auctionRow(903, _closed, auction: bellView(mine: true, winner: 'dov.brenner', chat: 9)),
        first: 'dov.brenner won your auction at \$45',
        second: 'Oak desk · message them to arrange pickup',
        route: _chat,
      ),
      (
        name: 'N4',
        row: auctionRow(904, _closed, auction: bellView(iBid: true)),
        first: 'An auction you bid on has ended',
        second: 'Oak desk · another student won at \$45',
        route: _listing,
      ),
      (
        name: 'N5',
        row: auctionRow(905, _closed, auction: bellView(mine: true, bidCents: null, bidCount: 0)),
        first: 'Your auction ended with no bids',
        second: 'Oak desk · take it down, or post it again',
        route: _listing,
      ),
      (
        name: 'N6',
        row: auctionRow(906, _canceled, auction: bellView(status: api.AuctionStatus.canceled, iBid: true)),
        first: 'An auction you bid on was canceled',
        second: 'Oak desk · your bid no longer counts',
        route: _listing,
      ),
      (
        name: 'N7',
        row: auctionRow(907, _canceled, auction: bellView(status: api.AuctionStatus.canceled, mine: true)),
        first: 'LCM staff canceled your auction',
        second: 'Oak desk · its bidders were told',
        route: _listing,
      ),
      (
        name: 'N8',
        row: auctionRow(908, _canceled, auction: bellView(status: api.AuctionStatus.canceled)),
        first: 'An auction you follow was canceled',
        second: 'Oak desk',
        route: _listing,
      ),
      (
        name: 'N9',
        row: auctionRow(909, _closed, auction: bellView(iBid: true, iWon: true, chat: 9)),
        first: 'The seller marked this as not sold',
        second: 'Oak desk · you can no longer rate the seller for it',
        route: _chat,
      ),
    ];

/// The app's notification for the server's [row], sent to sara.
AppNotification _say(api.NotificationView row) => notificationFromServer(row, recipientId: '12', now: noon);

/// The desk's auction after its end with the result stored: $45 after three bids, and sara bid and lost.
Auction _endedLost() => deskAuction(bid: 45, count: 3, endsAt: noon.subtract(const Duration(minutes: 5)))
    .copyWith(state: AuctionState.ended, recorded: true, bidByMe: true);

/// sara's chat 9 with covy about the desk, where LCM wrote who won.
FakeChat _deskChat() => FakeChat()
  ..list = <ChatSummary>[
    ChatSummary(
      id: '9',
      peerId: '31',
      peerName: 'covy',
      subject: const ChatSubject(
        kind: ChatSubjectKind.item,
        id: '40',
        title: 'Oak desk',
        route: '/listing/40',
        ownerId: '31',
      ),
      lastAt: noon,
      lastText: 'sara_k won this at \$45.',
      lastIsStatusLine: true,
      unread: 0,
      pinned: false,
    ),
  ];

/// Taps the bell's row of the notification [id], bringing it to the middle of the list first (clear of the header).
Future<void> _tapRow(WidgetTester tester, int id) async {
  await Scrollable.ensureVisible(tester.element(_keyed('notification-$id')), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed('notification-$id'));
  await tester.pumpAndSettle();
}

void main() {
  group('V13: each notice as a server row with its auction', () {
    test('N1 to N9: the two lines and the page, filed under Auctions', () {
      for (final _Notice n in _nine()) {
        final AppNotification said = _say(n.row);
        expect(said.title, n.first, reason: n.name);
        expect(said.body, n.second, reason: n.name);
        expect(said.route, n.route, reason: n.name);
        expect(said.kind, NotificationKind.auctions, reason: n.name);
        expect(said.actorId, isNull, reason: '${n.name}: no auction notice names another student');
      }
    });

    test('what changes a row\'s words: the auction as it stands when the bell is read', () {
      // N1 once the auction has ended.
      final AppNotification outbidAfter = _say(auctionRow(1, _outbid, auction: bellView(bidCents: 5000, iBid: true)));
      expect(outbidAfter.title, 'Someone bid more than you');
      expect(outbidAfter.body, 'Oak desk · it has ended');
      expect(outbidAfter.route, _listing);
      // N2, N3 and N9 before the server sent a chat: the listing.
      expect(_say(auctionRow(2, _won, auction: bellView(iBid: true, iWon: true))).route, _listing);
      expect(_say(auctionRow(3, _closed, auction: bellView(mine: true, winner: 'dov.brenner'))).route, _listing);
      expect(_say(auctionRow(9, _closed, auction: bellView(iBid: true, iWon: true))).route, _listing);
      // N7 says its bidders were told only when it had bids.
      final AppNotification noBids = _say(auctionRow(
        7,
        _canceled,
        auction: bellView(status: api.AuctionStatus.canceled, mine: true, bidCents: null, bidCount: 0),
      ));
      expect(noBids.title, 'LCM staff canceled your auction');
      expect(noBids.body, 'Oak desk');
      // Money over a thousand is written as every LCM screen writes it.
      expect(_say(auctionRow(2, _won, auction: bellView(bidCents: 120000, iBid: true, iWon: true))).title,
          'You won at \$1,200');
    });

    test('a row that carries no auction: today\'s four first lines, the item, and nothing to open', () {
      final Map<api.NotificationKind, String> titles = <api.NotificationKind, String>{
        _outbid: outbidTitle,
        _won: auctionWonTitle,
        _closed: auctionClosedTitle,
        _canceled: auctionCanceledTitle,
      };
      for (final MapEntry<api.NotificationKind, String> e in titles.entries) {
        final AppNotification withTitle = _say(auctionRow(1, e.key));
        expect(withTitle.title, e.value);
        expect(withTitle.body, 'Oak desk');
        expect(withTitle.route, isEmpty);
        expect(withTitle.kind, NotificationKind.auctions);
        expect(_say(auctionRow(1, e.key, title: null)).body, goneWords);
      }
    });

    test('a rating staff removed, given for an auction win: it opens the listing when the row carries the auction', () {
      const api.NotificationKind removed = api.NotificationKind.rating_removed;
      expect(_say(auctionRow(1, removed, auction: bellView(iBid: true, iWon: true))).route, _listing);
      expect(_say(auctionRow(1, removed)).route, isEmpty);
      // "A student rated you" keeps opening My ratings.
      expect(
        _say(auctionRow(1, api.NotificationKind.student_rated, auction: bellView(mine: true))).route,
        RoutePaths.myRatings,
      );
    });

    for (final bool laptop in <bool>[false, true]) {
      (laptop ? testOnDesktop : testOnPhone)(
          'the bell lists the nine with their words, and a tap on each opens its page, '
          '${laptop ? 'in a laptop window' : 'on the phone'}', (WidgetTester tester) async {
        final List<_Notice> nine = _nine();
        final FakeBell bell = FakeBell(<api.NotificationView>[for (final _Notice n in nine.reversed) n.row]);
        final VeiledListings listings = VeiledListings(<Listing>[oakDesk(cardOf(_endedLost()))])
          ..onDetail = (String _) => ListingAnswer.found(oakDesk(_endedLost()));
        await startSidesApp(tester, listings: listings, bell: bell, chat: _deskChat(), laptop: laptop);

        for (final _Notice n in nine) {
          await openPage(tester, RoutePaths.notifications);
          final Finder row = _keyed('notification-${n.row.id}');
          expect(find.descendant(of: row, matching: find.text(n.first)), findsOneWidget, reason: n.name);
          expect(find.descendant(of: row, matching: find.text(n.second)), findsOneWidget, reason: n.name);
          await _tapRow(tester, n.row.id);
          expect(addressOf(tester), n.route, reason: '${n.name} opens ${n.route}');
          expect(bell.marked, contains(n.row.id), reason: '${n.name} is marked read');
          await goBack(tester);
          await goBack(tester);
        }
        expect(listings.details, isNotEmpty, reason: 'a listing\'s page read the listing');
      });
    }
  });

  testOnPhone(
      'V13b: N6 for a listing the app holds no row of: the loading sign, then "no longer available"; with a '
      'bookmark\'s taken-down row held, the row and its banner stay after the read', (WidgetTester tester) async {
    final _Notice n6 = _nine()[5];
    expect(n6.name, 'N6');
    Completer<ListingAnswer> read = Completer<ListingAnswer>();
    final VeiledListings listings = VeiledListings()..onDetail = (String _) => read.future;
    final AuctionApp app = await startSidesApp(tester, listings: listings, bell: FakeBell(<api.NotificationView>[n6.row]));
    expect(app.desk, isNull, reason: 'the app holds no row of the desk');

    await openPage(tester, RoutePaths.notifications);
    await tester.tap(_keyed('notification-906'));
    await tester.pump();
    await tester.pump();
    expect(addressOf(tester), _listing);
    // While the read is on its way: LCM's loading sign, and nothing that says the listing is gone.
    expect(_keyed('detail-loading'), findsOneWidget);
    expect(find.text('This listing is gone'), findsNothing);
    expect(_keyed('detail-unavailable-empty'), findsNothing);
    expect(listings.details, <String>['40']);

    read.complete(const ListingAnswer.unavailable());
    await tester.pumpAndSettle();
    expect(_keyed('detail-loading'), findsNothing);
    expect(_keyed('detail-unavailable-empty'), findsOneWidget);
    expect(find.text('This listing is no longer available'), findsOneWidget);
    expect(find.text('Its seller or LCM staff took it down. Go back to keep browsing.'), findsOneWidget);
    expect(find.text('This listing is gone'), findsNothing);
    expect(_keyed('detail-bid'), findsNothing);
    await goBack(tester);

    // She had bookmarked it: the app holds the bookmark's taken-down row. The same tap shows that row with its
    // banner, and the read that answers "unavailable" takes neither away.
    final Listing down = oakDesk(
      cardOf(deskAuction(bid: 45, count: 3).copyWith(state: AuctionState.canceled)),
      status: ListingStatus.unbrowsable,
    ).copyWith(removedAt: noon.subtract(const Duration(days: 2)));
    app.c.read(serverListingsProvider.notifier).hold(<Listing>[down]);
    await tester.pumpAndSettle();
    read = Completer<ListingAnswer>();
    listings.details.clear();
    await tester.tap(_keyed('notification-906'));
    await tester.pumpAndSettle();
    expect(addressOf(tester), _listing);
    expect(listings.details, <String>['40'], reason: 'the page read the listing again');
    expect(find.text('Oak desk'), findsWidgets);
    expect(_keyed('detail-unavailable'), findsOneWidget);
    expect(_keyed('detail-loading'), findsNothing);

    read.complete(const ListingAnswer.unavailable());
    await tester.pumpAndSettle();
    expect(app.desk, isNotNull, reason: 'the bookmark\'s row is kept while the listing exists');
    expect(find.text('Oak desk'), findsWidgets);
    expect(_keyed('detail-unavailable'), findsOneWidget);
    expect(find.text('Item No Longer Available'), findsOneWidget);
    expect(_keyed('detail-unavailable-empty'), findsNothing);
    expect(_keyed('detail-bid'), findsNothing);
    await goBack(tester);
    await goBack(tester);
  });

  testOnPhone(
      'V13c: N4 for a listing the app holds no row of: the loading sign, never "This listing is gone"; a read that '
      'failed says so with "Try again", which then shows the page', (WidgetTester tester) async {
    final _Notice n4 = _nine()[3];
    expect(n4.name, 'N4');
    Completer<ListingAnswer> read = Completer<ListingAnswer>();
    final VeiledListings listings = VeiledListings()..onDetail = (String _) => read.future;
    final AuctionApp app = await startSidesApp(tester, listings: listings, bell: FakeBell(<api.NotificationView>[n4.row]));
    expect(app.desk, isNull);

    await openPage(tester, RoutePaths.notifications);
    await tester.tap(_keyed('notification-904'));
    await tester.pump();
    await tester.pump();
    expect(addressOf(tester), _listing);
    expect(_keyed('detail-loading'), findsOneWidget);
    expect(find.text('This listing is gone'), findsNothing);

    // The read did not get through.
    const Failed failed = Failed(FailureReason.noConnection);
    read.complete(const ListingAnswer.failed(failed));
    await tester.pumpAndSettle();
    expect(_keyed('detail-loading'), findsNothing);
    expect(_keyed('detail-failed'), findsOneWidget);
    expect(find.text('This listing did not load'), findsOneWidget);
    expect(find.text(failed.plainSentence), findsOneWidget);
    expect(find.text('This listing is gone'), findsNothing);
    expect(app.button('detail-retry'), (label: 'Try again', pressable: true));

    // "Try again" reads it once more: the loading sign, then the page of the auction she bid on and lost.
    read = Completer<ListingAnswer>();
    await tester.tap(_keyed('detail-retry'));
    await tester.pump();
    await tester.pump();
    expect(_keyed('detail-loading'), findsOneWidget);
    expect(find.text('This listing is gone'), findsNothing);
    expect(listings.details, <String>['40', '40']);

    read.complete(ListingAnswer.found(oakDesk(_endedLost())));
    await tester.pumpAndSettle();
    expect(_keyed('detail-loading'), findsNothing);
    expect(_keyed('detail-failed'), findsNothing);
    expect(find.text('Oak desk'), findsWidgets);
    expect(app.words('detail-auction-status'), lostWords(45));
    expect(app.words('detail-auction-status'), 'Another student won at \$45.');
    expect(_keyed('detail-bid'), findsNothing);
    await goBack(tester);
    await goBack(tester);
  });

  testOnPhone('V14: with the Auctions switch off no banner shows, and the bell\'s list still has the row', (
    WidgetTester tester,
  ) async {
    final FakeBell bell = FakeBell();
    final VeiledListings listings = VeiledListings(<Listing>[oakDesk(cardOf(deskAuction()))]);
    final AuctionApp app = await startSidesApp(tester, listings: listings, bell: bell);
    final ProviderContainer c = app.c;
    final _Notice n1 = _nine().first;

    // The switch is in Settings, on until she turns it off.
    await openPage(tester, RoutePaths.settings);
    await Scrollable.ensureVisible(tester.element(_keyed('settings-notify-auctions')), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: _keyed('settings-notify-auctions'), matching: find.text('Auctions')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _keyed('settings-notify-auctions'),
        matching: find.text(
          'When you are outbid, when an auction you bid on or sell ends, and when one is\u00A0canceled',
        ),
      ),
      findsOneWidget,
    );
    expect(c.read(notificationSwitchProvider(NotificationKind.auctions)), isTrue);
    await goBack(tester);

    // On: a refresh that brings an outbid notice shows it as the banner.
    bell.rows = <api.NotificationView>[n1.row];
    await c.read(serverNotificationsProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(c.read(notificationBannerProvider)?.id, '901');
    expect(_keyed('notification-banner'), findsOneWidget);
    expect(tester.widget<Text>(_keyed('notification-banner-title')).data, n1.first);
    // It leaves by itself after its few seconds.
    await app.pass(bannerStay + const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(_keyed('notification-banner'), findsNothing);

    // Off: the next one brings no banner, and the bell's list has it all the same.
    c.read(notificationSwitchProvider(NotificationKind.auctions).notifier).set(on: false);
    final _Notice n4 = _nine()[3];
    bell.rows = <api.NotificationView>[n4.row, n1.row];
    await c.read(serverNotificationsProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(c.read(notificationBannerProvider), isNull);
    expect(_keyed('notification-banner'), findsNothing);

    await openPage(tester, RoutePaths.notifications);
    expect(_keyed('notification-904'), findsOneWidget);
    expect(find.text(n4.first), findsOneWidget);
    expect(find.text(n4.second), findsOneWidget);
    expect(_keyed('notification-901'), findsOneWidget);
    await goBack(tester);
  });
}
