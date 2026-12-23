// Sale ratings in the DEMO build (rules approved by Benny): a seller says who bought a listing ("Did it sell?" after
// taking it down, and from My listings until the buyer rates), the named buyer is asked once and may rate the seller
// from their chat about the listing and from its page, the rating replaces their earlier one of that seller, and a
// sale reads 'For the sale of “…”' in the ratings about a student and the staff's list. Every state, on the phone
// (440 x 956 and 375 x 667, keyboard up and down) and in a laptop's window (1024 and 1440 wide), in Roboto
// (support/real_font.dart).
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/presentation/dashboard_ratings.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/auth/data/ratings_about_me.dart';
import 'package:lcm/features/auth/data/sales.dart';
import 'package:lcm/features/auth/data/seller_ratings.dart';
import 'package:lcm/features/auth/presentation/rate_seller_sheet.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listing_sales.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/did_it_sell_sheet.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/notifications/data/app_notification.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/features/notifications/data/rating_notifications.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';
import '../support/test_container.dart';
import 'ratings_phone_review_test.dart'
    show Phone, bigPhone, cutIn, keyboard, keyed, panelOf, reachable, readableOf, shortPhone, shortPhoneLeast, usePhone;

String usernameOf(String id) => demoPersonById(id)!.username;
String nameOf(String id) => demoPersonById(id)!.displayName;

ProviderContainer c(WidgetTester tester) => containerOf(tester);

String wordsOf(WidgetTester tester, String key) => tester.widget<Text>(keyed(key)).data!;

/// Opens the edit form of the demo student's listing [id] and deletes it: "Did it sell?" opens next.
Future<void> deleteListing(WidgetTester tester, String id) async {
  await openAddress(tester, RoutePaths.editListing(id));
  await tapKey(tester, 'post-delete');
  await tapKey(tester, 'delete-confirm');
}

/// Opens the Account page and brings the taken-down row of [id] into view.
Future<void> openMyListings(WidgetTester tester, String id) async {
  await openAddress(tester, RoutePaths.account);
  // To the middle of the screen, clear of the glass header.
  await Scrollable.ensureVisible(tester.element(keyed('account-down-$id')), alignment: 0.5);
  await tester.pumpAndSettle();
}

/// A seller's side that hands back one winner for any listing: an auction that closed with a winner.
class _AuctionWon implements ListingSalesApi {
  final List<String> said = <String>[];

  @override
  Future<SaleCandidatesAnswer> candidates(String listingId) async =>
      const SaleCandidatesAnswer(<SaleCandidate>[SaleCandidate(studentId: 's4', username: 'yaakov.hersh')]);

  @override
  Future<ListingSaleAnswer> sale(String listingId) async =>
      ListingSaleAnswer(ListingSale(listingId: listingId, locked: false));

  @override
  Future<Outcome> setSale(String listingId, SaleOutcome outcome, {String? buyerId}) async {
    said.add('$listingId ${outcome.name} $buyerId');
    return const Succeeded();
  }
}

