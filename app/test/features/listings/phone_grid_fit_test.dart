// The phone's two-card grid fits its line on every iPhone from 375 to 440 wide (features/listings/presentation/
// listing_grid.dart): search results, a Home row opened with "See all", and the Items tab of Bookmarks.
//
// The grid drew both cards at the card's own width, 194 points: two of them and the 12-point gap are the 440-wide
// reference phone's line exactly, so on a 393-wide iPhone the second card ran 35 points past the page's margin (and
// Flutter painted its yellow-and-black overflow stripe). Now the two cards share the line.
//
// At each width: nothing overflows; every card sits inside the page's 20-point margins; the two cards of a line are
// the same width with at least the card gap between them; a card's picture keeps its shape. At 440 the cards are
// their own 194 points, as before. The words are drawn in Roboto (support/real_font.dart).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/listing_card.dart';
import 'package:lcm/features/listings/presentation/listing_grid.dart';
import 'package:lcm/features/listings/presentation/tiles/listing_tile.dart';

import '../../support/dashboard_driver.dart' show openAddress;
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

/// The iPhones from 375 to 440 wide: their sizes in points and the strips kept clear at top and bottom.
const List<({Size size, double top, double bottom})> _phones = <({Size size, double top, double bottom})>[
  (size: Size(375, 667), top: 20, bottom: 0),
  (size: Size(390, 844), top: 47, bottom: 34),
  (size: Size(393, 852), top: 59, bottom: 34),
  (size: Size(402, 874), top: 62, bottom: 34),
  (size: Size(430, 932), top: 59, bottom: 34),
  (size: Size(440, 956), top: 62, bottom: 34),
];

Future<void> _usePhone(WidgetTester tester, ({Size size, double top, double bottom}) phone) async {
  tester.view.physicalSize = phone.size * phonePixelRatio;
  tester.view.padding = FakeViewPadding(top: phone.top * phonePixelRatio, bottom: phone.bottom * phonePixelRatio);
  tester.view.viewPadding = tester.view.padding;
  await tester.pumpAndSettle();
}

/// The grid cards now built (those on the screen and just off it), top to bottom, left to right.
List<Rect> _cards(WidgetTester tester) {
  final List<Rect> rects = <Rect>[
    for (final Element e in find.byType(ListingCard, skipOffstage: false).evaluate())
      if ((e.widget as ListingCard).shape == CardShape.grid)
        tester.getRect(find.byWidget(e.widget, skipOffstage: false)),
  ];
  rects.sort((Rect a, Rect b) => a.top != b.top ? a.top.compareTo(b.top) : a.left.compareTo(b.left));
  return rects;
}

/// Checks the grid on screen at [width]: no overflow, and every card where it belongs.
void _expectFits(WidgetTester tester, double width, String where, {int least = 4}) {
  final String at = '$where at ${width.round()} wide';
  expect(tester.takeException(), isNull, reason: '$at: nothing overflows');
  expect(find.byType(ListingGrid, skipOffstage: false), findsOneWidget, reason: at);
  final List<Rect> cards = _cards(tester);
  expect(cards.length, greaterThanOrEqualTo(least), reason: '$at: a grid of several cards');
  final double own = ListingGrid.phoneCardWidth(width - 2 * AppSpace.gutter);
  for (final Rect card in cards) {
    expect(card.left, greaterThanOrEqualTo(AppSpace.gutter - 0.01), reason: '$at: inside the left margin');
    expect(card.right, lessThanOrEqualTo(width - AppSpace.gutter + 0.01), reason: '$at: inside the right margin');
    expect(card.width, own, reason: '$at: every card the same width');
  }
  // The left column starts at the margin and the right column ends at the other one, with the gap between them.
  final List<Rect> lefts = <Rect>[for (final Rect c in cards) if (c.left < width / 2 - c.width / 2) c];
  final List<Rect> rights = <Rect>[for (final Rect c in cards) if (c.left >= width / 2 - c.width / 2) c];
  expect(lefts, isNotEmpty, reason: at);
  expect(rights, isNotEmpty, reason: at);
  for (final Rect c in lefts) {
    expect(c.left, closeTo(AppSpace.gutter, 0.01), reason: at);
  }
  for (final Rect c in rights) {
    expect(c.right, closeTo(width - AppSpace.gutter, 0.01), reason: at);
    expect(c.left - (AppSpace.gutter + own), greaterThanOrEqualTo(AppSpace.cardGap), reason: '$at: the gap');
    expect(c.left - (AppSpace.gutter + own), lessThan(AppSpace.cardGap + 1.01), reason: '$at: and no wider');
  }
  // Each picture keeps the grid card's shape (160 tall for 194 wide), to the whole point.
  final Finder tiles = find.descendant(
    of: find.byWidgetPredicate((Widget w) => w is ListingCard && w.shape == CardShape.grid, skipOffstage: false),
    matching: find.byType(ListingTile, skipOffstage: false),
    skipOffstage: false,
  );
  expect(tiles, findsWidgets, reason: at);
  for (final Element e in tiles.evaluate()) {
    final Size tile = tester.getSize(find.byWidget(e.widget, skipOffstage: false));
    expect(tile.width, own, reason: '$at: the picture is as wide as its card');
    expect(tile.height, (AppCards.gridTileHeight * own / AppCards.gridWidth).floorToDouble(), reason: at);
  }
}

