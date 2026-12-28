// The practice copy playing the server's part in an auction: refusing the leader's second bid (PR1), the outbid
// notice (PR2), the end when the student won (PR3) or lost, the student's own auction from the first made-up bid to
// "Did it sell?" (PR4), and marking a won auction as not sold (PR5). The pages are the ones the server build draws.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_clock.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/badge.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/listings/data/auction_words.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listing_sales.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/practice_auctions.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/auction_notifications.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

/// A practice auction the student can bid on: Zev Kramer's coat, top bid $28 after 4 bids, over in 4.2 hours.
const String coat = 'c4';
const String coatTitle = 'Wool winter coat, size M';

/// The app with a clock a test moves together with the frames.
class _App {
  _App(this.tester);

  final WidgetTester tester;
  DateTime now = appTestNow;

  Future<void> start({String me = demoStudentId, bool laptop = false}) async {
    await pumpApp(tester, sessionId: me, clock: () => now);
    if (laptop) await useWindow(tester, laptopWindow);
  }

  ProviderContainer get box => containerOf(tester);

  Listing listing(String id) => box.read(allListingsProvider).firstWhere((Listing l) => l.id == id);

  Auction auction(String id) => listing(id).auction!;

  /// Lets [time] go by, on the clock and on the screen.
  Future<void> pass(Duration time) async {
    now = now.add(time);
    await tester.pump(time);
    await tester.pumpAndSettle();
  }

  /// Lets the auction [id] reach its end, and the next tick of LCM's clock after it.
  Future<void> reachTheEndOf(String id) async {
    now = auction(id).endsAt.add(const Duration(seconds: 1));
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
  }

  Future<Outcome> bid(String id, int amount) async {
    final Outcome outcome =
        await box.read(listingWritesProvider).bid(id, amount, seenTopBid: auction(id).currentBid);
    await tester.pumpAndSettle();
    return outcome;
  }

  /// A made-up student bids, as the rival bidder of Settings does.
  Future<void> rivalBids(String id) async {
    box.read(listingWritesProvider).rivalBid(id);
    await tester.pumpAndSettle();
  }

  Future<void> open(String address) async {
    unawaited(box.read(appRouterProvider).push(address));
    await tester.pumpAndSettle();
  }

  /// The auction notices of [who], oldest first.
  List<AppNotification> notices(String who) => <AppNotification>[
        for (final AppNotification n in box.read(notificationsStoreProvider))
          if (n.kind == NotificationKind.auctions && n.recipientId == who) n,
      ];

  /// LCM's own lines in [who]'s chat about the listing [id].
  List<String> chatLines(String who, String id) => <String>[
        for (final Conversation c in box.read(messagesStoreProvider))
          if (c.ownerId == who && c.subject.id == id)
            for (final ChatMessage m in c.messages)
              if (m.statusLine) m.text,
      ];

  /// Posts an auction starting at $20 that runs a day, and returns its id.
  Future<String> post() async {
    final Outcome outcome = await box.read(listingWritesProvider).post(
          const ListingDraft(
            title: 'Oak desk',
            categorySlug: 'other',
            format: SaleFormat.auction,
            priceText: '20',
            description: 'Solid oak.',
          ),
        );
    await tester.pumpAndSettle();
    return (outcome as Succeeded).id!;
  }
}

