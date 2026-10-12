// Widget tests for the Services tab: the corkboard's contents, the filter chips (a category, Pinned, back to
// All), the walk to the chosen group, the flyer and its two buttons, and that a pin never leaves this feature.
//
// The pretend phone is 440 x 956 (see pump_app.dart). The board is built from the 24 demo businesses.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/core/widgets/tab_page.dart';
import 'package:lcm/core/widgets/whole_word_text.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/demo_businesses.dart';
import 'package:lcm/features/businesses/presentation/board_layout.dart';
import 'package:lcm/features/businesses/presentation/board_painters.dart';
import 'package:lcm/features/businesses/presentation/business_card.dart';
import 'package:lcm/features/businesses/presentation/business_flyer.dart';
import 'package:lcm/features/businesses/presentation/services_screen.dart';
import 'package:lcm/features/listings/data/listings_providers.dart' show savedListingIdsKey;
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/pump_app.dart';

Finder card(String id) => find.byKey(Key('business-$id'));

/// A Text widget that carries [key] and says [text] (the key is on the Text itself, so the root must match).
Finder keyedText(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text), matchRoot: true);
Finder chip(String key) => find.byKey(Key('board-chip-$key'));
Finder group(BusinessCategory c) => find.byKey(Key('board-group-${c.name}'));

/// Opens Services (the app starts on Home) with the board at rest.
Future<void> openServices(WidgetTester tester, {Map<String, Object> stored = const <String, Object>{}}) async {
  await pumpApp(tester, savedEmail: testEmail, stored: stored);
  await tester.tap(tab('Services'));
  await tester.pumpAndSettle();
  expect(titlePill('Services'), findsOneWidget);
}

/// Scrolls the strip until [key]'s chip is in view. The strip is a lazy list: a chip that has scrolled off the
/// screen is not built at all, so a test must bring a chip back before it can look at it.
Future<void> showChip(WidgetTester tester, String key) async {
  final Finder strip =
      find.descendant(of: find.byKey(const Key('board-filter-strip')), matching: find.byType(Scrollable)).first;
  // Back to the strip's start first (scrollUntilVisible only walks forwards), then forwards to the chip.
  await tester.drag(strip, const Offset(1000, 0), warnIfMissed: false);
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(chip(key), 120, scrollable: strip);
  await tester.pumpAndSettle();
}

/// Taps a chip on the strip, scrolling the strip until it is in view first.
Future<void> choose(WidgetTester tester, String key) async {
  await showChip(tester, key);
  await tester.tap(chip(key));
  await tester.pumpAndSettle();
}

/// Whether [key]'s chip is the chosen one: the chosen chip carries a tick, so the choice never rests on colour.
Future<bool> isChosen(WidgetTester tester, String key) async {
  await showChip(tester, key);
  return find.descendant(of: chip(key), matching: find.byIcon(AppIcons.tick)).evaluate().isNotEmpty;
}