void main() {
  setUpAll(loadRealFontOnPhone);

  group('the practice data', () {
    test('the sales, listings, chats, rating and ask all agree', () async {
      final ProviderContainer k = await makeContainer(signedIn: true);
      final Listing fridge = k.read(listingByIdProvider(demoBoughtListingId))!;
      expect(fridge.title, demoBoughtListingTitle);
      expect(fridge.seller.id, demoBoughtSellerId);
      expect(fridge.isAvailable, isFalse);
      final Listing jacket = k.read(listingByIdProvider(demoRatedSaleListingId))!;
      expect(jacket.title, demoRatedSaleListingTitle);
      expect(jacket.seller.id, demoStudentId);
      expect(jacket.isAvailable, isFalse);
      expect(k.read(listingByIdProvider(demoShelfListingId))!.title, demoShelfListingTitle);

      // Each practice chat is the demo student's, about the right listing, and both wrote in it.
      final List<Conversation> chats = k.read(messagesStoreProvider);
      for (final String id in <String>[demoBoughtChatId, demoRatedSaleChatId, ...demoShelfChatIds]) {
        final Conversation chat = chats.firstWhere((Conversation x) => x.id == id && x.ownerId == demoStudentId);
        expect(chat.subject.kind, ChatSubjectKind.item);
        expect(k.read(listingByIdProvider(chat.subject.id))!.title, chat.subject.title, reason: id);
        expect(chat.messages.map((m) => m.senderId).toSet(), <String>{demoStudentId, chat.peerId}, reason: id);
      }

      // The jacket's rating by its buyer locks it; the fridge's ask waits in the demo student's bell.
      final Rating rated = k.read(ratingsStoreProvider).firstWhere((Rating r) => r.basis == RatingBasis.sale);
      expect(rated.raterId, demoRatedSaleBuyerId);
      expect(rated.ratedId, demoStudentId);
      expect(rated.bountyId, demoRatedSaleListingId);
      expect(rated.basedOnTitle, demoRatedSaleListingTitle);
      expect(k.read(ratingSummaryProvider(demoStudentId))!.words, '4.7 from 3 students', reason: 'still three');
      final AppNotification ask = k
          .read(notificationsStoreProvider)
          .firstWhere((AppNotification n) => isSaleAsk(n, studentId: demoStudentId, listingId: demoBoughtListingId));
      expect(ask.title, 'Chaim Weinberg marked “Mini fridge, 3.2 cu ft” as sold to you');
      expect(ask.body, 'How did it go?');
      expect(ask.route, RoutePaths.chatRateSeller(demoBoughtChatId, demoBoughtListingId));
    });
  });

  group('the seller\'s side, demo answers', () {
    test('who may be named: the two students who both wrote, the most recent chat first; nobody for another\'s',
        () async {
      final ProviderContainer k = await makeContainer(signedIn: true);
      final SaleCandidatesAnswer shelf = await k.read(listingSalesApiProvider).candidates(demoShelfListingId);
      expect(shelf.candidates.map((SaleCandidate x) => x.username), <String>[usernameOf('s6'), usernameOf('s2')]);
      final SaleCandidatesAnswer theirs = await k.read(listingSalesApiProvider).candidates('t1');
      expect(theirs.problem, isA<NotAllowed>());
    });

    test('the rules: up first, a student from the list only, locked once rated; a new buyer is asked, the old loses '
        'the ask', () async {
      final ProviderContainer k = await makeContainer(signedIn: true);
      final ListingSalesApi api = k.read(listingSalesApiProvider);
      expect(
        await api.setSale(demoShelfListingId, SaleOutcome.didNotSell),
        isNotAllowed('Take the listing down first; then say who bought it.'),
      );
      await k.read(listingWritesProvider).remove(demoShelfListingId);
      expect(await api.setSale(demoShelfListingId, SaleOutcome.soldToStudent, buyerId: 's5'), isA<Invalid>());
      expect(await api.setSale(demoShelfListingId, SaleOutcome.soldToStudent), isA<Invalid>());

      expect(await api.setSale(demoShelfListingId, SaleOutcome.soldToStudent, buyerId: 's2'), isA<Succeeded>());
      bool asked(String who) => k
          .read(notificationsStoreProvider)
          .any((AppNotification n) => isSaleAsk(n, studentId: who, listingId: demoShelfListingId));
      expect(asked('s2'), isTrue);
      expect(k.read(notificationsStoreProvider).where((AppNotification n) => n.recipientId == 's2').last.title,
          'Yoni Adler marked “Bookshelf, 3-tier, white” as sold to you');
      // Corrected to the other student: the first loses the ask, the second gets it.
      expect(await api.setSale(demoShelfListingId, SaleOutcome.soldToStudent, buyerId: 's6'), isA<Succeeded>());
      expect(asked('s2'), isFalse);
      expect(asked('s6'), isTrue);
      final ListingSale now = (await api.sale(demoShelfListingId)).sale!;
      expect(saleLineWords(now), 'Sold to ${usernameOf('s6')}');
      expect(now.locked, isFalse);

      // The jacket: its buyer rated, so it is locked.
      final ListingSale jacket = (await api.sale(demoRatedSaleListingId)).sale!;
      expect(jacket.locked, isTrue);
      expect(saleLineWords(jacket), 'Sold to ${usernameOf(demoRatedSaleBuyerId)}');
      expect(
        saleLockedWords(jacket),
        '${usernameOf(demoRatedSaleBuyerId)} rated you for this sale, so it can no longer be\u00A0changed.',
      );
      expect(
        await api.setSale(demoRatedSaleListingId, SaleOutcome.didNotSell),
        isNotAllowed('Your buyer has rated you for this sale, so it can no longer be changed.'),
      );

      // No connection: it says so.
      k.read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
      expect(await api.setSale(demoShelfListingId, SaleOutcome.didNotSell), isA<Failed>());
    });

    test('the words of each line', () {
      expect(saleLineWords(const ListingSale(listingId: 'x', locked: false)), 'Did it sell?');
      expect(
        saleLineWords(const ListingSale(listingId: 'x', locked: false, outcome: SaleOutcome.soldToSomeoneElse)),
        'Sold. No buyer named.',
      );
      expect(
        saleLineWords(const ListingSale(listingId: 'x', locked: false, outcome: SaleOutcome.didNotSell)),
        'Did not sell',
      );
    });
  });

  group('the buyer\'s side, demo answers', () {
    test('the named buyer may rate; rating replaces the earlier one, tells the seller and ends the ask', () async {
      final ProviderContainer k = await makeContainer(signedIn: true);
      // The app keeps the notifications from its start (the bell and the banner read them); so does this test.
      k.read(notificationsStoreProvider);
      final SellerRatingsApi api = k.read(sellerRatingsApiProvider);
      final SellerRatingStatus before =
          ((await api.status(demoBoughtListingId)) as SellerRatingLoaded).status;
      expect(before.mayRate, isTrue);
      expect(before.isBuyer, isTrue);
      expect(before.sellerName, nameOf(demoBoughtSellerId));
      expect(before.mine, isNull);

      expect(await api.rate(demoBoughtListingId, stars: 0), isA<Invalid>());
      expect(await api.rate(demoBoughtListingId, stars: 4, body: 'Cold and clean.'), isA<Succeeded>());
      final SellerRatingStatus after = ((await api.status(demoBoughtListingId)) as SellerRatingLoaded).status;
      expect(after.mine, const MyRatingOfSeller(stars: 4, body: 'Cold and clean.'));
      final Rating saved = k.read(ratingsStoreProvider.notifier).between(demoStudentId, demoBoughtSellerId)!;
      expect(saved.basis, RatingBasis.sale);
      expect(saved.bountyId, demoBoughtListingId);
      expect(
        k.read(notificationsStoreProvider).any(
              (AppNotification n) => isSaleAsk(n, studentId: demoStudentId, listingId: demoBoughtListingId),
            ),
        isFalse,
        reason: 'the ask is answered',
      );
      final AppNotification told = k
          .read(notificationsStoreProvider)
          .lastWhere((AppNotification n) => n.recipientId == demoBoughtSellerId);
      expect(told.title, studentRatedTitle);
      expect(told.body, '4 stars, Very good · for the sale of “Mini fridge, 3.2 cu ft”');
      expect(told.route, RoutePaths.myRatings);
    });

    test('nobody else: the seller, another student, a listing with no sale', () async {
      final ProviderContainer k = await makeContainer(signedIn: true);
      final SellerRatingsApi api = k.read(sellerRatingsApiProvider);
      final SellerRatingStatus own = ((await api.status(demoRatedSaleListingId)) as SellerRatingLoaded).status;
      expect(own.refusal, SellerRateRefusal.self);
      expect(own.isBuyer, isFalse);
      final SellerRatingStatus none = ((await api.status('t1')) as SellerRatingLoaded).status;
      expect(none.isBuyer, isFalse);
      expect(
        await api.rate('t1', stars: 5),
        isNotAllowed(sellerRateRefusalWords(SellerRateRefusal.notBuyer)),
      );
    });

    test('staff removed the buyer\'s rating of the seller: it says so with the reason, and cannot be given again',
        () async {
      final ProviderContainer k = await makeContainer(signedIn: true);
      final SellerRatingsApi api = k.read(sellerRatingsApiProvider);
      await api.rate(demoBoughtListingId, stars: 1);
      k.read(ratingsStoreProvider.notifier).remove(
            personRatingId(demoStudentId, demoBoughtSellerId),
            reason: 'Rude words',
            by: 'lander.staff',
            at: testNow,
          );
      final SellerRatingStatus s = ((await api.status(demoBoughtListingId)) as SellerRatingLoaded).status;
      expect(s.refusal, SellerRateRefusal.removed);
      expect(s.isBuyer, isTrue);
      expect(s.removedReason, 'Rude words');
      expect(
        sellerRatingRemovedWords(s.sellerName, s.removedReason),
        'Staff removed your rating of Chaim Weinberg: Rude words. You cannot rate them again.',
      );
      expect(await api.rate(demoBoughtListingId, stars: 5), isA<NotAllowed>());
    });

    test('what a rating was for, in the ratings about a student and the staff\'s list', () async {
      expect(basisWords(RatingBasis.sale, 'Mini fridge'), 'For the sale of “Mini fridge”');
      expect(basisWords(RatingBasis.sale, null), 'For a sale');
      expect(basisTitleWords(RatingBasis.sale, null), 'A sale');
      final RatingRow row = RatingRow(
        id: 'r',
        collegeId: 'c',
        collegeName: 'Lander',
        stars: 4,
        createdAt: testNow,
        updatedAt: testNow,
        ratedUsername: 'yoni.adler',
        basedOnTitle: 'Rain jacket, size M',
        basis: RatingBasis.sale,
      );
      expect(ratingForWords(row), 'For the sale of “Rain jacket, size M”');
    });
  });

  group('on the phone', () {
    testOnPhone('taking the bookshelf down asks "Did it sell?" with both names; the choice shows in My listings with '
        'Change', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await deleteListing(tester, demoShelfListingId);
      expect(find.byType(DidItSellSheet), findsOneWidget);
      expect(wordsOf(tester, 'sale-title'), 'Did it sell?');
      expect(find.text(usernameOf('s6')), findsOneWidget);
      expect(find.text(usernameOf('s2')), findsOneWidget);
      expect(keyed('sale-choice-someone-else'), findsOneWidget);
      expect(keyed('sale-choice-not-sold'), findsOneWidget);
      expect(c(tester).read(listingByIdProvider(demoShelfListingId))!.isAvailable, isFalse, reason: 'down already');
      await tapKey(tester, 'sale-choice-s6');
      await tapKey(tester, 'sale-save');
      expect(find.byType(DidItSellSheet), findsNothing);
      expect(find.text('Listing deleted. Bookmarks show it as no longer available for 30 days.'), findsOneWidget);

      await openMyListings(tester, demoShelfListingId);
      expect(wordsOf(tester, 'account-sale-$demoShelfListingId'), 'Sold to ${usernameOf('s6')}');
      // Change: the sheet opens with the choice made, and a correction is saved.
      await tapKey(tester, 'account-sale-change-$demoShelfListingId');
      await tapKey(tester, 'sale-choice-not-sold');
      await tapKey(tester, 'sale-save');
      expect(wordsOf(tester, 'account-sale-$demoShelfListingId'), 'Did not sell');
    });

    testOnPhone('"Not now" says nothing: My listings then shows "Did it sell?" where Change goes, and it asks again', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await deleteListing(tester, demoShelfListingId);
      expect(mainSave(tester), isNull, reason: 'Save is grey until a choice is made');
      await tapKey(tester, 'sale-not-now');
      expect(c(tester).read(demoSalesProvider.notifier).of(demoShelfListingId), isNull);
      await openMyListings(tester, demoShelfListingId);
      expect(find.text('Did it sell?'), findsOneWidget);
      await tapKey(tester, 'account-sale-ask-$demoShelfListingId');
      expect(find.byType(DidItSellSheet), findsOneWidget);
      await tapKey(tester, 'sale-choice-someone-else');
      await tapKey(tester, 'sale-save');
      expect(wordsOf(tester, 'account-sale-$demoShelfListingId'), 'Sold. No buyer named.');
    });

    testOnPhone('a refusal lands in plain words under the button, and the take-down stays', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await deleteListing(tester, demoShelfListingId);
      await tapKey(tester, 'sale-choice-s2');
      c(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
      await tapKey(tester, 'sale-save');
      expect(keyed('sale-problem'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      c(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      await tapKey(tester, 'sale-save');
      expect(find.byType(DidItSellSheet), findsNothing);
    });

    testOnPhone('a listing nobody wrote about: no one to name, so it asks only whether it sold', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await deleteListing(tester, 'e9');
      expect(find.byType(DidItSellSheet), findsOneWidget);
      expect(wordsOf(tester, 'sale-intro'), didItSellNobodyIntro);
      expect(find.textContaining('Pick who bought it'), findsNothing);
      expect(find.textContaining('asked to rate you'), findsNothing);
      expect(rowIds(tester, 'sale-choice-'), <String>['someone-else', 'not-sold']);
      expect(find.descendant(of: keyed('sale-choice-someone-else'), matching: find.text(itSoldWords)), findsOneWidget);
      expect(find.text(someoneElseWords), findsNothing);
      await tapKey(tester, 'sale-choice-someone-else');
      await tapKey(tester, 'sale-save');
      expect(find.byType(DidItSellSheet), findsNothing);
    });

    testOnPhone('the sold and locked jacket: "Sold to …", the buyer rated you, and no Change', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await openMyListings(tester, demoRatedSaleListingId);
      expect(wordsOf(tester, 'account-sale-$demoRatedSaleListingId'), 'Sold to ${usernameOf(demoRatedSaleBuyerId)}');
      expect(
        wordsOf(tester, 'account-sale-locked-$demoRatedSaleListingId'),
        '${usernameOf(demoRatedSaleBuyerId)} rated you for this sale, so it can no longer be\u00A0changed.',
      );
      expect(keyed('account-sale-change-$demoRatedSaleListingId'), findsNothing);
      expect(keyed('account-listing-$demoRatedSaleListingId'), findsNothing, reason: 'not among the ones up');
    });

    testOnPhone('the buyer\'s chat: the banner, the sheet, then their rating with Change', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await openAddress(tester, RoutePaths.chat(demoBoughtChatId));
      expect(wordsOf(tester, 'chat-seller-rating-words'), 'You bought this. Rate Chaim\u00A0Weinberg.');
      // The banner sits under the subject chip, and the newest message is not under it.
      expect(tester.getRect(keyed('chat-seller-rating')).top,
          greaterThanOrEqualTo(tester.getRect(keyed('chat-subject')).bottom));
      await tapKey(tester, 'chat-seller-rating-rate');
      expect(wordsOf(tester, 'seller-rate-title'), 'Rate Chaim Weinberg');
      expect(wordsOf(tester, 'seller-rate-who-sees'), rateSellerWhoSeesWords('Chaim Weinberg'));
      expect(keyed('seller-rate-replaces'), findsNothing);
      await tapKey(tester, 'seller-rate-star-4');
      expect(wordsOf(tester, 'seller-rate-stars-words'), '4 stars, Very good');
      await tapKey(tester, 'seller-rate-save');
      expect(find.byType(RateSellerSheet), findsNothing);
      expect(find.text('Rating saved.'), findsOneWidget);
      expect(
        wordsOf(tester, 'chat-seller-rating-words'),
        'You bought this. Your rating of Chaim\u00A0Weinberg: 4 stars, Very good.',
      );
      await tapKey(tester, 'chat-seller-rating-change');
      expect(wordsOf(tester, 'seller-rate-title'), 'Change your rating of Chaim Weinberg');
      expect(wordsOf(tester, 'seller-rate-replaces'), 'This replaces your earlier rating of Chaim Weinberg.');
    });

    testOnPhone('a buyer who rated the seller before for something else is told the new rating replaces it', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      c(tester).read(ratingsStoreProvider.notifier).add(
            Rating(raterId: demoStudentId, ratedId: demoBoughtSellerId, stars: 2, bountyId: 'lf-1', at: appTestNow),
          );
      await openAddress(tester, RoutePaths.chat(demoBoughtChatId));
      await tapKey(tester, 'chat-seller-rating-change');
      expect(keyed('seller-rate-replaces'), findsOneWidget);
    });

    // Browser run of 2026-12-17: with an earlier rating of the seller the ask's address showed only the banner.
    testOnPhone('the ask\'s address opens the sheet for a buyer who rated the seller before, as "Change your rating"', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      c(tester).read(ratingsStoreProvider.notifier).add(
            Rating(raterId: demoStudentId, ratedId: demoBoughtSellerId, stars: 4, bountyId: 'lf-1', at: appTestNow),
          );
      await openAddress(tester, RoutePaths.chatRateSeller(demoBoughtChatId, demoBoughtListingId));
      expect(find.byType(RateSellerSheet), findsOneWidget);
      expect(wordsOf(tester, 'seller-rate-title'), 'Change your rating of Chaim Weinberg');
    });

    // Audit of 2026-12-17: the ask was noted as used by the banner, so a banner built afresh on the same page (the
    // window changing between a laptop's and a phone's) opened the sheet a second time.
    testOnDesktop('the ask opens the sheet once per page: closed, it does not come back when the banner is rebuilt', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await useWindow(tester, const Size(1280, 800));
      await openAddress(tester, RoutePaths.chatRateSeller(demoBoughtChatId, demoBoughtListingId));
      expect(find.byType(RateSellerSheet), findsOneWidget);
      await tapKey(tester, 'seller-rate-cancel');
      expect(find.byType(RateSellerSheet), findsNothing);
      for (final Size window in <Size>[const Size(800, 900), const Size(1280, 800)]) {
        await useWindow(tester, window);
        await tester.pumpAndSettle();
        expect(keyed('chat-seller-rating'), findsOneWidget, reason: 'the banner, built again at ${window.width}');
        expect(find.byType(RateSellerSheet), findsNothing, reason: 'not opened again at ${window.width}');
      }
    });

    testOnPhone('no banner for anyone who is not the buyer: the seller\'s own chats, and a chat about a service', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      for (final String id in <String>[demoRatedSaleChatId, ...demoShelfChatIds]) {
        await openAddress(tester, RoutePaths.chat(id));
        expect(keyed('chat-seller-rating'), findsNothing, reason: id);
      }
      await pumpApp(tester, sessionId: demoOwnerId);
      await openAddress(tester, RoutePaths.chat('chat-demo-6'));
      expect(keyed('chat-seller-rating'), findsNothing);
    });

    testOnPhone('the ask in the bell opens the chat with the rating sheet', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await openAddress(tester, RoutePaths.notifications);
      await tester.tap(find.text('Chaim Weinberg marked “Mini fridge, 3.2 cu ft” as sold to you'));
      await tester.pumpAndSettle();
      expect(find.byType(RateSellerSheet), findsOneWidget);
      expect(keyed('chat-seller-rating'), findsOneWidget);
    });

    testOnPhone('staff removed the buyer\'s rating: the banner says so with the reason, and offers nothing to press', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      final ProviderContainer k = c(tester);
      await k.read(sellerRatingsApiProvider).rate(demoBoughtListingId, stars: 1);
      k.read(ratingsStoreProvider.notifier).remove(
            personRatingId(demoStudentId, demoBoughtSellerId),
            reason: 'Rude words',
            by: 'lander.staff',
            at: appTestNow,
          );
      await openAddress(tester, RoutePaths.chat(demoBoughtChatId));
      expect(
        wordsOf(tester, 'chat-seller-rating-words'),
        'Staff removed your rating of Chaim\u00A0Weinberg: Rude words. You cannot rate them again.',
      );
      expect(keyed('chat-seller-rating-rate'), findsNothing);
      expect(keyed('chat-seller-rating-change'), findsNothing);
    });

    testOnPhone('the listing\'s page shows the same banner to its buyer, and none on a listing that is up', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await openAddress(tester, RoutePaths.listing(demoBoughtListingId));
      await Scrollable.ensureVisible(tester.element(keyed('detail-bought')), alignment: 0.5);
      await tester.pumpAndSettle();
      expect(wordsOf(tester, 'detail-bought-words'), 'You bought this. Rate Chaim\u00A0Weinberg.');
      await tapKey(tester, 'detail-bought-rate');
      expect(find.byType(RateSellerSheet), findsOneWidget);
      await tapKey(tester, 'seller-rate-cancel');
      await openAddress(tester, RoutePaths.listing('t1'));
      expect(find.byKey(const Key('detail-bought')), findsNothing, reason: 'the page on top shows none');
    });

    testOnPhone('"Ratings about you" says what the sale was', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await openAddress(tester, RoutePaths.myRatings);
      expect(find.text('For the sale of “Rain jacket, size M”', skipOffstage: false), findsOneWidget);
    });

    testOnPhone('an auction that closed with a winner: the one thing to say is the hand-over', (
      WidgetTester tester,
    ) async {
      final _AuctionWon sales = _AuctionWon();
      await pumpApp(tester, signedIn: true, overrides: <Override>[listingSalesApiProvider.overrideWithValue(sales)]);
      final Outcome posted = await c(tester).read(listingWritesProvider).post(
            const ListingDraft(title: 'Desk chair', categorySlug: 'other', format: SaleFormat.auction, priceText: '10'),
          );
      final String id = (posted as Succeeded).id!;
      await deleteListing(tester, id);
      expect(wordsOf(tester, 'sale-title'), 'Did you hand it over?');
      expect(wordsOf(tester, 'sale-intro'), handedOverIntro('yaakov.hersh'));
      expect(keyed('sale-choice-someone-else'), findsNothing);
      expect(find.text('Not yet'), findsOneWidget);
      await tapKey(tester, 'sale-save');
      expect(sales.said, <String>['$id soldToStudent s4']);
    });

    for (final Phone phone in <Phone>[bigPhone, shortPhone]) {
      testOnPhone('"Did it sell?" at ${phone.name}: as tall as what it holds, nothing cut', (
        WidgetTester tester,
      ) async {
        await pumpApp(tester, signedIn: true);
        await usePhone(tester, phone);
        await deleteListing(tester, demoShelfListingId);
        final double blank = panelOf(tester, 'sale-not-now').bottom - tester.getRect(keyed('sale-not-now')).bottom;
        expect(blank, inInclusiveRange(phone == shortPhone ? shortPhoneLeast : 60, 110));
        expect(cutIn(find.byType(DidItSellSheet)), isEmpty);
        for (final String key in <String>['sale-title', 'sale-choice-s2', 'sale-choice-not-sold', 'sale-save']) {
          expect(await reachable(tester, key, 'sale-not-now'), isTrue, reason: key);
        }
      });

      testOnPhone('the seller\'s rating sheet at ${phone.name}, keyboard down and up', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await usePhone(tester, phone);
        await openAddress(tester, RoutePaths.chatRateSeller(demoBoughtChatId, demoBoughtListingId));
        expect(find.byType(RateSellerSheet), findsOneWidget);
        final double blank =
            panelOf(tester, 'seller-rate-cancel').bottom - tester.getRect(keyed('seller-rate-cancel')).bottom;
        // Since the simulator review of 2026-12-17: one margin under "Cancel", as the confirm sheets end.
        expect(blank, closeTo(24, 1));
        expect(cutIn(find.byType(RateSellerSheet)), isEmpty);
        for (final String key in <String>[
          'seller-rate-title',
          'seller-rate-text',
          'seller-rate-count',
          'seller-rate-save',
          'seller-rate-cancel',
        ]) {
          expect(await reachable(tester, key, 'seller-rate-cancel'), isTrue, reason: key);
        }
        await tester.tap(keyed('seller-rate-text'));
        await keyboard(tester, phone);
        final Rect up = readableOf(tester, 'seller-rate-cancel');
        expect(up.bottom, lessThanOrEqualTo(phone.size.height - phone.keyboard + 0.5), reason: 'above the keyboard');
        for (final String key in <String>['seller-rate-text', 'seller-rate-count', 'seller-rate-save']) {
          final Rect it = tester.getRect(keyed(key));
          expect(it.top, greaterThanOrEqualTo(up.top - 0.5), reason: '$key in view with the keyboard up');
          expect(it.bottom, lessThanOrEqualTo(up.bottom + 0.5), reason: '$key in view with the keyboard up');
        }
        expect(cutIn(find.byType(RateSellerSheet)), isEmpty);
        expect(await reachable(tester, 'seller-rate-title', 'seller-rate-cancel'), isTrue);
      });
    }
  });

  group('in a laptop\'s window', () {
    for (final Size size in <Size>[const Size(1024, 768), laptopWindow]) {
      testOnDesktop('"Did it sell?" is a dialog at ${size.width.round()} wide', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await useWindow(tester, size);
        await deleteListing(tester, demoShelfListingId);
        expect(find.byType(DidItSellSheet), findsOneWidget);
        expect(tester.widget(keyed('sale-save')), isA<DeskButton>());
        expect(cutIn(find.byType(DidItSellSheet)), isEmpty);
        final Rect dialog = tester.getRect(find.byType(DidItSellSheet));
        expect(dialog.width, lessThan(size.width), reason: 'in the middle of the window');
        await click(tester, 'sale-choice-s2');
        await click(tester, 'sale-save');
        expect(find.byType(DidItSellSheet), findsNothing);
      });

      testOnDesktop('the seller\'s rating sheet is a dialog at ${size.width.round()} wide', (
        WidgetTester tester,
      ) async {
        await pumpApp(tester, signedIn: true);
        await useWindow(tester, size);
        await openAddress(tester, RoutePaths.chatRateSeller(demoBoughtChatId, demoBoughtListingId));
        expect(find.byType(RateSellerSheet), findsOneWidget);
        expect(tester.widget(keyed('seller-rate-save')), isA<DeskButton>());
        expect(cutIn(find.byType(RateSellerSheet)), isEmpty);
        await click(tester, 'seller-rate-star-5');
        await click(tester, 'seller-rate-save');
        expect(
          wordsOf(tester, 'chat-seller-rating-words'),
          'You bought this. Your rating of Chaim\u00A0Weinberg: 5 stars, Excellent.',
        );
      });
    }
  });
}

/// The main button of the open "Did it sell?" sheet on a phone, or null while it is grey.
VoidCallback? mainSave(WidgetTester tester) => tester.widget<MainButton>(keyed('sale-save')).onPressed;

/// Matches a refusal with exactly [reason].
Matcher isNotAllowed(String reason) => isA<NotAllowed>().having((NotAllowed n) => n.reason, 'reason', reason);