String? _words(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data;

/// Brings the control with [key] into view and presses it.
Future<void> _press(WidgetTester tester, String key) async {
  final Finder target = find.byKey(Key(key));
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// The same test on a phone and in a laptop's window.
void _onBoth(String name, Future<void> Function(WidgetTester tester, bool laptop) body) {
  testOnPhone('$name (phone)', (WidgetTester tester) => body(tester, false));
  testOnDesktop('$name (laptop)', (WidgetTester tester) => body(tester, true));
}

void main() {
  testOnPhone("PR1: the leader's second bid is refused, and changes nothing", (WidgetTester tester) async {
    final _App app = _App(tester);
    await app.start();
    expect(await app.bid(coat, 40), isA<Succeeded>());
    final Auction mine = app.auction(coat);
    expect((mine.currentBid, mine.bidCount, mine.leading, mine.bidByMe), (40, 5, true, true));

    expect((await app.bid(coat, 60) as NotAllowed).reason, alreadyLeadingWords);
    expect(app.auction(coat), mine);
    expect(app.notices(demoStudentId), isEmpty, reason: 'nobody else bid');

    // Outbid, the student may bid again.
    await app.rivalBids(coat);
    expect(await app.bid(coat, 60), isA<Succeeded>());
    expect(app.auction(coat).leading, isTrue);
  });

  _onBoth("PR2: the rival's bid raises the outbid notice, and the page reads that the student was outbid", (
    WidgetTester tester,
    bool laptop,
  ) async {
    final _App app = _App(tester);
    await app.start(laptop: laptop);
    // A rival's bid before the student's own is no news to them.
    await app.rivalBids(coat);
    expect(app.notices(demoStudentId), isEmpty);

    await app.bid(coat, 40);
    await app.open(RoutePaths.listing(coat));
    expect(_words(tester, 'detail-auction-status'), leadingWords);

    await app.rivalBids(coat);
    final int top = app.auction(coat).currentBid;
    expect(top, greaterThan(40));
    expect(_words(tester, 'detail-auction-status'), outbidWords);
    final AppNotification told = app.notices(demoStudentId).single;
    expect(told.title, 'Someone bid more than you');
    expect(told.body, '$coatTitle · top bid \$$top');
    expect(told.route, RoutePaths.listing(coat));
    expect(told.actorId, isNull, reason: 'no notice names another bidder');
    expect(find.text('Someone bid more than you'), findsNothing, reason: 'no banner over the very page it opens');

    // A second rival's bid is not told twice: the student no longer led.
    await app.rivalBids(coat);
    expect(app.notices(demoStudentId), hasLength(1));

    // Outbid while on another page: the banner.
    await app.bid(coat, 90);
    app.box.read(appRouterProvider).go(RoutePaths.home);
    await tester.pumpAndSettle();
    await app.rivalBids(coat);
    expect(app.notices(demoStudentId), hasLength(2));
    expect(find.text('Someone bid more than you'), findsOneWidget, reason: 'the banner');
    await app.pass(const Duration(seconds: 10));
  });

  _onBoth('PR3: at the end, with the top bid mine: the line in the chat, the notice, and the way to rate the seller', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final _App app = _App(tester);
    await app.start(laptop: laptop);
    await app.bid(coat, 40);
    expect(app.chatLines(demoStudentId, coat), isEmpty);
    // Home is in front all the while: the end is noticed whatever page shows.
    await app.reachTheEndOf(coat);

    final Auction ended = app.auction(coat);
    expect((ended.state, ended.recorded, ended.wonByMe, ended.leading), (AuctionState.ended, true, true, false));
    final String me = demoPersonById(demoStudentId)!.username;
    expect(app.chatLines(demoStudentId, coat), <String>['$me won this at \$40.']);
    final AppNotification told = app.notices(demoStudentId).single;
    expect(told.title, 'You won at \$40');
    expect(told.body, '$coatTitle · message the seller to arrange pickup');
    expect(told.route, RoutePaths.chat(ended.chatId!));

    await app.open(RoutePaths.listing(coat));
    expect(_words(tester, 'detail-auction-status'), 'You won this at \$40.');
    expect(
      _words(tester, 'detail-bought-words')!.replaceAll('\u00A0', ' '),
      'You won this auction. Rate Zev Kramer.',
    );

    // A minute later nothing is told again.
    await app.pass(const Duration(minutes: 2));
    expect(app.notices(demoStudentId), hasLength(1));
    expect(app.chatLines(demoStudentId, coat), hasLength(1));
  });

  for (final (String how, bool jumps) in <(String, bool)>[('its end', false), ('"Jump ahead 31 days"', true)]) {
    testOnPhone('PR2, once the auction is over by $how: the outbid rows about it say it has ended, and nothing else '
        'about them changes', (WidgetTester tester) async {
      const String other = 'c4-other';
      final _App app = _App(tester);
      await app.start();
      // Outbid twice on the coat (the first row is read), and told of a bid on another auction that runs on.
      await app.bid(coat, 40);
      await app.rivalBids(coat);
      final NotificationsStore store = app.box.read(notificationsStoreProvider.notifier);
      store.markRead(app.notices(demoStudentId).single.id);
      await app.bid(coat, 60);
      await app.rivalBids(coat);
      store.auctionNotice(
        recipientId: demoStudentId,
        kind: AuctionNotice.outbid,
        facts: (
          open: true,
          mine: false,
          bidByMe: true,
          wonByMe: false,
          bidCount: 2,
          topBidDollars: 9,
          winnerName: null,
          listingId: other,
          chatId: null,
        ),
        itemTitle: 'Oak desk',
      );
      final List<AppNotification> before = app.notices(demoStudentId);
      expect(before, hasLength(3));
      expect(before.first.body, startsWith('$coatTitle · top bid '));

      if (jumps) {
        app.box.read(demoClockOffsetProvider.notifier).jumpAhead();
        await tester.pumpAndSettle();
      } else {
        await app.reachTheEndOf(coat);
      }
      expect(app.auction(coat).recorded, isTrue);
      final List<AppNotification> after = app.notices(demoStudentId);
      expect(after, hasLength(4), reason: 'and the notice that it has ended');
      for (int i = 0; i < 2; i += 1) {
        expect(after[i].title, 'Someone bid more than you');
        expect(after[i].body, '$coatTitle · it has ended');
        expect(after[i].route, RoutePaths.listing(coat));
        expect((after[i].id, after[i].at, after[i].read), (before[i].id, before[i].at, before[i].read));
      }
      expect((after[0].read, after[1].read), (true, false));
      expect(after[2], before[2], reason: 'another auction, still open');
      expect(after[3].title, 'An auction you bid on has ended');
      await app.pass(const Duration(seconds: 10));
    });
  }

  testOnPhone('PR3, the other way: a student who bid and lost is told, and may not rate the seller', (
    WidgetTester tester,
  ) async {
    final _App app = _App(tester);
    await app.start();
    await app.bid(coat, 40);
    await app.rivalBids(coat);
    final int top = app.auction(coat).currentBid;
    await app.reachTheEndOf(coat);
    final AppNotification told = app.notices(demoStudentId).last;
    expect(told.title, 'An auction you bid on has ended');
    expect(told.body, '$coatTitle · another student won at \$$top');
    expect(told.route, RoutePaths.listing(coat));
    expect(app.chatLines(demoStudentId, coat), isEmpty);
    await app.open(RoutePaths.listing(coat));
    expect(_words(tester, 'detail-auction-status'), 'Another student won at \$$top.');
    expect(find.byKey(const Key('detail-bought-words')), findsNothing);
  });

  testOnPhone('PR3, on one phone with two accounts: the student who bid wins, whoever is signed in at the end', (
    WidgetTester tester,
  ) async {
    final _App app = _App(tester);
    await app.start();
    await app.bid(coat, 40);
    app.box.read(sessionProvider.notifier).signOut();
    await tester.pumpAndSettle();
    app.box.read(sessionProvider.notifier).signInAs(demoOwnerId);
    await tester.pumpAndSettle();
    expect((app.auction(coat).leading, app.auction(coat).bidByMe), (false, false));
    await app.reachTheEndOf(coat);
    expect(app.box.read(practiceAuctionsProvider.notifier).winnerIdOf(coat), demoStudentId);
    expect(app.auction(coat).wonByMe, isFalse);
    expect(app.auction(coat).chatId, isNull);
    expect(app.notices(demoOwnerId), isEmpty);
    expect(app.notices(demoStudentId).single.title, 'You won at \$40');
  });

  _onBoth('PR4: my own auction, from the first made-up bid to "Did it sell?"', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final _App app = _App(tester);
    await app.start(laptop: laptop);
    final String id = await app.post();
    expect(app.auction(id).bidCount, 0);

    // A simulated student bids the starting price.
    await app.pass(simulatedBidDelay);
    expect((app.auction(id).bidCount, app.auction(id).currentBid), (1, 20));
    expect(app.notices(demoStudentId), isEmpty, reason: 'the seller is not told of each bid');
    final String winner = app.box.read(practiceAuctionsProvider.notifier).madeUpBidderOf(app.listing(id))!.username;

    // The price rules and the end are locked, in the form and behind it.
    await app.open(RoutePaths.editListing(id));
    expect(find.byKey(const Key('post-auction-locked'), skipOffstage: false), findsOneWidget);
    for (final String part in <String>['price', 'increase', 'endTime']) {
      expect(find.byKey(Key('post-locked-$part'), skipOffstage: false), findsOneWidget, reason: part);
    }
    final ListingDraft draft = ListingDraft.fromListing(app.listing(id));
    final ListingWrites writes = app.box.read(listingWritesProvider);
    expect((await writes.saveEdit(id, draft.copyWith(priceText: '30')) as NotAllowed).reason, lockedRulesNote);
    expect(await writes.saveEdit(id, draft.copyWith(title: 'Oak desk, solid')), isA<Succeeded>());
    expect((app.auction(id).bidCount, app.auction(id).currentBid), (1, 20));

    // Delete is refused, in the server's sentence.
    if (laptop) {
      app.box.read(appRouterProvider).go(RoutePaths.account);
      await tester.pumpAndSettle();
      await _press(tester, 'account-delete-$id');
    } else {
      await _press(tester, 'post-delete');
    }
    await _press(tester, 'delete-confirm');
    expect(tester.widget<ErrorLine>(find.byKey(const Key('confirm-problem'))).message, auctionHasBidsWords);
    expect(app.listing(id).isAvailable, isTrue);
    await _press(tester, 'delete-cancel');

    // The end: who won, to the seller only, and nothing said about a sale yet.
    app.box.read(appRouterProvider).go(RoutePaths.account);
    await app.reachTheEndOf(id);
    final AppNotification told = app.notices(demoStudentId).single;
    expect(told.title, '$winner won your auction at \$20');
    expect(told.body, 'Oak desk, solid · message them to arrange pickup');
    expect(told.route, RoutePaths.chat(app.auction(id).chatId!));
    expect(app.chatLines(demoStudentId, id), <String>['$winner won this at \$20.']);
    await app.pass(const Duration(seconds: 10));
    expect(find.byKey(Key('account-listing-$id'), skipOffstage: false), findsOneWidget);
    expect(find.textContaining('Sold to $winner', skipOffstage: false), findsNothing);

    await app.open(RoutePaths.listing(id));
    expect(_words(tester, 'detail-auction-status'), sellerWonWords(winner, 20));
    if (laptop) expect(find.text('Message $winner'), findsOneWidget);
    expect(find.byKey(const Key('detail-message-winner')), findsOneWidget);
    await _press(tester, 'detail-did-it-sell');
    await _press(tester, 'takedown-confirm');
    expect(_words(tester, 'sale-title'), 'Did you hand it over?');
    expect(_words(tester, 'sale-intro'), startsWith('$winner won the auction.'));
    await _press(tester, 'sale-save');
    final ListingSale sale = (await app.box.read(listingSalesApiProvider).sale(id)).sale!;
    expect((sale.outcome, sale.buyerUsername), (SaleOutcome.soldToStudent, winner));
    await app.pass(const Duration(seconds: 10));
  });

  testOnPhone('PR4, with nobody bidding: the seller is told, and has nobody to name', (WidgetTester tester) async {
    final _App app = _App(tester);
    await app.start();
    app.box.read(simulatedStudentsProvider.notifier).set(on: false);
    final String id = await app.post();
    await app.pass(simulatedBidDelay * 2);
    expect(app.auction(id).bidCount, 0, reason: 'the simulated students are switched off');
    await app.reachTheEndOf(id);
    expect(app.notices(demoStudentId).single.title, 'Your auction ended with no bids');
    expect(app.chatLines(demoStudentId, id), isEmpty);
    await app.open(RoutePaths.listing(id));
    expect(_words(tester, 'detail-auction-status'), sellerNobodyBidWords);
    expect((await app.box.read(listingSalesApiProvider).candidates(id)).candidates, isEmpty);
  });

  _onBoth('PR5: "It did not sell" is not offered before three days, and is after the clock jumps ahead', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final _App app = _App(tester);
    await app.start(laptop: laptop);
    final String id = await app.post();
    await app.pass(simulatedBidDelay);
    await app.reachTheEndOf(id);
    final DateTime end = app.auction(id).endsAt;
    final ListingSalesApi sales = app.box.read(listingSalesApiProvider);
    final String winner = app.auction(id).winnerName!;

    // Too early: the day is named, and LCM refuses it.
    SaleCandidatesAnswer who = await sales.candidates(id);
    expect(who.candidates.single.username, winner);
    expect((who.unsoldAllowed, who.unsoldFrom), (false, end.add(const Duration(days: 3))));

    // Three days pass (Settings: "Jump ahead 31 days"), and the listing is taken down.
    app.box.read(demoClockOffsetProvider.notifier).jumpAhead();
    await tester.pumpAndSettle();
    who = await sales.candidates(id);
    expect(who.unsoldAllowed, isTrue);
    await app.open(RoutePaths.listing(id));
    await _press(tester, 'detail-did-it-sell');
    await _press(tester, 'takedown-confirm');
    expect(_words(tester, 'sale-unsold-note'), unsoldNote(winner));
    await _press(tester, 'sale-unsold');
    expect((await sales.sale(id)).sale!.outcome, SaleOutcome.didNotSell);
    app.box.read(appRouterProvider).go(RoutePaths.account);
    await tester.pumpAndSettle();
    // The laptop's table says it as the row's state, the phone's row as its line.
    final String said = laptop
        ? tester.widget<LcmBadge>(find.byKey(Key('account-down-state-$id'), skipOffstage: false)).label
        : tester.widget<Text>(find.byKey(Key('account-sale-$id'), skipOffstage: false)).data!;
    expect(said, 'Did not sell');
    await app.pass(const Duration(seconds: 10));
  });

  testOnPhone('PR5, too early: LCM refuses "not sold", and someone else is never its buyer', (
    WidgetTester tester,
  ) async {
    final _App app = _App(tester);
    await app.start();
    final String id = await app.post();
    await app.pass(simulatedBidDelay);
    await app.reachTheEndOf(id);
    expect(await app.box.read(listingWritesProvider).remove(id), isA<Succeeded>());
    await tester.pumpAndSettle();
    final ListingSalesApi sales = app.box.read(listingSalesApiProvider);
    app.now = app.auction(id).endsAt.add(const Duration(days: 3, seconds: -1));
    expect((await sales.setSale(id, SaleOutcome.didNotSell) as NotAllowed).reason, unsoldTooEarlyWords);
    expect((await sales.sale(id)).sale!.outcome, isNull);
    app.now = app.auction(id).endsAt.add(const Duration(days: 3));
    expect(await sales.setSale(id, SaleOutcome.soldToSomeoneElse), isA<NotAllowed>());
    expect(await sales.setSale(id, SaleOutcome.didNotSell), isA<Succeeded>());
  });
}