/// Scrolls the page until [target] is on the screen.
Future<void> scrollBoardTo(WidgetTester tester, Finder target) async {
  final Finder page = find.descendant(of: find.byType(ServicesScreen), matching: find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(target, 300, scrollable: page);
  await tester.pumpAndSettle();
}

/// The y where a tab page's content starts on the reference phone: under the clock, the header and the strip.
double contentTop(WidgetTester tester) =>
    TabPage.contentTop(tester.element(find.byType(ServicesScreen)), hasSecondRow: true);

/// The painter inside one of the board's painter layers (a Positioned > IgnorePointer > ExcludeSemantics >
/// CustomPaint stack), or null for anything else.
CustomPainter? painterIn(Widget widget) => switch (widget) {
      Positioned(:final Widget child) => painterIn(child),
      IgnorePointer(:final Widget? child) || ExcludeSemantics(:final Widget? child) =>
        child == null ? null : painterIn(child),
      CustomPaint(:final CustomPainter? painter) => painter,
      _ => null,
    };

/// The board's layers, bottom to top, straight from the screen.
List<Widget> boardLayers(WidgetTester tester) => tester
    .widget<Stack>(find.descendant(of: find.byKey(const Key('corkboard')), matching: find.byType(Stack)).first)
    .children;

/// The strings the board draws right now (the string pass, not its shadow).
List<ThreadSpan> drawnStrings(WidgetTester tester) => boardLayers(tester)
    .map(painterIn)
    .whereType<ThreadPainter>()
    .singleWhere((ThreadPainter p) => !p.shadow)
    .threads;

/// The pins the board draws right now.
List<BoardPin> drawnPins(WidgetTester tester) =>
    boardLayers(tester).map(painterIn).whereType<PinPainter>().single.pins;

/// The businesses whose card the board holds up with a flame pin (the pinned ones), by id.
Set<String> flamePinnedCards(WidgetTester tester) => <String>{
      for (final BoardPin p in drawnPins(tester))
        if (p.piece.startsWith('card:') && p.kind == PinKind.flame) p.piece.substring('card:'.length),
    };

/// Every string the board draws ties two different pieces of paper, and both ends are pins the board draws.
void expectNoLooseStrings(WidgetTester tester) {
  final List<BoardPin> pins = drawnPins(tester);
  for (final ThreadSpan s in drawnStrings(tester)) {
    expect(s.from.piece, isNot(s.to.piece));
    expect(pins, contains(s.from));
    expect(pins, contains(s.to));
  }
}

void main() {
  testOnPhone('the board holds the masthead, the most-vouched business as featured, a strip per category with its '
      'count, and every one of the 24 businesses exactly once', (WidgetTester tester) async {
    await openServices(tester);
    expect(find.text('Run by students, for students.'), findsOneWidget);
    expect(find.text('Message them directly. Things for sale live on Home.'), findsOneWidget);

    // Featured: the business the most students vouched for (a placeholder rule; the board never shows the count).
    final Business mostVouched = demoBusinesses.reduce((Business a, Business b) => b.vouchCount > a.vouchCount ? b : a);
    expect(mostVouched.name, 'Late Night Deli Run');
    final Finder featured = find.byKey(const Key('business-featured'));
    expect(find.descendant(of: featured, matching: find.text('FEATURED')), findsOneWidget);
    // (The test font is wide, so the name may be cut to "Late Night Deli…" on the card; the start is enough.)
    expect(find.descendant(of: featured, matching: find.textContaining('Late Night')), findsOneWidget);
    expect(find.textContaining('44'), findsNothing, reason: 'the vouch count is never shown (spec 10, question 2)');

    // A label strip per category, in the file's order, each saying its count to a screen reader.
    for (final BusinessCategory c in BusinessCategory.values) {
      final int count = demoBusinesses.where((Business b) => b.category == c).length;
      expect(group(c), findsOneWidget);
      expect(find.bySemanticsLabel('${c.label}, $count businesses'), findsOneWidget, reason: c.label);
    }
    final List<double> stripTops = <double>[
      for (final BusinessCategory c in BusinessCategory.values) tester.getTopLeft(group(c)).dy,
    ];
    expect(stripTops, List<double>.of(stripTops)..sort());

    // Every business once, as one tap target that reads as one sentence.
    for (final Business b in demoBusinesses) {
      expect(card(b.id), findsOneWidget, reason: b.name);
    }
    expect(find.bySemanticsLabel(RegExp('^Fade Street, Barbers. Skin fades')), findsOneWidget);

    // A card is 44 points or more each way, and hangs at a slight angle.
    final Size fadeStreet = tester.getSize(card('b01'));
    expect(fadeStreet.width, greaterThanOrEqualTo(44));
    expect(fadeStreet.height, greaterThanOrEqualTo(44));
    final BoardCard first = BoardLayout.compute(
      businesses: demoBusinesses,
      featured: mostVouched,
      width: phoneSize.width - 2 * boardSideInset,
    ).cards.first;
    expect(first.business.id, 'b01');
    expect(first.tilt, isNot(0));
  });

  testOnPhone('the strip starts on All; a category chip shows only that group, walks the board to it, and a second '
      'tap on the same chip goes back to All at the top', (WidgetTester tester) async {
    await openServices(tester);
    expect(await isChosen(tester, 'all'), isTrue);

    await choose(tester, 'techRepair');
    expect(await isChosen(tester, 'techRepair'), isTrue);
    expect(await isChosen(tester, 'all'), isFalse);
    // Only the four tech-repair businesses hang; every other group and card is gone, not hidden.
    expect(group(BusinessCategory.techRepair), findsOneWidget);
    for (final BusinessCategory c in BusinessCategory.values) {
      if (c != BusinessCategory.techRepair) expect(group(c), findsNothing, reason: c.label);
    }
    for (final Business b in demoBusinesses) {
      expect(card(b.id), b.category == BusinessCategory.techRepair ? findsOneWidget : findsNothing, reason: b.name);
    }
    expect(containerOf(tester).read(boardBusinessesProvider).length, 4);
    // The board walked to the group: its label strip sits 12 under where content starts, not under the header.
    expect(tester.getTopLeft(group(BusinessCategory.techRepair)).dy, closeTo(contentTop(tester) + 12, 3));
    // The featured business (a sandwich business) is not a tech-repair business, so the filter hides it too.
    expect(find.byKey(const Key('business-featured')), findsNothing);

    await choose(tester, 'techRepair');
    expect(await isChosen(tester, 'all'), isTrue);
    expect(await isChosen(tester, 'techRepair'), isFalse);
    expect(find.byKey(const Key('board-group-barbers')), findsOneWidget);
    expect(containerOf(tester).read(boardBusinessesProvider).length, demoBusinesses.length);
    // Back at the top: the masthead is the first thing under the strip.
    expect(tester.getTopLeft(find.text('Run by students, for students.')).dy, lessThan(contentTop(tester) + 120));
  });

  testOnPhone('Pinned with nothing pinned shows one card saying how to pin; the flyer\'s button pins and unpins, '
      'the pinned card carries a badge, and the pin is remembered on the phone under its own key', (
    WidgetTester tester,
  ) async {
    await openServices(tester);
    await choose(tester, 'pinned');
    expect(find.byKey(const Key('board-empty')), findsOneWidget);
    expect(find.text('Nothing pinned here yet'), findsOneWidget);
    expect(find.text('Open any business and tap "Pin to my board" to keep it here.'), findsOneWidget);
    for (final Business b in demoBusinesses) {
      expect(card(b.id), findsNothing);
    }

    // Pin one from its flyer.
    await choose(tester, 'all');
    await tester.tap(card('b02'));
    await tester.pumpAndSettle();
    expect(find.text('Pin to my board'), findsOneWidget);
    await tester.tap(find.byKey(const Key('flyer-pin')));
    await tester.pumpAndSettle();
    expect(find.text('Pinned on my board'), findsOneWidget);
    await tester.tap(find.byKey(const Key('flyer-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flyer-name')), findsNothing);

    // On the board the pinned card's one pin turns flame; every other card's pin stays blue, and no card carries a
    // second pin symbol (no pushpin badge on the paper).
    expect(flamePinnedCards(tester), <String>{'b02'});
    expect(find.descendant(of: find.byKey(const Key('corkboard')), matching: find.byIcon(AppIcons.pinned)),
        findsNothing);
    // A screen reader still hears it: the card's one sentence ends in "Pinned.".
    final Semantics said = tester.widget<Semantics>(find.ancestor(of: card('b02'), matching: find.byType(Semantics)).first);
    expect(said.properties.label, endsWith(' Pinned.'));
    await choose(tester, 'pinned');
    expect(card('b02'), findsOneWidget);
    expect(card('b01'), findsNothing);
    expect(find.byKey(const Key('board-empty')), findsNothing);
    expect(find.bySemanticsLabel('Barbers, 1 business'), findsOneWidget);

    // Remembered under the businesses' own key, and nothing written under the listings' saved key.
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(pinnedBusinessIdsKey), <String>['b02']);
    expect(prefs.getStringList(savedListingIdsKey), isNull);

    // Un-pin from the flyer: the Pinned board empties again.
    await tester.tap(card('b02'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('flyer-pin')));
    await tester.pumpAndSettle();
    expect(find.text('Pin to my board'), findsOneWidget);
    await tester.tap(find.byKey(const Key('flyer-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('board-empty')), findsOneWidget);
    expect(prefs.getStringList(pinnedBusinessIdsKey), <String>[]);
  });

  testOnPhone('a pin remembered from an earlier run is on the board at launch, and the Saved tab does not see it', (
    WidgetTester tester,
  ) async {
    await openServices(tester, stored: <String, Object>{
      pinnedBusinessIdsKey: <String>['b09', 'b17'],
    });
    expect(flamePinnedCards(tester), <String>{'b09', 'b17'});
    await choose(tester, 'pinned');
    expect(card('b09'), findsOneWidget);
    expect(card('b17'), findsOneWidget);
    expect(find.bySemanticsLabel('Sandwiches & food, 1 business'), findsOneWidget);
    expect(find.bySemanticsLabel('Book binding, 1 business'), findsOneWidget);
    // Saved holds listings only: two pinned businesses leave it empty.
    await tester.tap(tab('Saved'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved-empty')), findsOneWidget);
    expect(find.text('Nothing saved yet'), findsOneWidget);
  });

  testOnPhone('tapping a card opens its flyer: what they do, who runs it, price, hours, where; Message opens the '
      'sheet, Send shows a confirmation and sends nothing, Done returns to the flyer', (WidgetTester tester) async {
    await openServices(tester);
    await tester.tap(card('b01'));
    await tester.pumpAndSettle();
    final Business b = demoBusinesses.singleWhere((Business x) => x.id == 'b01');
    expect(find.byKey(const Key('flyer-category')), findsOneWidget);
    expect(find.text('BARBERS'), findsOneWidget);
    expect(keyedText('flyer-name', b.name), findsOneWidget);
    // (On the flyer: the card on the board under it carries the same words.)
    expect(find.descendant(of: find.byType(BusinessFlyer), matching: find.text(b.description)), findsOneWidget);
    expect(keyedText('flyer-price', b.priceNote), findsOneWidget);
    expect(keyedText('flyer-hours', b.hours), findsOneWidget);
    expect(keyedText('flyer-area', b.area), findsOneWidget);
    expect(keyedText('flyer-owner', b.ownerName), findsOneWidget);
    expect(find.text('Class of ${b.classYear}'), findsOneWidget);
    // Never on a flyer: a bookmark, a rating, "Book now", or anything that leads to a listing.
    final Finder flyer = find.byType(BusinessFlyer);
    expect(find.descendant(of: flyer, matching: find.textContaining('Book now')), findsNothing);
    expect(find.descendant(of: flyer, matching: find.textContaining('listing', findRichText: true)), findsNothing);
    expect(find.descendant(of: flyer, matching: find.byIcon(Icons.bookmark_outline_rounded)), findsNothing);
    expect(find.descendant(of: flyer, matching: find.byIcon(Icons.star_rounded)), findsNothing);

    // The tear-off strip is one button that opens the message sheet with the owner's and the business's names.
    expect(find.bySemanticsLabel('Message ${b.ownerName} about ${b.name}'), findsOneWidget);
    await tester.tap(find.byKey(const Key('flyer-message')));
    await tester.pumpAndSettle();
    expect(find.text('Message ${b.ownerName}'), findsOneWidget);
    expect(find.text('About: ${b.name}'), findsOneWidget);
    expect(find.text('Demo build — messages are not delivered yet.'), findsOneWidget);
    expect(tester.widget<MainButton>(find.byKey(const Key('message-send'))).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('message-box')), 'Any slots Thursday night?');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('message-send')));
    await tester.pumpAndSettle();
    // A confirmation, and nothing else: no page changed, the flyer is still underneath.
    expect(find.byKey(const Key('sheet-confirmation')), findsOneWidget);
    expect(find.text('Message written'), findsOneWidget);
    expect(find.textContaining('Nothing was sent'), findsOneWidget);
    expect(find.byKey(const Key('flyer-name')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sheet-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sheet-confirmation')), findsNothing);
    expect(keyedText('flyer-name', b.name), findsOneWidget);

    // Close: the board is where it was.
    await tester.tap(find.byKey(const Key('flyer-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flyer-name')), findsNothing);
    expect(find.byKey(const Key('corkboard')), findsOneWidget);
    expect(titlePill('Services'), findsOneWidget);
  });

  testOnPhone('the featured card opens the same flyer; tapping the dimmed board closes it', (WidgetTester tester) async {
    await openServices(tester);
    await tester.tap(find.byKey(const Key('business-featured')));
    await tester.pumpAndSettle();
    expect(keyedText('flyer-name', 'Late Night Deli Run'), findsOneWidget);
    // The dimmed board is one "Close" stop for a screen reader; a tap on it closes the flyer.
    await tester.tapAt(const Offset(220, 900));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flyer-name')), findsNothing);
  });

  testOnPhone('scrolling the board reaches the last group, and the last card clears the tab bar', (
    WidgetTester tester,
  ) async {
    await openServices(tester);
    await scrollBoardTo(tester, group(BusinessCategory.sukkahBuilding));
    expect(tester.getTopLeft(group(BusinessCategory.sukkahBuilding)).dy, lessThan(phoneSize.height));
    final Finder page = find.descendant(of: find.byType(ServicesScreen), matching: find.byType(Scrollable)).first;
    await tester.drag(page, const Offset(0, -2000), warnIfMissed: false);
    await tester.pumpAndSettle();
    final Rect last = tester.getRect(card('b24'));
    final Rect tabBar = tester.getRect(find.byKey(const Key('shell-tab-bar')));
    expect(last.bottom, lessThan(tabBar.top), reason: 'the last card never hides under the tab bar');
    expect(tester.takeException(), isNull);
  });

  testOnPhone('at 200 % text the board is one column, every card grows, and nothing overflows', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openServices(tester);
    expect(tester.takeException(), isNull);
    final Rect a = tester.getRect(card('b01'));
    final Rect b = tester.getRect(card('b02'));
    expect(a.left, closeTo(b.left, 4), reason: 'one column: the second card is under the first, not beside it');
    expect(b.top, greaterThan(a.bottom));
    expect(a.width, greaterThan(300));
    final Finder page = find.descendant(of: find.byType(ServicesScreen), matching: find.byType(Scrollable)).first;
    for (int i = 0; i < 20; i++) {
      await tester.drag(page, const Offset(0, -700), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    // The flyer at 200 % scrolls inside its paper instead of overflowing (the featured card is the one on the
    // screen at the top; every card opens the same flyer).
    await tester.drag(page, const Offset(0, 20000), warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('business-featured')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('flyer-name')), findsOneWidget);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -900), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('flyer-message')), findsOneWidget);
  });

  testOnPhone('the featured business hides under a category filter it does not belong to, and stays under its own', (
    WidgetTester tester,
  ) async {
    await openServices(tester);
    final Business featured = containerOf(tester).read(featuredBusinessProvider)!;
    expect(featured.name, 'Late Night Deli Run');
    expect(featured.category, BusinessCategory.food);
    expect(find.byKey(const Key('business-featured')), findsOneWidget);

    // Barbers: a sandwich business must not sit on top of the barbers.
    await choose(tester, 'barbers');
    expect(containerOf(tester).read(featuredBusinessProvider), isNull);
    expect(find.byKey(const Key('business-featured')), findsNothing);
    expect(find.text('Late Night Deli Run'), findsNothing);

    // Its own category: it is featured again.
    await choose(tester, 'food');
    expect(containerOf(tester).read(featuredBusinessProvider), featured);

    // Pinned, with nothing pinned: the filter lets nothing through, the featured card included.
    await choose(tester, 'pinned');
    expect(containerOf(tester).read(featuredBusinessProvider), isNull);

    // All: back at the top of the board.
    await choose(tester, 'all');
    expect(find.byKey(const Key('business-featured')), findsOneWidget);
  });

  testWidgets('a card is as tall as its words: a longer description makes a taller card', (WidgetTester tester) async {
    late double short;
    late double long;
    late double narrow;
    final Business b = demoBusinesses.first;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (BuildContext context) {
            short = BusinessPaperCard.heightFor(b, cardWidth: 400, context: context);
            long = BusinessPaperCard.heightFor(
              Business(
                id: b.id,
                name: b.name,
                category: b.category,
                ownerName: b.ownerName,
                classYear: b.classYear,
                description: '${b.description} ${b.description}',
                priceNote: b.priceNote,
                hours: b.hours,
                area: b.area,
                vouchCount: b.vouchCount,
              ),
              cardWidth: 400,
              context: context,
            );
            narrow = BusinessPaperCard.heightFor(b, cardWidth: 200, context: context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(long, greaterThan(short));
    // The same words on a narrower card wrap onto more lines, so it is taller too.
    expect(narrow, greaterThan(short));
  });

  testOnPhone('on the board no description or hours is cut, every card is at least the smallest size, and each '
      'description starts 4 under the name', (WidgetTester tester) async {
    await openServices(tester);
    final Finder board = find.byKey(const Key('corkboard'));
    final double smallest = BoardMetrics.cardFixedHeight + BoardMetrics.cardTextHeight;
    for (final Business b in demoBusinesses) {
      if (card(b.id).evaluate().isEmpty) continue; // the featured business sits on its own wide card
      Finder words(String text) => find.descendant(
            of: card(b.id),
            matching: find.byWidgetPredicate((Widget w) => w is WholeWordText && w.text == text),
          );
      // Shown whole: the Text inside each WholeWordText carries every word, with no "…" on the end. The one
      // exception is a text that has used every line it may take (the test font is far wider than the
      // iPhone's, so a long description can reach its limit here): even then the card never cut it early.
      for (final (String text, int limit) in <(String, int)>[
        (b.description, BusinessPaperCard.descriptionMaxLines),
        (b.hours, BusinessPaperCard.hoursMaxLines),
        (b.priceNote, BusinessPaperCard.priceMaxLines),
      ]) {
        final Finder shownText = find.descendant(of: words(text), matching: find.byType(Text));
        final Text shown = tester.widget<Text>(shownText);
        if (shown.data == text) continue;
        // Cut: then the whole text must truly need more lines than the limit at this width.
        final TextPainter whole = TextPainter(
          text: TextSpan(text: text, style: DefaultTextStyle.of(tester.element(shownText)).style.merge(shown.style)),
          textDirection: TextDirection.ltr,
          maxLines: limit,
        )..layout(maxWidth: tester.getSize(card(b.id)).width - 2 * BusinessPaperCard.sidePadding);
        expect(whole.didExceedMaxLines, isTrue, reason: '${b.name}: "$text" was cut before its last line');
        whole.dispose();
      }
      final Size paper = tester.getSize(find.descendant(of: board, matching: card(b.id)).first);
      expect(paper.height, greaterThanOrEqualTo(smallest - 0.01), reason: b.name);
      // Measured in the card's own upright coordinates: the cards hang tilted on the screen.
      final RenderBox nameBox = tester.renderObject<RenderBox>(words(b.name));
      final RenderBox descriptionBox = tester.renderObject<RenderBox>(words(b.description));
      final RenderBox column = tester.renderObject<RenderBox>(
        find.ancestor(of: words(b.name), matching: find.byType(Column)).first,
      );
      final double nameBottom = nameBox.localToGlobal(Offset(0, nameBox.size.height), ancestor: column).dy;
      final double descriptionTop = descriptionBox.localToGlobal(Offset.zero, ancestor: column).dy;
      expect(descriptionTop - nameBottom, closeTo(AppSpace.s4, 0.01), reason: b.name);
    }
    expect(tester.takeException(), isNull);
  });

  testOnPhone('the flyer: a full-width Message button under the facts, the paper centred and clear of the close '
      'button', (WidgetTester tester) async {
    await openServices(tester);
    await tester.tap(card('b01'));
    await tester.pumpAndSettle();
    final Business b = demoBusinesses.singleWhere((Business x) => x.id == 'b01');
    final Finder button = find.byKey(const Key('flyer-message-button'));
    expect(button, findsOneWidget);
    expect(find.descendant(of: button, matching: find.text('Message ${b.name}')), findsOneWidget);
    // Full width: as wide as the words on the paper (the paper less 24 of padding each side).
    final Rect paper = tester.getRect(find.byKey(const Key('flyer-paper')));
    expect(tester.getRect(button).width, closeTo(paper.width - 2 * AppSpace.s24, 0.5));
    // Under the facts: below "Run by".
    expect(tester.getRect(button).top, greaterThan(tester.getRect(find.byKey(const Key('flyer-owner'))).bottom));
    // The close button sits in the header row, well above the paper and its tape (which overhangs about 9).
    final Rect close = tester.getRect(find.byKey(const Key('flyer-close')));
    expect(paper.top - close.bottom, greaterThan(AppSpace.s12));
    // Centred in the room under the header row, not hung high with the bottom of the screen left empty.
    final double roomTop = phoneSafeTop + AppMetrics.headerHeight + BusinessFlyer.paperTopGap;
    final double roomBottom = phoneSize.height - phoneSafeBottom - AppSpace.chromeInset;
    expect(paper.top - roomTop, closeTo(roomBottom - paper.bottom, 1));

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Message ${b.ownerName}'), findsOneWidget);
    expect(find.text('About: ${b.name}'), findsOneWidget);
  });

  testOnPhone('strings lie over every piece of paper and tape and under the pins, and tie the board\'s own pins: '
      'with a category chosen, with one business pinned, and with nothing pinned', (WidgetTester tester) async {
    await openServices(tester, stored: <String, Object>{
      pinnedBusinessIdsKey: <String>['b09'],
    });

    // Layer order: every piece of paper and strip of tape, then the strings' shadow and the strings, then the pins.
    final List<Widget> layers = boardLayers(tester);
    final int lastPaper = layers.lastIndexWhere((Widget w) =>
        w is BoardMasthead ||
        w is FeaturedBusinessCard ||
        w is BusinessPaperCard ||
        w is CategoryLabelStrip ||
        w is EmptyBoardCard ||
        w is TapeStrip);
    final int firstString = layers.indexWhere((Widget w) => painterIn(w) is ThreadPainter);
    final int lastString = layers.lastIndexWhere((Widget w) => painterIn(w) is ThreadPainter);
    final int pinLayer = layers.indexWhere((Widget w) => painterIn(w) is PinPainter);
    expect(firstString, greaterThan(lastPaper));
    expect(pinLayer, greaterThan(lastString));
    expectNoLooseStrings(tester);

    // Barbers: four cards in two rows. The label is tied to the first card, and each row's two cards to each other.
    await choose(tester, BusinessCategory.barbers.name);
    expect(drawnStrings(tester).length, 3);
    expectNoLooseStrings(tester);

    // One pinned business: one card under its label, one string between them, nothing else hanging.
    await choose(tester, 'pinned');
    expect(find.byType(BusinessPaperCard), findsOneWidget);
    expect(drawnStrings(tester).length, 1);
    expectNoLooseStrings(tester);

    // Nothing pinned: no cards and no strings; the two pins left hold the masthead and the card that says so.
    final ProviderContainer container = ProviderScope.containerOf(tester.element(find.byType(ServicesScreen)));
    container.read(pinnedBusinessIdsProvider.notifier).toggle('b09');
    await tester.pumpAndSettle();
    expect(find.byType(BusinessPaperCard), findsNothing);
    expect(drawnStrings(tester), isEmpty);
    expect(<String>{for (final BoardPin p in drawnPins(tester)) p.piece}, <String>{BoardPiece.masthead, BoardPiece.empty});
  });
}
