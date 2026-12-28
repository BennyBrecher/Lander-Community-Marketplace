// The SERVER build's seller side of an auction (V15 to V19): sara is the seller of the oak desk (listing 40,
// auction 7). My listings keeps her ended auction though search no longer returns it; the edit form reads the
// listing in full first, locks the price rules of an auction with bids and sends an untouched end time back as it
// came; Delete on an auction with bids shows the server's sentence; "Did it sell?" on a won auction; her page after
// the end, on the phone and in a laptop window; and an auction LCM staff canceled. Run with the command in README.md.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/badge.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/core/widgets/inset_chip.dart';
import 'package:lcm/features/listings/data/auction_words.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listing_sales.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/server_chat.dart';

import '../test/support/dashboard_driver.dart' show testOnDesktop, toastGone;
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import 'auction_app.dart';
import 'auction_sides.dart';
import 'fakes.dart';

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The box to type in inside the field with [key]. (A part of a long form that is built but scrolled out of sight
/// counts as "offstage" to a finder, so nothing here skips those.)
Finder _box(String key) =>
    find.descendant(of: _keyed(key), matching: find.byType(EditableText, skipOffstage: false), skipOffstage: false);

/// What is typed in the box with [key].
String _typed(WidgetTester tester, String key) => tester.widget<EditableText>(_box(key)).controller.text;

/// Presses the thing with [key], bringing it to the middle of its list first, and waits for what it starts.
Future<void> _press(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key));
  await tester.pumpAndSettle();
}

/// The words of the Text with [key].
String? _words(WidgetTester tester, String key) => tester.widget<Text>(_keyed(key)).data;

/// A test on the phone and the same in a laptop window: every word and every control is the same on both.
void _onBoth(String description, Future<void> Function(WidgetTester tester, bool laptop) body) {
  for (final bool laptop in <bool>[false, true]) {
    (laptop ? testOnDesktop : testOnPhone)(
      '$description, ${laptop ? 'in a laptop window' : 'on the phone'}',
      (WidgetTester tester) => body(tester, laptop),
    );
  }
}

/// Listing 40, the oak desk, posted by sara (student 12), with [auction].
Listing _desk(
  Auction auction, {
  String description = 'Solid oak, two drawers.',
  ListingStatus status = ListingStatus.available,
  DateTime? removedAt,
}) =>
    Listing(
      id: '40',
      title: 'Oak desk',
      price: 20,
      categorySlug: otherCategorySlug,
      condition: ListingCondition.good,
      description: description,
      seller: const Seller(id: '12', name: 'sara_k', major: '', verified: true),
      pickupSpot: '',
      postedAt: noon.subtract(const Duration(days: 2)),
      photoCount: 0,
      tenantId: collegeId,
      auction: auction,
      status: status,
      removedAt: removedAt,
    );

/// The desk as a list has it: a card's short row, with no description.
Listing _row(Auction full, {ListingStatus status = ListingStatus.available, DateTime? removedAt}) =>
    _desk(cardOf(full), description: '', status: status, removedAt: removedAt);

/// The desk's auction after its end, as sara's full copy has it: $45 after three bids, dov.brenner won, and LCM
/// wrote so in their chat 9.
Auction _won() => deskAuction(bid: 45, count: 3, endsAt: noon.subtract(const Duration(minutes: 5)))
    .copyWith(state: AuctionState.ended, recorded: true, winnerName: 'dov.brenner', chatId: '9');

/// The same end with nobody having bid: it stands at its starting bid.
Auction _nobodyBid() => deskAuction(bid: 20, count: 0, endsAt: noon.subtract(const Duration(minutes: 5)))
    .copyWith(state: AuctionState.ended, recorded: true);

/// The winner, as "who may I name" answers for a won auction.
const SaleCandidate _dov = SaleCandidate(studentId: '55', username: 'dov.brenner');

/// Sara's listings on the "server" with the desk up: [full] is what reading it in full answers, and her own posts
/// (and Home's newest, unless [searchable] is false) have its short row.
SellerListings _withDesk(Auction full, {bool searchable = true}) {
  final SellerListings listings = SellerListings(<Listing>[if (searchable) _row(full)]);
  listings.posted.add(_row(full));
  // Once she took it down, her own listing still answers, as taken down.
  listings.onDetail = (String _) => ListingAnswer.found(
        listings.delisted.isEmpty ? _desk(full) : _desk(full, status: ListingStatus.unbrowsable, removedAt: noon),
      );
  return listings;
}

