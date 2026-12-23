// The fixes from the sale ratings' phone review (iPhone 17 Pro Max, 440 x 956, keyboard 344 tall; and a short phone,
// 375 x 667, keyboard 291 tall):
//   S1 "Ratings about you" says a rating comes from a Looking For request or a sale;
//   S2 a deleted listing's page speaks to whoever is looking: its seller, a student who bookmarked it, its buyer (never
//      told it cannot be bought), anyone else from a chat;
//   S3 a glass sheet the keyboard took up, dragged back down, closes the keyboard and rests with everything in view
//      (the service rating sheet, the seller rating sheet, the staff's Remove sheet);
//   S4 "Did it sell?" with nobody to name says so and asks only whether it sold;
//   S5 the bell's ask has the item's title in curly quotes;
//   S6 the seller rating sheet's sentence keeps "them too." together;
//   S7 the buyer's banner keeps the seller's name on one line, in the chat and on the listing's page;
//   S8 "Rating saved." in the chat floats above the message box and Send;
//   S9 My listings: Change at the row's right end where Edit is, the same spacing on its row and the locked one, and
//      the locked line says why nothing can be changed;
//   S10 the listing page's banner lines up with the seller's panel, and the deleted rows' chip says "Deleted".
//
// The words are drawn in Roboto (support/real_font.dart), so "on one line" means what a reader would see.
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/badge.dart';
import 'package:lcm/features/account/presentation/ratings_about_me_screen.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/presentation/rate_seller_sheet.dart';
import 'package:lcm/features/businesses/presentation/rate_service_sheet.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/did_it_sell_sheet.dart';
import 'package:lcm/features/listings/presentation/listing_detail_screen.dart';
import 'package:lcm/features/notifications/data/rating_notifications.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';
import 'ratings_phone_review_test.dart' show Phone, bigPhone, cutIn, keyboard, keyed, panelOf, shortPhone, usePhone;

String wordsOf(WidgetTester tester, String key) => tester.widget<Text>(keyed(key)).data!;

/// True when [part] of the words drawn under [where] sits on one line.
bool onOneLine(WidgetTester tester, Finder where, String part) {
  final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: where, matching: find.byType(RichText)).first,
  );
  final String text = paragraph.text.toPlainText();
  final int at = text.indexOf(part);
  expect(at, greaterThanOrEqualTo(0), reason: '"$part" is in "$text"');
  final List<TextBox> boxes =
      paragraph.getBoxesForSelection(TextSelection(baseOffset: at, extentOffset: at + part.length));
  return boxes.every((TextBox b) => (b.top - boxes.first.top).abs() < 1);
}

/// Opens the edit form of the demo student's listing [id] and deletes it: "Did it sell?" opens next.
Future<void> deleteListing(WidgetTester tester, String id) async {
  await openAddress(tester, RoutePaths.editListing(id));
  await tapKey(tester, 'post-delete');
  await tapKey(tester, 'delete-confirm');
}

