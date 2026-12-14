// Unit tests for the drawn pictures: which picture a listing gets, and that a listing always gets the same one.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/demo_listings.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/presentation/tiles/listing_tile.dart';
import 'package:lcm/features/listings/presentation/tiles/tile_look.dart';
import 'package:lcm/features/listings/presentation/tiles/tile_objects.dart';

import '../../support/test_container.dart';

void main() {
  final List<Listing> all = buildDemoListings(testNow);
  Listing byId(String id) => all.firstWhere((Listing l) => l.id == id);
  const CategoryCatalog catalog = CategoryCatalog.builtIn;

  group('which picture', () {
    test('every demo listing matches a rule on purpose: none falls through to its category\'s default', () {
      for (final Listing l in all) {
        final bool sefer = tileRules.first.words.any((String w) => titleHasWord(l.title, w));
        final bool textbook = catalog.familyOf(l.categorySlug) == textbooksCategorySlug;
        expect(
          sefer || textbook || matchingRule(l.title) != null,
          isTrue,
          reason: '"${l.title}" has no picture of its own',
        );
      }
    });

    test('the first rule that matches wins', () {
      // "lamp" comes before "desk" and "usb" in the table.
      expect(subjectOf(byId('p2'), catalog), HandCutSubject(TileObject.lamp));
      // "desk" comes before "chair".
      expect(subjectOf(byId('o1'), catalog), HandCutSubject(TileObject.desk));
      // "folding" comes before "chair".
      expect(subjectOf(byId('o4'), catalog), HandCutSubject(TileObject.foldingChair));
      expect(subjectOf(byId('o5'), catalog), HandCutSubject(TileObject.bicycle));
      // "printer" comes before "desk", so an HP DeskJet is a printer.
      expect(subjectOf(byId('e6'), catalog), HandCutSubject(TileObject.printer));
    });

    test('things that were stock icons are drawn as themselves (review round 2)', () {
      // A hub is a hub with ports and a cable, not a USB symbol.
      expect(subjectOf(byId('e7'), catalog), HandCutSubject(TileObject.hub));
      // Coats, suits, dress shirts and dress shoes each get their own garment, not one hanger.
      expect(subjectOf(byId('c4'), catalog), HandCutSubject(TileObject.coat));
      expect(subjectOf(byId('c1'), catalog), HandCutSubject(TileObject.suitJacket));
      expect(subjectOf(byId('c2'), catalog), HandCutSubject(TileObject.suitJacket));
      expect(subjectOf(byId('c3'), catalog), HandCutSubject(TileObject.dressShirt));
      expect(subjectOf(byId('c5'), catalog), HandCutSubject(TileObject.dressShoe));
      // Housing is a room, a front door or a building, never a key.
      expect(subjectOf(byId('h1'), catalog), HandCutSubject(TileObject.bedroom));
      expect(subjectOf(byId('h2'), catalog), HandCutSubject(TileObject.building));
      expect(subjectOf(byId('h3'), catalog), HandCutSubject(TileObject.door));
      expect(subjectOf(byId('h4'), catalog), HandCutSubject(TileObject.building));
      // No demo listing is drawn as a bare icon any more.
      for (final Listing l in all) {
        expect(subjectOf(l, catalog), isNot(isA<SilhouetteSubject>()), reason: l.title);
      }
    });

    test('a word matches only at its start: "bike" is in "Bikes", not in "motorbike"', () {
      expect(titleHasWord('Two bikes for sale', 'bike'), isTrue);
      expect(titleHasWord('Old motorbike', 'bike'), isFalse);
      expect(titleHasWord('TI-84 Plus', 'ti-84'), isTrue);
      expect(titleHasWord('Air fryer, 4 qt', 'air fryer'), isTrue);
    });

    test('a textbook gets a cover lettered with its course code and its title', () {
      final TileSubject cover = subjectOf(byId('t1'), catalog);
      expect(cover, isA<BookCoverSubject>());
      expect((cover as BookCoverSubject).code, 'MCON 251');
      expect(cover.title, 'Data Structures & Algorithms in Java');
      // "Free: " is dropped from the lettering: the price is shown beside the cover.
      expect((subjectOf(byId('t10'), catalog) as BookCoverSubject).title, 'General Chemistry textbook, older edition');
    });

    test('a sefer filed under Textbooks is still drawn as a sefer', () {
      expect(catalog.familyOf(byId('t11').categorySlug), textbooksCategorySlug);
      expect(subjectOf(byId('t11'), catalog), HandCutSubject(TileObject.volume));
      expect(subjectOf(byId('t12'), catalog), HandCutSubject(TileObject.volume));
      expect(StandingCover.seferWords(byId('t12').title), 'Travel-size Shas');
    });

    test('a textbook with no course letters the first word of its title, but only if it fits whole', () {
      final TileSubject short = tileSubjectFor(title: 'Physics for poets', topSlug: textbooksCategorySlug);
      expect((short as BookCoverSubject).code, 'PHYSICS');
      final TileSubject long = tileSubjectFor(
        title: 'Thermodynamics made easy',
        topSlug: textbooksCategorySlug,
      );
      expect((long as BookCoverSubject).code, isEmpty);
    });

    test('with no matching word, the top-level category decides, and one with no picture gets the box', () {
      TileSubject pictureOf(String top) => tileSubjectFor(title: 'Something unusual', topSlug: top);
      expect(pictureOf(housingCategorySlug), HandCutSubject(TileObject.door));
      expect(pictureOf('clothing-shoes-accessories'), HandCutSubject(TileObject.tshirt));
      expect(pictureOf('home-furniture-kitchen'), HandCutSubject(TileObject.lamp));
      expect(pictureOf('electronics'), HandCutSubject(TileObject.headphones));
      expect(pictureOf(otherCategorySlug), HandCutSubject(TileObject.box));
      expect(pictureOf(textbooksCategorySlug), isA<BookCoverSubject>());
      expect(pictureOf('seforim-judaica'), HandCutSubject(TileObject.box));
      expect(pictureOf('a-category-added-later'), HandCutSubject(TileObject.box));
    });

    test('a listing filed under a child category gets its top-level category\'s picture', () {
      final Listing plain = Listing(
        id: 'x',
        title: 'Something unusual',
        price: 1,
        categorySlug: 'apartments-rooms',
        condition: ListingCondition.good,
        description: '',
        seller: byId('o7').seller,
        pickupSpot: '',
        postedAt: testNow,
        photoCount: 0,
      );
      expect(subjectOf(plain, catalog), HandCutSubject(TileObject.door));
    });

    test('every picture has words for a screen reader', () {
      for (final Listing l in all) {
        expect(subjectOf(l, catalog).spoken, isNotEmpty, reason: l.title);
      }
    });
  });

  group('how it looks', () {
    test('a listing keeps the same look every time it is asked for', () {
      for (final Listing l in all) {
        expect(TileLook.forId(l.id), TileLook.forId(l.id));
      }
    });

    test('the looks are spread over all four papers and all three backdrop shapes', () {
      final Set<int> stocks = <int>{for (final Listing l in all) TileLook.forId(l.id).stockIndex};
      final Set<TileBackdrop> shapes = <TileBackdrop>{for (final Listing l in all) TileLook.forId(l.id).backdrop};
      expect(stocks, <int>{0, 1, 2, 3});
      expect(shapes, TileBackdrop.values.toSet());
    });

    test('in a row, no card is cut from the same paper as the card on its left', () {
      final List<int> stocks = stockIndexesForRow(<String>[for (final Listing l in all) l.id]);
      for (int i = 1; i < stocks.length; i++) {
        expect(stocks[i], isNot(stocks[i - 1]), reason: 'cards $i and ${i - 1}');
      }
    });

    test('the listing\'s page can ask for the paper its card used', () {
      final TileLook own = TileLook.forId('e1');
      final int other = (own.stockIndex + 1) % AppStocks.all.length;
      final TileLook forced = TileLook.forId('e1', stockIndex: other);
      expect(forced.stockIndex, other);
      // Only the paper changes: the shape behind and the turn are the listing's own.
      expect(forced.backdrop, own.backdrop);
      expect(forced.turnDegrees, own.turnDegrees);
    });
  });
}