/// Sara's chat 9 with dov.brenner about the desk.
FakeChat _winnerChat() => FakeChat()
  ..list = <ChatSummary>[
    ChatSummary(
      id: '9',
      peerId: '55',
      peerName: 'dov.brenner',
      subject: const ChatSubject(
        kind: ChatSubjectKind.item,
        id: '40',
        title: 'Oak desk',
        route: '/listing/40',
        ownerId: '12',
      ),
      lastAt: noon,
      lastText: 'dov.brenner won this at \$45.',
      lastIsStatusLine: true,
      unread: 0,
      pinned: false,
    ),
  ];

/// True when nothing inside the part with [key] can be pressed, typed in or reached with the keyboard: it is drawn
/// under an IgnorePointer and an ExcludeFocus, greyed.
bool _lockedPart(WidgetTester tester, String key) {
  final Finder part = _keyed(key);
  if (part.evaluate().length != 1) return false;
  Finder inside(Type type) =>
      find.descendant(of: part, matching: find.byType(type, skipOffstage: false), skipOffstage: false);
  final bool ignores = tester.widgetList<IgnorePointer>(inside(IgnorePointer)).any((IgnorePointer p) => p.ignoring);
  final bool noFocus = tester.widgetList<ExcludeFocus>(inside(ExcludeFocus)).any((ExcludeFocus f) => f.excluding);
  final bool greyed = tester.widgetList<Opacity>(inside(Opacity)).any((Opacity o) => o.opacity < 1);
  return ignores && noFocus && greyed;
}

/// Leaves every page over the tabs and lets what they started end, so no timer is left running.
Future<void> _closeAll(WidgetTester tester) async {
  for (int i = 0; i < 4; i++) {
    await goBack(tester);
  }
  await tester.pump();
}