/// Opens the Account page with the deleted row of [id] in the middle of the screen.
Future<void> openMyListings(WidgetTester tester, String id) async {
  await openAddress(tester, RoutePaths.account);
  await Scrollable.ensureVisible(tester.element(keyed('account-down-$id')), alignment: 0.5);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRealFontOnPhone);

  group('S1 "Ratings about you"', () {
    testOnPhone('says a rating comes from a Looking For request or a sale, over a rating for a sale', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await openAddress(tester, RoutePaths.myRatings);
      expect(
        myRatingsNoteWords,
        'Each rating comes from a student you helped with a Looking For request or sold something to. Report one '
        'that breaks the rules: college staff decide.',
      );
      expect(find.text(myRatingsNoteWords, skipOffstage: false), findsOneWidget);
      expect(find.text('For the sale of “Rain jacket, size M”', skipOffstage: false), findsOneWidget);
    });
  });

  group('S2 a deleted listing\'s page, by who is looking', () {
    testOnPhone('its seller: he deleted it, and how many days until it is gone for good', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await openAddress(tester, RoutePaths.listing(demoRatedSaleListingId, from: 'account'));
      final String words = wordsOf(tester, 'detail-unavailable-words');
      expect(words, matches(RegExp(r'^You deleted this listing\. It is gone for good in \d+ days\.$')));
      expect(words, isNot(contains('bookmarks')));
    });

    testOnPhone('its buyer, from the chat: deleted, opens from the chat for N days; never "cannot be bought"', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      await openAddress(tester, RoutePaths.listing(demoBoughtListingId));
      final String words = wordsOf(tester, 'detail-unavailable-words');
      expect(words, matches(RegExp(r'^The seller deleted this listing\. It opens from your chat for \d+ more days, '
          r'then it is gone for good\.$')));
      expect(words, isNot(contains('bought')));
      expect(words, isNot(contains('bookmarks')));
      // The buyer's own banner is under the seller, as before.
      expect(keyed('detail-bought'), findsOneWidget);
    });

    testOnPhone('its buyer who bookmarked it too: bookmarks and chat, still never "cannot be bought"', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true);
      containerOf(tester).read(savedListingIdsProvider.notifier).toggle(demoBoughtListingId);
      await openAddress(tester, RoutePaths.listing(demoBoughtListingId));
      final String words = wordsOf(tester, 'detail-unavailable-words');
      expect(words, unavailableWords(UnavailableViewer.bookmarkedBuyer, 28));
      expect(words, isNot(contains('bought')));
    });

    testOnPhone('a student who bookmarked it and is not its buyer: as before', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoOwnerId);
      containerOf(tester).read(savedListingIdsProvider.notifier).toggle(demoBoughtListingId);
      await openAddress(tester, RoutePaths.listing(demoBoughtListingId));
      expect(wordsOf(tester, 'detail-unavailable-words'), unavailableWords(UnavailableViewer.bookmarked, 28));
      expect(keyed('detail-bought'), findsNothing);
    });

    testOnPhone('anyone else who opens it (a chat partner): deleted, opens from the chat', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoOwnerId);
      await openAddress(tester, RoutePaths.listing(demoBoughtListingId));
      expect(wordsOf(tester, 'detail-unavailable-words'), unavailableWords(UnavailableViewer.fromChat, 28));
    });

    test('the words, one day left and many', () {
      expect(unavailableWords(UnavailableViewer.seller, 1), 'You deleted this listing. It is gone for good in 1 day.');
      expect(
        unavailableWords(UnavailableViewer.seller, 12),
        'You deleted this listing. It is gone for good in 12 days.',
      );
      expect(
        unavailableWords(UnavailableViewer.bookmarked, 28),
        'The seller deleted this listing, so it cannot be messaged, bid on or bought. It stays in your bookmarks for '
        '28 more days, then it is gone for good.',
      );
      expect(
        unavailableWords(UnavailableViewer.fromChat, 1),
        'The seller deleted this listing. It opens from your chat for 1 more day, then it is gone for good.',
      );
      for (final UnavailableViewer v in <UnavailableViewer>[
        UnavailableViewer.bookmarkedBuyer,
        UnavailableViewer.bookmarkedChecking,
        UnavailableViewer.fromChat,
      ]) {
        expect(unavailableWords(v, 5), isNot(contains('bought')), reason: '$v');
      }
    });
  });

  group('S3 a sheet the keyboard took up, dragged down, closes the keyboard', () {
    /// Drags the open sheet down by its handle as far as the keyboard took it up ([restingTop] is where it rested
    /// before), lets it settle, then has the screen report the keyboard gone (as an iPhone does once the box lets go
    /// of it), and checks every part of the sheet is on the screen.
    Future<void> dragDownAndCheck(
      WidgetTester tester,
      Phone phone, {
      required double restingTop,
      required String insideKey,
      required List<String> keys,
    }) async {
      expect(tester.testTextInput.isVisible, isTrue, reason: 'the keyboard is up');
      final double raisedTop = panelOf(tester, insideKey).top;
      expect(raisedTop, lessThanOrEqualTo(restingTop), reason: 'the keyboard took it up (a little on a short phone)');
      final double down = math.max(60, restingTop - raisedTop);
      await tester.dragFrom(Offset(phone.size.width / 2, raisedTop + 8), Offset(0, down));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse, reason: 'dragged down, the keyboard is told to go');
      expect(FocusManager.instance.primaryFocus?.context?.widget, isNot(isA<EditableText>()));
      await keyboard(tester, phone, up: false);
      await tester.pumpAndSettle();
      final Rect panel = panelOf(tester, insideKey);
      expect(panel.top, closeTo(restingTop, 1), reason: 'it rests where it rested before the keyboard');
      for (final String key in keys) {
        final Rect it = tester.getRect(keyed(key));
        expect(it.top, greaterThanOrEqualTo(panel.top - 0.5), reason: key);
        expect(it.bottom, lessThanOrEqualTo(phone.size.height + 0.5), reason: '$key on the screen');
        expect(it.bottom, lessThanOrEqualTo(panel.bottom + 0.5), reason: '$key inside the sheet');
      }
    }

    for (final Phone phone in <Phone>[bigPhone, shortPhone]) {
      testOnPhone('the service rating sheet at ${phone.name}', (WidgetTester tester) async {
        await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow, mode: GlassMode.frosted);
        await usePhone(tester, phone);
        await openAddress(tester, RoutePaths.rateService('b01'));
        expect(find.byType(RateServiceSheet), findsOneWidget);
        final double resting = panelOf(tester, 'rate-title').top;
        await tester.tap(keyed('rate-text'));
        await keyboard(tester, phone);
        await dragDownAndCheck(
          tester,
          phone,
          restingTop: resting,
          insideKey: 'rate-title',
          keys: <String>['rate-save', 'rate-cancel'],
        );
      });

      testOnPhone('the seller rating sheet at ${phone.name}', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true, mode: GlassMode.frosted);
        await usePhone(tester, phone);
        await openAddress(tester, RoutePaths.chatRateSeller(demoBoughtChatId, demoBoughtListingId));
        expect(find.byType(RateSellerSheet), findsOneWidget);
        final double resting = panelOf(tester, 'seller-rate-title').top;
        await tester.tap(keyed('seller-rate-text'));
        await keyboard(tester, phone);
        await dragDownAndCheck(
          tester,
          phone,
          restingTop: resting,
          insideKey: 'seller-rate-title',
          keys: <String>['seller-rate-save', 'seller-rate-cancel'],
        );
      });

      testOnPhone('the staff\'s Remove sheet at ${phone.name}', (WidgetTester tester) async {
        await pumpApp(tester, sessionId: demoStaffId, clock: () => dashNow, mode: GlassMode.frosted);
        await tapKey(tester, 'admin-open-staff');
        await usePhone(tester, phone);
        await scrollAndTap(tester, 'dash-rating-remove-rating-29');
        final double resting = panelOf(tester, 'dash-remove-rating-title').top;
        await tester.tap(keyed('dash-remove-rating-reason'));
        await keyboard(tester, phone);
        await dragDownAndCheck(
          tester,
          phone,
          restingTop: resting,
          insideKey: 'dash-remove-rating-title',
          keys: <String>['dash-remove-rating-confirm', 'dash-remove-rating-cancel'],
        );
      });
    }
  });

  group('S4 "Did it sell?" with nobody to name', () {
    for (final Phone phone in <Phone>[bigPhone, shortPhone]) {
      testOnPhone('at ${phone.name}: says so, asks only whether it sold, nothing cut', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await usePhone(tester, phone);
        await deleteListing(tester, 'e9');
        expect(find.byType(DidItSellSheet), findsOneWidget);
        expect(
          wordsOf(tester, 'sale-intro'),
          'Nobody chatted with you about this listing on LCM, so there is no one to name. Just say whether it sold.',
        );
        expect(find.text(itSoldWords), findsOneWidget);
        expect(find.text(didNotSellWords), findsOneWidget);
        expect(cutIn(find.byType(DidItSellSheet)), isEmpty);
        for (final String key in <String>['sale-title', 'sale-intro', 'sale-save', 'sale-not-now']) {
          expect(tester.getRect(keyed(key)).bottom, lessThanOrEqualTo(phone.size.height), reason: key);
        }
      });
    }
  });

  group('S5 the bell\'s ask', () {
    testOnPhone('the item\'s title is in curly quotes', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await openAddress(tester, RoutePaths.notifications);
      expect(saleAskTitle('Chaim Weinberg', 'Mini fridge, 3.2 cu ft'),
          'Chaim Weinberg marked “Mini fridge, 3.2 cu ft” as sold to you');
      expect(find.text('Chaim Weinberg marked “Mini fridge, 3.2 cu ft” as sold to you', skipOffstage: false),
          findsOneWidget);
    });
  });

  group('S6 and S7: the last two words, and a name, kept together', () {
    for (final Phone phone in <Phone>[bigPhone, shortPhone]) {
      testOnPhone('at ${phone.name}: the sheet keeps "them too." together; the banner keeps the seller\'s name whole '
          'in the chat and on the listing\'s page', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await usePhone(tester, phone);
        await openAddress(tester, RoutePaths.chatRateSeller(demoBoughtChatId, demoBoughtListingId));
        expect(wordsOf(tester, 'seller-rate-who-sees'), endsWith('College staff can see them too.'));
        expect(onOneLine(tester, keyed('seller-rate-who-sees'), 'them too.'), isTrue);
        await tapInSheet(tester, 'seller-rate-star-5');
        await tapInSheet(tester, 'seller-rate-save');
        await toastGone(tester);
        const String name = 'Chaim Weinberg';
        const String rated = 'You bought this. Your rating of $name: 5 stars, Excellent.';
        expect(wordsOf(tester, 'chat-seller-rating-words'), rated);
        expect(onOneLine(tester, keyed('chat-seller-rating-words'), name), isTrue);
        await openAddress(tester, RoutePaths.listing(demoBoughtListingId));
        await Scrollable.ensureVisible(tester.element(keyed('detail-bought')), alignment: 0.5);
        await tester.pumpAndSettle();
        expect(wordsOf(tester, 'detail-bought-words'), rated);
        expect(onOneLine(tester, keyed('detail-bought-words'), name), isTrue);
      });
    }
  });

  group('S8 "Rating saved." in the chat', () {
    for (final Phone phone in <Phone>[bigPhone, shortPhone]) {
      testOnPhone('at ${phone.name}: it floats clear of the message box and Send', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await usePhone(tester, phone);
        await openAddress(tester, RoutePaths.chatRateSeller(demoBoughtChatId, demoBoughtListingId));
        await tapInSheet(tester, 'seller-rate-star-4');
        await tapInSheet(tester, 'seller-rate-save');
        final Rect toast = tester.getRect(find.text('Rating saved.'));
        final double composerTop =
            math.min(tester.getRect(keyed('chat-box')).top, tester.getRect(keyed('chat-send')).top);
        // The toast's words, its own 12-point padding under them, and some air above the box.
        expect(toast.bottom + 12, lessThanOrEqualTo(composerTop - 4), reason: 'above the message box and Send');
        await toastGone(tester);
      });
    }
  });

  group('S9 and S10: My listings\' deleted rows', () {
    for (final Phone phone in <Phone>[bigPhone, shortPhone]) {
      testOnPhone('at ${phone.name}: Change where Edit is, the same spacing as the locked row, which says why; '
          '"Deleted"', (WidgetTester tester) async {
        await pumpApp(tester, signedIn: true);
        await usePhone(tester, phone);
        await deleteListing(tester, demoShelfListingId);
        await tapKey(tester, 'sale-choice-s6');
        await tapKey(tester, 'sale-save');
        await toastGone(tester);
        await openMyListings(tester, demoShelfListingId);
        // Change at the row's right end, as Edit on the rows that are up.
        final Finder edit = find.byWidgetPredicate(
          (Widget w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('account-edit-'),
          skipOffstage: false,
        );
        expect(edit, findsWidgets);
        final Rect change = tester.getRect(keyed('account-sale-change-$demoShelfListingId'));
        expect(change.right, closeTo(tester.getRect(edit.first).right, 0.5));
        expect(tester.getRect(keyed('account-down-$demoShelfListingId')).right, closeTo(change.right, 0.5));
        // The sale's line sits the same distance under the title on both rows.
        double lineUnderTop(String id) =>
            tester.getRect(keyed('account-sale-$id')).top - tester.getRect(keyed('account-down-$id')).top;
        expect(lineUnderTop(demoShelfListingId), closeTo(lineUnderTop(demoRatedSaleListingId), 0.5));
        expect(
          wordsOf(tester, 'account-sale-locked-$demoRatedSaleListingId'),
          '${demoPersonById(demoRatedSaleBuyerId)!.username} rated you for this sale, so it can no longer be '
          'changed.',
        );
        expect(keyed('account-sale-change-$demoRatedSaleListingId'), findsNothing);
        // The rows' chip says what became of the listing, as the laptop's State column does (P18, 2026-12-20): the
        // jacket sold to Shmuel and the bookshelf just said sold both say "Sold".
        for (final (String id, String word) in <(String, String)>[
          (demoShelfListingId, 'Sold'),
          (demoRatedSaleListingId, 'Sold'),
        ]) {
          expect(
            find.descendant(of: keyed('account-down-$id'), matching: find.byType(LcmBadge)).evaluate().map(
                  (Element e) => (e.widget as LcmBadge).label,
                ),
            <String>[word],
          );
        }
        expect(find.text('Taken down', skipOffstage: false), findsNothing);
        expect(cutIn(keyed('account-down-$demoShelfListingId')), isEmpty);
        expect(cutIn(keyed('account-down-$demoRatedSaleListingId')), isEmpty);
      });
    }

    for (final Phone phone in <Phone>[bigPhone, shortPhone]) {
      testOnPhone('at ${phone.name}: the buyer\'s banner on the listing\'s page lines up with the seller\'s panel', (
        WidgetTester tester,
      ) async {
        await pumpApp(tester, signedIn: true);
        await usePhone(tester, phone);
        await openAddress(tester, RoutePaths.listing(demoBoughtListingId));
        await Scrollable.ensureVisible(tester.element(keyed('detail-bought')), alignment: 0.5);
        await tester.pumpAndSettle();
        final Rect panel =
            tester.getRect(find.descendant(of: keyed('detail-seller'), matching: find.byType(DecoratedBox)).first);
        final Rect banner = tester.getRect(keyed('detail-bought'));
        expect(banner.left, closeTo(panel.left, 0.5));
        expect(banner.right, closeTo(panel.right, 0.5));
      });
    }
  });
}