void main() {
  setUpAll(loadRealFontOnPhone);

  test('two cards share a line: half of what the gap leaves, and the card\'s own 194 from 440 wide', () {
    expect(ListingGrid.phoneCardWidth(375 - 40), 161);
    expect(ListingGrid.phoneCardWidth(390 - 40), 169);
    expect(ListingGrid.phoneCardWidth(393 - 40), 170);
    expect(ListingGrid.phoneCardWidth(402 - 40), 175);
    expect(ListingGrid.phoneCardWidth(430 - 40), 189);
    expect(ListingGrid.phoneCardWidth(440 - 40), AppCards.gridWidth);
    expect(ListingGrid.phoneCardWidth(820 - 40), AppCards.gridWidth, reason: 'never wider than the card itself');
  });

  for (final ({Size size, double top, double bottom}) phone in _phones) {
    final double width = phone.size.width;

    testOnPhone('${width.round()} wide: search results fit', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await _usePhone(tester, phone);
      await tester.enterText(
        find.descendant(of: find.byKey(const Key('home-search-field')), matching: find.byType(EditableText)),
        'desk',
      );
      await tester.pumpAndSettle();
      expect(find.text('3 listings match “desk”'), findsOneWidget);
      _expectFits(tester, width, 'search results', least: 3);
      // A longer list, scrolled through: no line anywhere overflows.
      await tester.enterText(
        find.descendant(of: find.byKey(const Key('home-search-field')), matching: find.byType(EditableText)),
        'book',
      );
      await tester.pumpAndSettle();
      expect(find.text('15 listings match “book”'), findsOneWidget);
      _expectFits(tester, width, 'a long list of results');
      final Finder results = find.ancestor(of: find.byType(ListingGrid), matching: find.byType(Scrollable)).first;
      int most = 0;
      for (int i = 0; i < 6; i++) {
        await tester.drag(results, const Offset(0, -500));
        await tester.pumpAndSettle();
        _expectFits(tester, width, 'results, scrolled ${i + 1} times', least: 1);
        if (_cards(tester).length > most) most = _cards(tester).length;
      }
      expect(most, greaterThanOrEqualTo(4), reason: 'whole lines of cards were checked on the way down');
    });

    testOnPhone('${width.round()} wide: a row opened with "See all" fits', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await _usePhone(tester, phone);
      for (final String row in <String>['history', 'textbooks']) {
        await openAddress(tester, RoutePaths.listingRow(row));
        _expectFits(tester, width, 'See all ($row)', least: 2);
        final Finder page = find.ancestor(of: find.byType(ListingGrid), matching: find.byType(Scrollable)).first;
        for (int i = 0; i < 3; i++) {
          await tester.drag(page, const Offset(0, -500));
          await tester.pumpAndSettle();
          _expectFits(tester, width, 'See all ($row), scrolled ${i + 1} times', least: 1);
        }
        // Back to Home, for the next row.
        containerOf(tester).read(appRouterProvider).pop();
        await tester.pumpAndSettle();
      }
    });

    testOnPhone('${width.round()} wide: the Items tab of Bookmarks fits, a deleted listing\'s veil too', (
      WidgetTester tester,
    ) async {
      // An auction (its ticket has a section of its own), four items, and the student's own listing, deleted below.
      await pumpApp(
        tester,
        signedIn: true,
        stored: <String, Object>{
          savedListingIdsKeyFor(demoStudentId): <String>['e1', 't3', 'o1', 'e3', 'p2', 'e8'],
        },
      );
      await _usePhone(tester, phone);
      containerOf(tester).read(listingWritesProvider).remove('e8');
      await tester.pumpAndSettle();
      await tester.tap(tab('Bookmarks'));
      await tester.pumpAndSettle();
      final Finder page = find.ancestor(of: find.byType(ListingGrid), matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(find.byKey(const Key('unavailable-veil')), 200, scrollable: page);
      await tester.pumpAndSettle();
      expect(find.text('Item No Longer Available'), findsOneWidget);
      _expectFits(tester, width, 'Bookmarks');
      // The veil's words are whole inside the picture.
      final Rect veil = tester.getRect(find.byKey(const Key('unavailable-veil')));
      final Rect words = tester.getRect(find.text('Item No Longer Available'));
      expect(words.left, greaterThanOrEqualTo(veil.left), reason: 'the veil\'s words at ${width.round()} wide');
      expect(words.right, lessThanOrEqualTo(veil.right));
    });
  }

  testOnPhone('at 375 wide with larger text (130 %) the grid still fits', (WidgetTester tester) async {
    await pumpApp(tester, signedIn: true);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _usePhone(tester, _phones.first);
    await openAddress(tester, RoutePaths.listingRow('textbooks'));
    _expectFits(tester, 375, 'See all at 130 %');
  });
}