void main() {
  // A real font, so "these words show whole" says what a reader sees (the stand-in's letters are twice as wide).
  setUpAll(loadRealFontOnPhone);

  _onBoth(
      'V15: My listings shows her ended auction though search does not return it, and not a listing deleted more '
      'than 30 days ago', (WidgetTester tester, bool laptop) async {
    final SellerListings listings = _withDesk(_won(), searchable: false);
    // A lamp she took down 40 days ago: listMyPosts still returns it, the list of taken-down ones no longer does.
    listings.posted.add(
      Listing(
        id: '41',
        title: 'Old lamp',
        price: 5,
        categorySlug: otherCategorySlug,
        condition: ListingCondition.good,
        description: '',
        seller: const Seller(id: '12', name: 'sara_k', major: '', verified: true),
        pickupSpot: '',
        postedAt: noon.subtract(const Duration(days: 60)),
        photoCount: 0,
        tenantId: collegeId,
        status: ListingStatus.unbrowsable,
        removedAt: noon.subtract(const Duration(days: 40)),
      ),
    );
    final AuctionApp app = await startSidesApp(tester, listings: listings, laptop: laptop);
    expect(listings.up, isEmpty, reason: 'Home\'s newest and search do not return the ended auction');
    expect(app.c.read(browsableListingsProvider).map((Listing l) => l.id), isNot(contains('40')));

    await openPage(tester, RoutePaths.account);
    expect(_keyed('account-listing-40'), findsOneWidget);
    expect(find.descendant(of: _keyed('account-listing-40'), matching: find.text('Oak desk')), findsOneWidget);
    expect(
      tester.widget<LcmBadge>(find.descendant(of: _keyed('account-listing-40'), matching: find.byType(LcmBadge))).label,
      'Ended',
    );
    expect(_keyed('account-listing-41'), findsNothing);
    expect(_keyed('account-down-41'), findsNothing);
    expect(find.text('Old lamp'), findsNothing);
    expect(_keyed('account-no-listings'), findsNothing);
    await _closeAll(tester);
  });

  _onBoth('V16: the edit form of an auction with bids: three locked fields and the note; a new description saves', (
    WidgetTester tester,
    bool laptop,
  ) async {
    // One bid at $20, steps of $10, ending in ten minutes.
    final SellerListings listings = _withDesk(deskAuction());
    final AuctionApp app = await startSidesApp(tester, listings: listings, laptop: laptop);
    await openPage(tester, RoutePaths.editListing('40'));
    expect(_keyed('post-loading'), findsNothing);
    expect(_typed(tester, 'post-title'), 'Oak desk');

    // The sale format, the starting bid, the minimum increase and the end time: greyed and out of reach.
    for (final String part in <String>['format', 'price', 'increase', 'endTime']) {
      expect(_lockedPart(tester, 'post-locked-$part'), isTrue, reason: 'the $part is locked');
    }
    expect(_typed(tester, 'post-price'), '20');
    expect(_typed(tester, 'post-increase'), '10');
    expect(
      _words(tester, 'post-auction-locked'),
      'It has bids, so the starting bid, the minimum increase and the end time can no longer change.',
    );
    expect(_words(tester, 'post-auction-locked'), lockedRulesNote);

    // A press on any of them changes nothing: no keyboard opens for a number, the end time stays, the wheels stay
    // shut and it stays an auction.
    final String? endWords = _words(tester, 'post-end-words');
    for (final String key in <String>[
      'post-price',
      'post-increase',
      'post-length-oneWeek',
      'post-end-pick',
      'post-sale-kind',
    ]) {
      await Scrollable.ensureVisible(tester.element(_keyed(key)), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(_keyed(key), warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    expect(tester.testTextInput.hasAnyClients, isFalse, reason: 'no number box took the keyboard');
    expect(_keyed('post-end-wheels'), findsNothing);
    expect(_words(tester, 'post-end-words'), endWords);
    expect(tester.widget<InsetChip>(_keyed('post-end-pick')).selected, isTrue);
    expect(_typed(tester, 'post-price'), '20');

    // A new description saves, and the four locked parts go back exactly as they were read.
    await tester.enterText(_box('post-description'), 'Solid oak. One drawer sticks.');
    await tester.pumpAndSettle();
    await _press(tester, 'post-submit');
    expect(listings.sentDrafts, hasLength(1));
    final ListingDraft sent = listings.sentDrafts.single;
    expect(sent.description, 'Solid oak. One drawer sticks.');
    expect(sent.format, SaleFormat.auction);
    expect(sent.price, 20);
    expect(sent.increase, 10);
    expect(sent.endsAt, deskEnd);
    expect(sent.title, 'Oak desk');
    expect(addressOf(tester), RoutePaths.listing('40'), reason: 'saved: the form gives way to the listing\'s page');
    expect(app.desk, isNotNull);
    await _closeAll(tester);
  });

  _onBoth(
      'V16b: Edit from Account on a row never opened in full: the loading sign, then the server\'s description and '
      'increase; the wheels opened and closed and the title changed, the end time goes back as it came', (
    WidgetTester tester,
    bool laptop,
  ) async {
    // Nobody bid yet. On the server: $25 steps, and an end that is no whole five minutes.
    final DateTime end = noon.add(const Duration(days: 2, minutes: 3, seconds: 17));
    final Auction full = deskAuction(bid: 20, count: 0, endsAt: end, increase: 25);
    final SellerListings listings = _withDesk(full);
    Completer<ListingAnswer> read = Completer<ListingAnswer>();
    listings.onDetail = (String _) => read.future;
    final AuctionApp app = await startSidesApp(tester, listings: listings, laptop: laptop);
    expect(app.desk?.description, isEmpty, reason: 'the app holds a card\'s short row');
    expect(app.desk?.auction?.minIncrease, defaultBidIncrease);

    await openPage(tester, RoutePaths.account);
    await Scrollable.ensureVisible(tester.element(_keyed('account-edit-40')), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(_keyed('account-edit-40'));
    await tester.pump();
    await tester.pump();
    // The listing is being read in full: LCM's loading sign, and no field filled from the short row.
    expect(_keyed('post-loading'), findsOneWidget);
    expect(_keyed('post-title'), findsNothing);
    expect(_keyed('post-description'), findsNothing);
    expect(listings.details, <String>['40']);

    read.complete(ListingAnswer.found(_desk(full)));
    await tester.pumpAndSettle();
    expect(_keyed('post-loading'), findsNothing);
    expect(_typed(tester, 'post-description'), 'Solid oak, two drawers.');
    expect(_typed(tester, 'post-increase'), '25');
    expect(_typed(tester, 'post-price'), '20');
    expect(_keyed('post-auction-locked'), findsNothing, reason: 'with no bid its rules can still change');
    expect(_keyed('post-locked-price'), findsNothing);

    // The end-time chip is tapped twice: the wheels open at that time and close, untouched.
    await _press(tester, 'post-end-pick');
    expect(_keyed('post-end-wheels'), findsOneWidget);
    await _press(tester, 'post-end-pick');
    expect(_keyed('post-end-wheels'), findsNothing);

    await tester.enterText(_box('post-title'), 'Oak desk, two drawers');
    await tester.pumpAndSettle();
    // The save reads the listing again; it answers at once now.
    read = Completer<ListingAnswer>()..complete(ListingAnswer.found(_desk(full)));
    await _press(tester, 'post-submit');
    expect(listings.sentDrafts, hasLength(1));
    final ListingDraft sent = listings.sentDrafts.single;
    expect(sent.title, 'Oak desk, two drawers');
    expect(sent.description, 'Solid oak, two drawers.');
    expect(sent.increase, 25);
    expect(sent.endsAt, end, reason: 'opening the wheels did not round the deadline');
    expect(sent.price, 20);
    await _closeAll(tester);
  });

  testOnPhone('V16b: a read of the listing that failed says so, and "Try again" then shows the form', (
    WidgetTester tester,
  ) async {
    final Auction full = deskAuction(bid: 20, count: 0, increase: 25);
    final SellerListings listings = _withDesk(full);
    const Failed failed = Failed(FailureReason.noConnection);
    listings.onDetail = (String _) => const ListingAnswer.failed(failed);
    final AuctionApp app = await startSidesApp(tester, listings: listings);
    await openPage(tester, RoutePaths.editListing('40'));
    expect(_keyed('post-load-failed'), findsOneWidget);
    expect(find.text(failed.plainSentence), findsOneWidget);
    expect(_keyed('post-title'), findsNothing);
    expect(app.button('post-load-retry'), (label: 'Try again', pressable: true));

    listings.onDetail = (String _) => ListingAnswer.found(_desk(full));
    await _press(tester, 'post-load-retry');
    expect(_keyed('post-load-failed'), findsNothing);
    expect(_typed(tester, 'post-description'), 'Solid oak, two drawers.');
    expect(_typed(tester, 'post-increase'), '25');
    await _closeAll(tester);
  });

  _onBoth('V17: Delete on an auction with bids shows the server\'s sentence', (
    WidgetTester tester,
    bool laptop,
  ) async {
    const String serverSays = 'This auction has bids, so only LCM staff can cancel it.';
    expect(auctionHasBidsWords, serverSays);
    final SellerListings listings = _withDesk(deskAuction())..delistAnswer = const NotAllowed(serverSays);
    final AuctionApp app = await startSidesApp(tester, listings: listings, laptop: laptop);
    if (laptop) {
      // The laptop's table has Delete in the row.
      await openPage(tester, RoutePaths.account);
      await _press(tester, 'account-delete-40');
    } else {
      // On the phone Delete is on the edit form.
      await openPage(tester, RoutePaths.editListing('40'));
      await _press(tester, 'post-delete');
    }
    expect(find.text('Delete this listing?'), findsOneWidget);
    await _press(tester, 'delete-confirm');
    expect(listings.delisted, <String>['40']);
    expect(tester.widget<ErrorLine>(_keyed('confirm-problem')).message, serverSays);
    expect(app.desk?.isAvailable, isTrue, reason: 'it was not taken down');
    await _press(tester, 'delete-cancel');
    await _closeAll(tester);
  });

  _onBoth('V18: "Did it sell?" on a won auction: "Handed over" only; with unsoldAllowed also "It did not sell"', (
    WidgetTester tester,
    bool laptop,
  ) async {
    // The desk was taken down after dov.brenner won it; she has not said what became of it.
    final Listing down = _row(_won(), status: ListingStatus.unbrowsable, removedAt: noon.subtract(const Duration(days: 1)));
    final SellerListings listings = SellerListings()
      ..takenDown.add(TakenDownListing(listing: down, sale: const ListingSale(listingId: '40', locked: false)));
    final FakeSales sales = FakeSales();
    final AuctionApp app = await startSidesApp(tester, listings: listings, sales: sales, laptop: laptop);
    await openPage(tester, RoutePaths.account);

    /// The sheet's main button: its words, and whether it can be pressed.
    ({String label, bool pressable}) main() => app.button('sale-save');

    // Before the three days: the hand-over only, and from which day it can be marked as not sold.
    final DateTime from = noon.add(const Duration(days: 3));
    sales.candidatesAnswer = SaleCandidatesAnswer(const <SaleCandidate>[_dov], unsoldFrom: from);
    await _press(tester, 'account-sale-ask-40');
    expect(_words(tester, 'sale-title'), 'Did you hand it over?');
    expect(
      _words(tester, 'sale-intro'),
      'dov.brenner won the auction. Once you have handed it over, say so, and they are asked to rate you.',
    );
    expect(main(), (label: 'Handed over', pressable: true));
    expect(find.text('Not yet'), findsOneWidget);
    expect(_keyed('sale-unsold'), findsNothing);
    expect(_keyed('sale-unsold-note'), findsNothing);
    expect(find.text('It did not sell'), findsNothing);
    expect(_keyed('sale-choice-not-sold'), findsNothing);
    expect(
      _words(tester, 'sale-unsold-from'),
      'If dov.brenner does not answer, you can mark it as not sold from Thu 3 Dec.',
    );
    await _press(tester, 'sale-not-now');
    expect(sales.saved, isEmpty);

    // Three days on, with no word from the winner: "It did not sell" is offered too, under what it does.
    sales.candidatesAnswer = const SaleCandidatesAnswer(<SaleCandidate>[_dov], unsoldAllowed: true);
    await _press(tester, 'account-sale-ask-40');
    expect(main().label, 'Handed over');
    expect(
      _words(tester, 'sale-unsold-note'),
      'Three days have passed and dov.brenner has not answered. Marking it as not sold tells them once, and they '
      'can no longer rate you.',
    );
    expect(find.descendant(of: _keyed('sale-unsold'), matching: find.text('It did not sell')), findsOneWidget);
    expect(_keyed('sale-unsold-from'), findsNothing);

    // LCM refuses it (the winner wrote meanwhile): its sentence shows where refusals show, the offer goes, and the
    // hand-over can still be said, under its own words.
    const String answered = 'The winner answered you, so this cannot be marked as not sold.';
    sales.saveAnswer = const NotAllowed(answered);
    await _press(tester, 'sale-unsold');
    expect(sales.saved.single, (listingId: '40', outcome: SaleOutcome.didNotSell, buyerId: null));
    expect(tester.widget<ErrorLine>(_keyed('sale-problem')).message, answered);
    expect(_keyed('sale-unsold'), findsNothing);
    expect(_keyed('sale-unsold-note'), findsNothing);
    expect(main(), (label: 'Handed over', pressable: true));
    sales.saveAnswer = const Succeeded();
    await _press(tester, 'sale-save');
    expect(sales.saved.last, (listingId: '40', outcome: SaleOutcome.soldToStudent, buyerId: '55'));
    expect(_keyed('sale-title'), findsNothing, reason: 'saved: the sheet closed');
    await toastGone(tester);

    // Allowed, and accepted: it saves "did not sell".
    sales.saved.clear();
    await _press(tester, 'account-sale-ask-40');
    await _press(tester, 'sale-unsold');
    expect(sales.saved.single, (listingId: '40', outcome: SaleOutcome.didNotSell, buyerId: null));
    expect(_keyed('sale-title'), findsNothing);
    await toastGone(tester);
    await _closeAll(tester);
  });

  _onBoth(
      'V19: her page after the end: who won, Message opens the chat, and "Did it sell?" asks, takes the listing down '
      'and asks whether she handed it over', (WidgetTester tester, bool laptop) async {
    final SellerListings listings = _withDesk(_won(), searchable: false);
    final FakeSales sales = FakeSales()..candidatesAnswer = const SaleCandidatesAnswer(<SaleCandidate>[_dov]);
    final AuctionApp app =
        await startSidesApp(tester, listings: listings, sales: sales, chat: _winnerChat(), laptop: laptop);
    await app.openDesk();
    expect(app.words('detail-auction-status'), 'dov.brenner won at \$45.');
    expect(app.words('detail-auction-status'), sellerWonWords('dov.brenner', 45));
    expect(_keyed('detail-bid'), findsNothing);
    expect(_keyed('detail-take-down'), findsNothing, reason: 'that is for an auction nobody bid on');
    expect(app.button('detail-did-it-sell').label, 'Did it sell?');
    // The same control on both: the laptop's button has room for the name, the phone's quiet one says "Message".
    expect(
      find.descendant(
        of: _keyed('detail-message-winner'),
        matching: find.text(laptop ? 'Message dov.brenner' : 'Message'),
      ),
      findsOneWidget,
    );

    // Message opens the chat where LCM wrote who won.
    await app.press('detail-message-winner');
    expect(addressOf(tester), RoutePaths.chat('9'));
    await goBack(tester);
    expect(addressOf(tester), RoutePaths.listing('40'));

    // "Did it sell?" asks once, in words that fit; "Keep it" changes nothing.
    await app.press('detail-did-it-sell');
    expect(find.text('Take this listing down?'), findsOneWidget);
    expect(find.text('It leaves the board. You are then asked whether you handed it over.'), findsOneWidget);
    expect(find.text('Keep it'), findsOneWidget);
    await app.press('takedown-cancel');
    expect(listings.delisted, isEmpty);
    expect(_keyed('sale-title'), findsNothing);

    // "Take it down" takes the listing down, and then asks whether she handed it over.
    await app.press('detail-did-it-sell');
    expect(find.text('Take it down'), findsOneWidget);
    await app.press('takedown-confirm');
    expect(listings.delisted, <String>['40']);
    expect(app.desk?.isAvailable, isFalse);
    expect(_words(tester, 'sale-title'), 'Did you hand it over?');
    expect(
      _words(tester, 'sale-intro'),
      'dov.brenner won the auction. Once you have handed it over, say so, and they are asked to rate you.',
    );
    expect(sales.asked, <String>['40']);
    await app.press('sale-save');
    expect(sales.saved.single, (listingId: '40', outcome: SaleOutcome.soldToStudent, buyerId: '55'));
    expect(find.text('Saved.'), findsOneWidget);
    // The page stays, on the listing as it is now: taken down, with no way to ask again from here.
    expect(_keyed('detail-did-it-sell'), findsNothing);
    expect(_keyed('detail-unavailable'), findsOneWidget);
    await toastGone(tester);
    await _closeAll(tester);
  });

  _onBoth(
      'V19: her page after an end nobody bid on: "Take it down" is the edit form\'s Delete, and the page then shows '
      'the listing as taken down', (WidgetTester tester, bool laptop) async {
    final SellerListings listings = _withDesk(_nobodyBid(), searchable: false);
    final FakeSales sales = FakeSales();
    final AuctionApp app = await startSidesApp(tester, listings: listings, sales: sales, laptop: laptop);
    await app.openDesk();
    expect(app.words('detail-auction-status'), 'Nobody bid. Take it down, then post it again to try once more.');
    expect(app.words('detail-auction-status'), sellerNobodyBidWords);
    // The one thing the line tells her to do, as a button: the phone's main button, the laptop's solid one.
    expect(app.button('detail-take-down'), (label: 'Take it down', pressable: true));
    expect(_keyed('detail-did-it-sell'), findsNothing);
    expect(_keyed('detail-message-winner'), findsNothing);
    expect(_keyed('detail-edit'), laptop ? findsOneWidget : findsNothing);

    // It asks what "Delete listing" asks on the edit form of this auction; "Keep it" changes nothing.
    await app.press('detail-take-down');
    expect(find.text('Delete this listing?'), findsOneWidget);
    expect(find.descendant(of: _keyed('delete-confirm'), matching: find.text('Delete')), findsOneWidget);
    await app.press('delete-cancel');
    expect(listings.delisted, isEmpty);
    expect(app.desk?.isAvailable, isTrue);

    // "Delete" takes the listing down. Nobody won, so there is no buyer to ask about; one sentence says what happened.
    await app.press('detail-take-down');
    await app.press('delete-confirm');
    expect(listings.delisted, <String>['40']);
    expect(app.desk?.isAvailable, isFalse);
    expect(_keyed('sale-title'), findsNothing);
    expect(sales.saved, isEmpty);
    expect(find.text('Listing deleted. Bookmarks show it as no longer available for 30 days.'), findsOneWidget);
    // The page stays, on the listing as it is now: taken down, with nothing left to press.
    expect(addressOf(tester), RoutePaths.listing('40'));
    expect(_keyed('detail-take-down'), findsNothing);
    expect(_keyed('detail-unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await toastGone(tester);
    await _closeAll(tester);
  });

  testOnPhone('V19: "Take it down" shows in no other state of her auction: live with no bid, or ended and not yet '
      'recorded', (WidgetTester tester) async {
    // Still running, and nobody has bid yet.
    final AuctionApp live = await startSidesApp(tester, listings: _withDesk(deskAuction(count: 0)));
    await live.openDesk();
    expect(_keyed('detail-auction-status'), findsNothing);
    expect(_keyed('detail-take-down'), findsNothing);
    expect(find.text('This is your listing'), findsOneWidget);
    await _closeAll(tester);

    // Past its end with no bid, before LCM has recorded the end: the page says so, and offers nothing yet.
    await tester.pumpWidget(const SizedBox());
    final Auction closing = deskAuction(count: 0, endsAt: noon.subtract(const Duration(seconds: 5)));
    final AuctionApp app = await startSidesApp(tester, listings: _withDesk(closing, searchable: false));
    await app.openDesk();
    expect(app.words('detail-auction-status'), recordingWords);
    expect(_keyed('detail-take-down'), findsNothing);
    expect(find.text('This is your listing'), findsOneWidget);
    await _closeAll(tester);
  });

  _onBoth(
      'V19: My listings shows "Did it sell?" on the ended auction\'s row where Edit is, and its edit page shows no '
      'form', (WidgetTester tester, bool laptop) async {
    final SellerListings listings = _withDesk(_won(), searchable: false);
    final FakeSales sales = FakeSales()..candidatesAnswer = const SaleCandidatesAnswer(<SaleCandidate>[_dov]);
    await startSidesApp(tester, listings: listings, sales: sales, laptop: laptop);
    await openPage(tester, RoutePaths.account);
    expect(_keyed('account-edit-40'), findsNothing);
    final Finder ask = _keyed('account-did-it-sell-40');
    expect(ask, findsOneWidget);
    expect(find.descendant(of: ask, matching: find.text('Did it sell?'), matchRoot: true), findsOneWidget);
    // Its words show whole: the laptop's column made room for them beside Delete.
    final RenderParagraph words = tester.renderObject<RenderParagraph>(
      find.descendant(of: ask, matching: find.text('Did it sell?'), matchRoot: true),
    );
    expect(words.didExceedMaxLines, isFalse);
    expect(words.size.width, greaterThanOrEqualTo(words.getMaxIntrinsicWidth(double.infinity)));
    if (laptop) expect(_keyed('account-delete-40'), findsOneWidget, reason: 'Delete is not hidden');
    expect(tester.takeException(), isNull);

    // The edit page of an ended auction: no form, the server's sentence, and the one thing left to do.
    await openPage(tester, RoutePaths.editListing('40'));
    expect(_keyed('post-ended'), findsOneWidget);
    expect(find.text('This auction has ended'), findsOneWidget);
    expect(find.text('This auction has ended, so the listing can no longer be changed.'), findsOneWidget);
    expect(find.text(auctionEndedNoEditWords), findsOneWidget);
    expect(_keyed('post-title'), findsNothing);
    expect(_keyed('post-description'), findsNothing);
    expect(_keyed('post-submit'), findsNothing);
    expect(_keyed('post-delete'), findsNothing);
    expect(
      find.descendant(of: _keyed('post-did-it-sell'), matching: find.text('Did it sell?'), matchRoot: true),
      findsOneWidget,
    );
    await goBack(tester);

    // The row's button asks, takes it down and asks about the hand-over; the row then moves among the taken-down.
    await _press(tester, 'account-did-it-sell-40');
    expect(find.text('Take this listing down?'), findsOneWidget);
    await _press(tester, 'takedown-confirm');
    expect(listings.delisted, <String>['40']);
    expect(_words(tester, 'sale-title'), 'Did you hand it over?');
    await _press(tester, 'sale-not-now');
    expect(sales.saved, isEmpty);
    expect(_keyed('account-did-it-sell-40'), findsNothing);
    await _closeAll(tester);
  });

  testOnPhone('V19: the edit page of an ended auction with bids leaves once "Did it sell?" took the listing down; '
      'with no bid it offers Delete', (WidgetTester tester) async {
    final SellerListings listings = _withDesk(_won(), searchable: false);
    final FakeSales sales = FakeSales()..candidatesAnswer = const SaleCandidatesAnswer(<SaleCandidate>[_dov]);
    await startSidesApp(tester, listings: listings, sales: sales);
    await openPage(tester, RoutePaths.account);
    await openPage(tester, RoutePaths.editListing('40'));
    await _press(tester, 'post-did-it-sell');
    expect(find.text('Take this listing down?'), findsOneWidget);
    await _press(tester, 'takedown-confirm');
    expect(listings.delisted, <String>['40']);
    expect(_words(tester, 'sale-title'), 'Did you hand it over?');
    await _press(tester, 'sale-save');
    expect(sales.saved.single, (listingId: '40', outcome: SaleOutcome.soldToStudent, buyerId: '55'));
    expect(addressOf(tester), RoutePaths.account, reason: 'nothing is left to do on the edit page');
    await toastGone(tester);
    await _closeAll(tester);

    // The same page for an auction nobody bid on: all that is left is to delete it.
    await tester.pumpWidget(const SizedBox());
    final SellerListings quiet = _withDesk(_nobodyBid(), searchable: false);
    final AuctionApp app = await startSidesApp(tester, listings: quiet);
    await openPage(tester, RoutePaths.editListing('40'));
    expect(find.text('This auction has ended, so the listing can no longer be changed.'), findsOneWidget);
    expect(_keyed('post-did-it-sell'), findsNothing);
    expect(app.button('post-delete').label, 'Delete listing');
    expect(_keyed('post-title'), findsNothing);
    await _press(tester, 'post-delete');
    expect(find.text('Delete this listing?'), findsOneWidget);
    await _press(tester, 'delete-cancel');
    expect(quiet.delisted, isEmpty);
    await _closeAll(tester);
  });

  _onBoth(
      'V19: a taken-down listing whose auction LCM staff canceled reads so to its seller, and its row "Canceled" with '
      'no "Did it sell?"', (WidgetTester tester, bool laptop) async {
    // Canceled 18 days ago with three bids: 12 days are left of its 30.
    final Auction canceled = deskAuction(bid: 45, count: 3).copyWith(state: AuctionState.canceled, recorded: true);
    final DateTime at = noon.subtract(const Duration(days: 18));
    final SellerListings listings = SellerListings()
      ..takenDown.add(
        TakenDownListing(
          listing: _row(canceled, status: ListingStatus.unbrowsable, removedAt: at),
          sale: const ListingSale(listingId: '40', locked: false),
        ),
      )
      ..onDetail =
          (String _) => ListingAnswer.found(_desk(canceled, status: ListingStatus.unbrowsable, removedAt: at));
    final AuctionApp app = await startSidesApp(tester, listings: listings, laptop: laptop);
    await openPage(tester, RoutePaths.account);
    expect(_keyed('account-down-40'), findsOneWidget);
    expect(tester.widget<LcmBadge>(_keyed('account-down-state-40')).label, 'Canceled');
    expect(find.text('Deleted'), findsNothing);
    expect(_keyed('account-sale-ask-40'), findsNothing);
    expect(find.text('Did it sell?'), findsNothing);

    await app.openDesk();
    expect(
      _words(tester, 'detail-unavailable-words'),
      'LCM staff canceled this auction. It is gone for good in 12 days.',
    );
    expect(_words(tester, 'detail-unavailable-words'), staffCanceledWords(12));
    expect(find.textContaining('You deleted this listing'), findsNothing);
    await _closeAll(tester);
  });

  testOnPhone('V19: a listing she deleted herself, and an auction canceled with no bid, still read "You deleted"', (
    WidgetTester tester,
  ) async {
    // Her own take-down of an auction nobody bid on is a cancel too: she did it, so the words stay hers.
    final Auction canceled = deskAuction(bid: 20, count: 0).copyWith(state: AuctionState.canceled, recorded: true);
    final DateTime at = noon.subtract(const Duration(days: 18));
    final SellerListings listings = SellerListings()
      ..takenDown.add(
        TakenDownListing(
          listing: _row(canceled, status: ListingStatus.unbrowsable, removedAt: at),
          sale: const ListingSale(listingId: '40', locked: false),
        ),
      )
      ..onDetail =
          (String _) => ListingAnswer.found(_desk(canceled, status: ListingStatus.unbrowsable, removedAt: at));
    final AuctionApp app = await startSidesApp(tester, listings: listings);
    await openPage(tester, RoutePaths.account);
    expect(find.descendant(of: _keyed('account-down-40'), matching: find.text('Deleted')), findsOneWidget);
    expect(_keyed('account-sale-ask-40'), findsOneWidget);
    await app.openDesk();
    expect(
      _words(tester, 'detail-unavailable-words'),
      'You deleted this listing. It is gone for good in 12 days.',
    );
    await _closeAll(tester);
  });
}
