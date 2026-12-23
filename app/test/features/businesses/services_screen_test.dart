// Widget tests for the Services tab: the corkboard's contents, the filter chips (a category, Bookmarked, back to
// All), the walk to the chosen group, the flyer with its Message button and its bookmark (the "Pin to my board"
// button until slice 3), and that a bookmarked service stays in this feature's own storage.
//
// The pretend phone is 440 x 956 (see pump_app.dart). The board is built from the 25 approved demo businesses.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/corkboard/cork_painters.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/core/widgets/tab_page.dart';
import 'package:lcm/core/widgets/whole_word_text.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/businesses_repository.dart';
import 'package:lcm/features/businesses/presentation/board_layout.dart';
import 'package:lcm/features/businesses/presentation/business_card.dart';
import 'package:lcm/features/businesses/presentation/business_flyer.dart';
import 'package:lcm/features/businesses/presentation/services_screen.dart';
import 'package:lcm/features/listings/data/listings_providers.dart' show savedListingIdsKeyFor;
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/pump_app.dart';

Finder card(String id) => find.byKey(Key('business-$id'));

/// The businesses on the Lander board: the 24 approved demo businesses and the demo business owner's approved one.
/// (Since slice 3 the demo data also holds one service waiting for review per college and two at the made-up Sample
/// College, which a Lander student never sees; nor do they see the demo owner's other three, none of them Available.)
final List<Business> landerBoard = DemoBusinessesRepository(launchedAt: appTestNow)
    .all()
    .where((Business b) => b.tenantId == landerCollegeId && b.status == BusinessStatus.available)
    .toList(growable: false);

/// A Text widget that carries [key] and says [text] (the key is on the Text itself, so the root must match).
Finder keyedText(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text), matchRoot: true);
Finder chip(String key) => find.byKey(Key('board-chip-$key'));
Finder group(BusinessCategory c) => find.byKey(Key('board-group-${c.name}'));

/// Opens Services (the app starts on Home) with the board at rest.
Future<void> openServices(WidgetTester tester, {Map<String, Object> stored = const <String, Object>{}}) async {
  await pumpApp(tester, signedIn: true, stored: stored);
  await tester.tap(tab('Services'));
  await tester.pumpAndSettle();
  expect(titlePill('Service Hub'), findsOneWidget);
}

/// Scrolls the strip until [key]'s chip is in view. The strip is a lazy list: a chip that has scrolled off the
/// screen is not built at all, so a test must bring a chip back before it can look at it.
Future<void> showChip(WidgetTester tester, String key) async {
  final Finder strip =
      find.descendant(of: find.byKey(const Key('board-filter-strip')), matching: find.byType(Scrollable)).first;
  // Back to the strip's start first (scrollUntilVisible only walks forwards), then forwards to the chip.
  await tester.drag(strip, const Offset(3000, 0), warnIfMissed: false);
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

/// Scrolls the board up a little, so the card [id] is clear of the tab bar (since a card says its service's rating,
/// Fade Street's starts low on the first screen).
Future<void> bringCardUp(WidgetTester tester, String id) async {
  final Finder page = find.descendant(of: find.byType(ServicesScreen), matching: find.byType(Scrollable)).first;
  await tester.drag(page, const Offset(0, -300));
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
  testOnPhone('the board holds the masthead, the top-rated business as featured, a strip per category with its '
      'count, and every one of the 25 businesses exactly once', (WidgetTester tester) async {
    await openServices(tester);
    expect(find.text('Run by students, for students.'), findsOneWidget);
    expect(find.text('Message them directly. Things for sale live on Home.'), findsOneWidget);

    // Featured: since slice 5 the TOP-RATED service (SRS 1.2: "a spotlight on the highest rated services"), the one
    // whose owner has the highest rating: Calc Clinic, 4.9 from 7 students in the demo ratings. (Until slice 5 it was
    // the most-vouched business, a placeholder; this test changed with the rule.) The vouch count is never shown.
    final Business topRated = containerOf(tester).read(featuredBusinessProvider)!;
    expect(topRated.name, 'Calc Clinic');
    final Finder featured = find.byKey(const Key('business-featured'));
    expect(find.descendant(of: featured, matching: find.text('TOP RATED')), findsOneWidget);
    // (On a phone's card the average is written short since 2026-12-16; a screen reader hears the whole sentence.)
    expect(find.descendant(of: featured, matching: find.text('4.9 · 7 ratings')), findsOneWidget);
    expect(find.descendant(of: featured, matching: find.textContaining('Calc Clinic')), findsOneWidget);
    expect(find.textContaining('${topRated.vouchCount}'), findsNothing, reason: 'the vouch count is never shown');

    // A label strip per category, in the file's order, each saying its count to a screen reader.
    for (final BusinessCategory c in BusinessCategory.values) {
      final int count = landerBoard.where((Business b) => b.category == c).length;
      expect(group(c), findsOneWidget);
      expect(find.bySemanticsLabel('${c.label}, $count businesses'), findsOneWidget, reason: c.label);
    }
    final List<double> stripTops = <double>[
      for (final BusinessCategory c in BusinessCategory.values) tester.getTopLeft(group(c)).dy,
    ];
    expect(stripTops, List<double>.of(stripTops)..sort());

    // Every business once, as one tap target that reads as one sentence.
    for (final Business b in landerBoard) {
      expect(card(b.id), findsOneWidget, reason: b.name);
    }
    expect(find.bySemanticsLabel(RegExp('^Fade Street, Barbers. Skin fades')), findsOneWidget);

    // A card is 44 points or more each way, and hangs at a slight angle.
    final Size fadeStreet = tester.getSize(card('b01'));
    expect(fadeStreet.width, greaterThanOrEqualTo(44));
    expect(fadeStreet.height, greaterThanOrEqualTo(44));
    final BoardCard first = BoardLayout.compute(
      businesses: landerBoard,
      featured: topRated,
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
    for (final Business b in landerBoard) {
      expect(card(b.id), b.category == BusinessCategory.techRepair ? findsOneWidget : findsNothing, reason: b.name);
    }
    expect(containerOf(tester).read(boardBusinessesProvider).length, 4);
    // The board walked to the group: its label strip sits 12 under where content starts, not under the header.
    expect(tester.getTopLeft(group(BusinessCategory.techRepair)).dy, closeTo(contentTop(tester) + 12, 3));
    // The featured business (a tutoring business) is not a tech-repair business, so the filter hides it too.
    expect(find.byKey(const Key('business-featured')), findsNothing);

    await choose(tester, 'techRepair');
    expect(await isChosen(tester, 'all'), isTrue);
    expect(await isChosen(tester, 'techRepair'), isFalse);
    expect(find.byKey(const Key('board-group-barbers')), findsOneWidget);
    expect(containerOf(tester).read(boardBusinessesProvider).length, landerBoard.length);
    // Back at the top: the masthead is the first thing under the strip.
    expect(tester.getTopLeft(find.text('Run by students, for students.')).dy, lessThan(contentTop(tester) + 120));
  });

  testOnPhone('Bookmarked with nothing bookmarked shows one card saying how; the flyer\'s bookmark (top right) adds '
      'and removes it, the card\'s pin turns flame, and the bookmark is remembered on the phone under its own key', (
    WidgetTester tester,
  ) async {
    await openServices(tester);
    await choose(tester, 'bookmarked');
    expect(find.byKey(const Key('board-empty')), findsOneWidget);
    expect(find.text('Nothing bookmarked here yet'), findsOneWidget);
    expect(find.text('Open any business and tap the bookmark in its corner to keep it here.'), findsOneWidget);
    for (final Business b in landerBoard) {
      expect(card(b.id), findsNothing);
    }

    // Bookmark one from its flyer: the bookmark sits in the paper's top right corner (SRS 3.3).
    await choose(tester, 'all');
    // Into view first: with the test font the TOP RATED card's long price takes its second line (review item P2,
    // 2026-12-15), so the card is a line taller and b02 sits that much lower, at the tab bar's edge.
    await Scrollable.ensureVisible(tester.element(card('b02')), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(card('b02'));
    await tester.pumpAndSettle();
    final Rect paper = tester.getRect(find.byKey(const Key('flyer-paper')));
    final Rect disc = tester.getRect(find.byKey(const Key('flyer-bookmark')));
    expect(disc.right, closeTo(paper.right - 12, 1));
    expect(disc.top, closeTo(paper.top + 12, 1));
    expect(find.bySemanticsLabel('Bookmark The Thursday Chair'), findsOneWidget);
    await tester.tap(find.byKey(const Key('flyer-bookmark')));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Remove The Thursday Chair from Bookmarks'), findsOneWidget);
    await tester.tap(find.byKey(const Key('flyer-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flyer-name')), findsNothing);

    // On the board the bookmarked card's one pin turns flame; every other card's pin stays blue, and no card carries
    // a second pin symbol (no pushpin badge on the paper).
    expect(flamePinnedCards(tester), <String>{'b02'});
    expect(find.descendant(of: find.byKey(const Key('corkboard')), matching: find.byIcon(AppIcons.pinned)),
        findsNothing);
    // A screen reader still hears it: the card's one sentence ends in "Bookmarked.".
    final Semantics said = tester.widget<Semantics>(find.ancestor(of: card('b02'), matching: find.byType(Semantics)).first);
    expect(said.properties.label, endsWith(' Bookmarked.'));
    await choose(tester, 'bookmarked');
    expect(card('b02'), findsOneWidget);
    expect(card('b01'), findsNothing);
    expect(find.byKey(const Key('board-empty')), findsNothing);
    expect(find.bySemanticsLabel('Barbers, 1 business'), findsOneWidget);

    // Remembered under the businesses' own key, and nothing written under the listings' bookmark key.
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(bookmarkedBusinessIdsKeyFor(demoStudentId)), <String>['b02']);
    expect(prefs.getStringList(savedListingIdsKeyFor(demoStudentId)), isNull);

    // The same button takes it off again (SRS 3.6): the Bookmarked board empties.
    await tester.tap(card('b02'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('flyer-bookmark')));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Bookmark The Thursday Chair'), findsOneWidget);
    await tester.tap(find.byKey(const Key('flyer-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('board-empty')), findsOneWidget);
    expect(prefs.getStringList(bookmarkedBusinessIdsKeyFor(demoStudentId)), <String>[]);
  });

  testOnPhone('a bookmark remembered from an earlier run is on the board at launch, and Bookmarks shows it in its '
      'Services tab, never in the Items tab', (WidgetTester tester) async {
    await openServices(tester, stored: <String, Object>{
      bookmarkedBusinessIdsKeyFor(demoStudentId): <String>['b09', 'b17'],
    });
    expect(flamePinnedCards(tester), <String>{'b09', 'b17'});
    await choose(tester, 'bookmarked');
    expect(card('b09'), findsOneWidget);
    expect(card('b17'), findsOneWidget);
    expect(find.bySemanticsLabel('Sandwiches & food, 1 business'), findsOneWidget);
    expect(find.bySemanticsLabel('Book binding, 1 business'), findsOneWidget);
    // The Items tab holds listings only: two bookmarked businesses leave it empty.
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved-empty')), findsOneWidget);
    expect(find.text('No bookmarks yet'), findsOneWidget);
    // The Services tab holds them.
    await tester.tap(find.byKey(const Key('bookmarks-tab-services')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bookmarked-service-b09')), findsOneWidget);
    expect(find.byKey(const Key('bookmarked-service-b17')), findsOneWidget);
  });

  testOnPhone('tapping a card opens its flyer: what they do, who runs it, price, hours, where; Message opens the '
      'sheet, Send sends it into the Chat Archives with a confirmation, Done returns to the flyer', (
    WidgetTester tester,
  ) async {
    await openServices(tester);
    await bringCardUp(tester, 'b01');
    await tester.tap(card('b01'));
    await tester.pumpAndSettle();
    final Business b = landerBoard.singleWhere((Business x) => x.id == 'b01');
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
    // Never on a flyer: "Book now", or anything that leads to a listing. Since slice 3 it carries the SRS bookmark
    // (SRS 3.3), and the "Pin to my board" button is gone. Slice 5 put the owner's rating as a person under RUN BY;
    // since ratings were approved (2026-12-14) the page shows the service's own rating only, so it is gone again.
    final Finder flyer = find.byType(BusinessFlyer);
    expect(find.descendant(of: flyer, matching: find.textContaining('Book now')), findsNothing);
    expect(find.descendant(of: flyer, matching: find.textContaining('listing', findRichText: true)), findsNothing);
    expect(find.descendant(of: flyer, matching: find.byKey(const Key('flyer-owner-rating'))), findsNothing);
    expect(find.descendant(of: flyer, matching: find.text('4.8 from 5 students')), findsNothing);
    expect(find.descendant(of: flyer, matching: find.byKey(const Key('flyer-bookmark'))), findsOneWidget);
    expect(find.descendant(of: flyer, matching: find.textContaining('Pin to my board')), findsNothing);

    // The tear-off strip is one button that opens the message sheet with the owner's and the business's names.
    expect(find.bySemanticsLabel('Message ${b.ownerName} about ${b.name}'), findsOneWidget);
    // It is the paper's foot, under the ratings (since 2026-12-14), so the paper scrolls to it first.
    await tester.ensureVisible(find.byKey(const Key('flyer-message')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('flyer-message')));
    await tester.pumpAndSettle();
    expect(find.text('Message ${b.ownerName}'), findsOneWidget);
    // Since slice 4 the sheet names what the chat is about and says the owner is simulated (plan 2.7).
    expect(find.text('Service · ${b.name}'), findsOneWidget);
    expect(find.textContaining('${b.ownerName} is a simulated student'), findsOneWidget);
    expect(tester.widget<MainButton>(find.byKey(const Key('message-send'))).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('message-box')), 'Any slots Thursday night?');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('message-send')));
    await tester.pump(messageSendLatency);
    await tester.pumpAndSettle();
    // A confirmation on the sheet; no page changed, the flyer is still underneath.
    expect(find.byKey(const Key('sheet-confirmation')), findsOneWidget);
    expect(find.text('Message sent'), findsOneWidget);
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
    expect(titlePill('Service Hub'), findsOneWidget);
  });

  testOnPhone('the featured card opens the same flyer; tapping the dimmed board closes it', (WidgetTester tester) async {
    await openServices(tester);
    await tester.tap(find.byKey(const Key('business-featured')));
    await tester.pumpAndSettle();
    expect(keyedText('flyer-name', 'Calc Clinic'), findsOneWidget);
    // The dimmed board is one "Close" stop for a screen reader; a tap on it closes the flyer. (Beside the paper: a
    // flyer with its ratings fills the room under the header.)
    await tester.tapAt(const Offset(6, 500));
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
    expect(featured.name, 'Calc Clinic');
    expect(featured.category, BusinessCategory.tutoring);
    expect(find.byKey(const Key('business-featured')), findsOneWidget);

    // Barbers: a tutoring business must not sit on top of the barbers.
    await choose(tester, 'barbers');
    expect(containerOf(tester).read(featuredBusinessProvider), isNull);
    expect(find.byKey(const Key('business-featured')), findsNothing);
    expect(find.text('Calc Clinic'), findsNothing);

    // Its own category: it is featured again.
    await choose(tester, 'tutoring');
    expect(containerOf(tester).read(featuredBusinessProvider), featured);

    // Bookmarked, with nothing bookmarked: the filter lets nothing through, the featured card included.
    await choose(tester, 'bookmarked');
    expect(containerOf(tester).read(featuredBusinessProvider), isNull);

    // All: back at the top of the board.
    await choose(tester, 'all');
    expect(find.byKey(const Key('business-featured')), findsOneWidget);
  });

  testWidgets('a card is as tall as its words: a longer description makes a taller card', (WidgetTester tester) async {
    late double short;
    late double long;
    late double narrow;
    final Business b = landerBoard.first;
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
                ownerId: b.ownerId,
                tenantId: b.tenantId,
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
    for (final Business b in landerBoard) {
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
    await bringCardUp(tester, 'b01');
    await tester.tap(card('b01'));
    await tester.pumpAndSettle();
    final Business b = landerBoard.singleWhere((Business x) => x.id == 'b01');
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
    expect(find.text('Service · ${b.name}'), findsOneWidget);
  });

  testOnPhone('strings lie over every piece of paper and tape and under the pins, and tie the board\'s own pins: '
      'with a category chosen, with one business bookmarked, and with nothing bookmarked', (WidgetTester tester) async {
    await openServices(tester, stored: <String, Object>{
      bookmarkedBusinessIdsKeyFor(demoStudentId): <String>['b09'],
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

    // One bookmarked business: one card under its label, one string between them, nothing else hanging.
    await choose(tester, 'bookmarked');
    expect(find.byType(BusinessPaperCard), findsOneWidget);
    expect(drawnStrings(tester).length, 1);
    expectNoLooseStrings(tester);

    // Nothing bookmarked: no cards and no strings; the two pins left hold the masthead and the card that says so.
    final ProviderContainer container = ProviderScope.containerOf(tester.element(find.byType(ServicesScreen)));
    container.read(bookmarkedBusinessIdsProvider.notifier).toggle('b09');
    await tester.pumpAndSettle();
    expect(find.byType(BusinessPaperCard), findsNothing);
    expect(drawnStrings(tester), isEmpty);
    expect(<String>{for (final BoardPin p in drawnPins(tester)) p.piece}, <String>{BoardPiece.masthead, BoardPiece.empty});
  });
}
