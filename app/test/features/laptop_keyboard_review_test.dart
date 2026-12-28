// The keyboard and presentation fixes from the laptop review of 2026-12-17 (windows 1280 x 800, with spot checks at
// 1024 x 768 and 1440 x 900). Each test drives the page with the keyboard alone (Tab, Shift+Tab, Enter, Space) or
// measures what the reviewer measured, in the real font (support/real_font.dart):
//
//   K1  the request form: "Item" or "Service" is chosen from the keyboard, and says it is chosen;
//   K2  the listing form: Category, Type, Condition, the Price / Free / Auction switch, the majors, the pickup spot
//       and the photo button are Tab stops;
//   K3  the service form: "Kind of service";
//   K4  Home's category chips, "More", "See all", the cards and their bookmarks; the Service Hub's cards and "Top
//       rated"; the Bounty Board's notes; Bookmarks' cards and their bookmarks;
//   K5  the settle page's student rows, a service's "Ratings" row, a failed chat message's "Try again";
//   K6  the practice sign-in's people rows;
//   F   a laptop's text boxes show the chat box's ring while typed in; a phone's do not;
//   S   the listing form scrolls a box reached by Tab fully into view above its bar;
//   R   the safe choice is the first Tab stop of "Discard changes?";
//   W   the request form marks its unchosen choice; the sign-in marks both empty boxes.
import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/student_desk.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/core/widgets/grouped_panel.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/presentation/rate_service_sheet.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart' show offeredSaleFormats;

import '../support/dashboard_driver.dart';
import '../support/practice_sales.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';
import 'student_laptop_final_review_test.dart' show postClaimedRequest;

/// The reviewer's window.
const Size laptop = Size(1280, 800);

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// True when the keyboard is on the thing with [key] (or on something inside it).
bool keyboardOn(WidgetTester tester, String key) => keyboardIn(tester, keyed(key));

/// True when the keyboard is on what [found] finds (or on something inside it).
bool keyboardIn(WidgetTester tester, Finder found) {
  final BuildContext? at = FocusManager.instance.primaryFocus?.context;
  if (at is! Element) return false;
  if (found.evaluate().isEmpty) return false;
  final Element target = tester.element(found.first);
  if (identical(at, target)) return true;
  bool inside = false;
  at.visitAncestorElements((Element e) {
    inside = identical(e, target);
    return !inside;
  });
  return inside;
}

/// True when the thing with [key] draws the focus ring now: a button's ring, or a text box's outline of two points
/// of the bright blue (the chat box's).
bool ringShows(WidgetTester tester, String key) =>
    find
        .descendant(of: keyed(key), matching: find.byType(CustomPaint), matchRoot: true)
        .evaluate()
        .map((Element e) => (e.widget as CustomPaint).foregroundPainter)
        .whereType<DeskFocusRing>()
        .any((DeskFocusRing ring) => ring.show) ||
    boxRingShows(tester, key);

/// True when the text box with [key] has the chat box's ring: an outline of two points of the bright blue.
bool boxRingShows(WidgetTester tester, String key) {
  bool ringed(BorderSide side) => side.color == AppColors.brandBlueBright && side.width == AppDesk.focusRing;
  final Finder boxes = find.descendant(of: keyed(key), matching: find.byType(DecoratedBox), matchRoot: true);
  for (final Element e in boxes.evaluate()) {
    final Decoration d = (e.widget as DecoratedBox).decoration;
    if (d is ShapeDecoration && d.shape is OutlinedBorder && ringed((d.shape as OutlinedBorder).side)) return true;
    if (d is BoxDecoration && d.border is Border && ringed((d.border! as Border).top)) return true;
  }
  return false;
}

Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

Future<void> shiftTab(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await tester.pumpAndSettle();
}

/// Presses Tab until the keyboard is on [key] (at most [most] times), and checks the ring shows there. [byRing]: for a
/// part whose keyboard place is the widget around it (a part of the price switch), the ring alone says it is there.
Future<void> tabTo(WidgetTester tester, String key, {int most = 40, bool byRing = false}) async {
  bool there() => byRing ? ringShows(tester, key) : keyboardOn(tester, key);
  for (int i = 0; i < most && !there(); i++) {
    await press(tester, LogicalKeyboardKey.tab);
  }
  expect(there(), isTrue, reason: 'Tab reaches $key, not ${focusedAt()}');
  expect(ringShows(tester, key), isTrue, reason: 'the ring shows on $key');
}

/// Presses Tab until the keyboard is on something keyed with [prefix] (at most [most] times); its key.
Future<String> tabToPrefix(WidgetTester tester, String prefix, {int most = 80}) async {
  for (int i = 0; i < most && !focusedAt().startsWith(prefix); i++) {
    await press(tester, LogicalKeyboardKey.tab);
  }
  final String at = focusedAt();
  expect(at, startsWith(prefix));
  expect(ringShows(tester, at), isTrue, reason: 'the ring shows on $at');
  return at;
}

/// The keys (of [keys]) Tab stops on, in order, from where the keyboard is until [last].
Future<List<String>> stopsUntil(WidgetTester tester, List<String> keys, String last, {int most = 40}) async {
  final List<String> seen = <String>[];
  for (int i = 0; i < most; i++) {
    await press(tester, LogicalKeyboardKey.tab);
    for (final String key in keys) {
      if (keyboardOn(tester, key) && (seen.isEmpty || seen.last != key)) seen.add(key);
    }
    if (keyboardOn(tester, last)) break;
  }
  return seen;
}

/// Whether a screen reader hears the thing with [key] as chosen: ticked (a box or a radio button; a browser reads a
/// button's "selected" alone as "current").
bool heardChosen(WidgetTester tester, String key) => tester
        .getSemantics(find.descendant(of: keyed(key), matching: find.byType(Semantics), matchRoot: true).first)
        .getSemanticsData()
        .flagsCollection
        .isChecked ==
    CheckedState.isTrue;

/// Whether a screen reader hears the thing with [key] as selected.
bool heardSelected(WidgetTester tester, String key) => tester
        .getSemantics(find.descendant(of: keyed(key), matching: find.byType(Semantics), matchRoot: true).first)
        .getSemanticsData()
        .flagsCollection
        .isSelected ==
    Tristate.isTrue;

/// The first key on screen that starts with [prefix] (and is not [not]).
String firstKeyWith(String prefix, {String? not}) {
  for (final Element e in find.byWidgetPredicate((Widget w) {
    final Key? k = w.key;
    return k is ValueKey<String> && k.value.startsWith(prefix) && k.value != not;
  }, skipOffstage: false).evaluate()) {
    return (e.widget.key! as ValueKey<String>).value;
  }
  throw StateError('nothing keyed $prefix…');
}

/// The nearest key around where the keyboard is, for a failing test's reason.
String focusedAt() {
  final BuildContext? at = FocusManager.instance.primaryFocus?.context;
  if (at is! Element) return 'nothing';
  String found = 'no key';
  at.visitAncestorElements((Element e) {
    final Key? k = e.widget.key;
    if (k is ValueKey<String>) {
      found = k.value;
      return false;
    }
    return true;
  });
  return found;
}

String where(WidgetTester tester) =>
    containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.matches.last.matchedLocation;

/// Checks the listing form's price switch: one keyboard stop per part it shows (Price, Free and, in the practice copy,
/// Auction), each inside the switch, holding its own part's word and no other. (Also run on the server build's two
/// parts: test_server/sell_form_test.dart.)
void expectSaleKindStopsOverTheirParts(WidgetTester tester) {
  final Rect switchBox = tester.getRect(keyed('post-sale-kind'));
  final Finder stops = find.byWidgetPredicate((Widget w) {
    final Key? k = w.key;
    return k is ValueKey<String> && k.value.startsWith('post-sale-kind-');
  });
  final List<SaleFormat> shown = offeredSaleFormats;
  expect(stops, findsNWidgets(shown.length), reason: 'one stop per part shown');
  for (final SaleFormat format in shown) {
    final Rect stop = tester.getRect(keyed('post-sale-kind-${format.name}'));
    expect(stop.left, greaterThanOrEqualTo(switchBox.left - 0.5), reason: '${format.name} starts inside the switch');
    expect(stop.right, lessThanOrEqualTo(switchBox.right + 0.5), reason: '${format.name} ends inside the switch');
    for (final SaleFormat other in shown) {
      final Offset word =
          tester.getCenter(find.descendant(of: keyed('post-sale-kind'), matching: find.text(other.formLabel)));
      expect(stop.contains(word), other == format,
          reason: 'the ${format.name} stop ${other == format ? 'holds' : 'keeps off'} "${other.formLabel}"');
    }
  }
}

/// Checks that what [found] finds is on a laptop page's scrolling area with its bottom at least the room a page keeps
/// around what Tab reaches (the soft edge and a little air: 40 points) above the foot. (Also run on the server build:
/// test_server/sell_form_test.dart.)
void expectWholeAboveFoot(WidgetTester tester, Finder found) {
  final Rect room =
      tester.getRect(find.descendant(of: find.byType(StudentDeskPage), matching: find.byType(CustomScrollView)).first);
  final Rect r = tester.getRect(found.first);
  const double clear = AppMetrics.chromeFade + AppSpace.s24;
  expect(r.top, greaterThanOrEqualTo(room.top + AppMetrics.chromeFade - 0.5), reason: '$found starts under the top');
  expect(r.bottom, lessThanOrEqualTo(room.bottom - clear + 0.5),
      reason: '$found ends at ${r.bottom}; the foot starts at ${room.bottom}');
}

Future<void> openStudentAt(WidgetTester tester, String address, {Size size = laptop}) async {
  await pumpApp(tester, signedIn: true);
  await useWindow(tester, size);
  await openAddress(tester, address);
}

void main() {
  setUpAll(loadRealFontOnPhone);

  group('K1 the request form', () {
    testOnDesktop('Tab reaches "Item" and "Service"; Space chooses one, which is heard as selected, and types '
        'nothing into Details', (WidgetTester tester) async {
      final SemanticsHandle reader = tester.ensureSemantics();
      await openStudentAt(tester, RoutePaths.newBounty);
      // The three-way question is the form's first (P6, 2026-12-20), before the title.
      await tabTo(tester, 'bounty-kind-item');
      await press(tester, LogicalKeyboardKey.space);
      expect(heardSelected(tester, 'bounty-kind-item'), isTrue);
      expect(heardSelected(tester, 'bounty-kind-service'), isFalse);
      await tabTo(tester, 'bounty-kind-service', most: 1);
      await press(tester, LogicalKeyboardKey.enter);
      expect(heardSelected(tester, 'bounty-kind-service'), isTrue);
      expect(heardSelected(tester, 'bounty-kind-item'), isFalse);
      // Past the Meal choice, the title (after the question since 2026-12-20) and the category.
      await tabTo(tester, 'bounty-details', most: 4);
      expect(find.descendant(of: keyed('bounty-details'), matching: find.byType(EditableText)), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.descendant(of: keyed('bounty-details'), matching: find.byType(EditableText)))
            .controller
            .text,
        '',
      );
      reader.dispose();
    });
  });

  group('K2 K3 the listing and service forms', () {
    testOnDesktop('the listing form: Category, Type, Condition, the price switch, the majors, the pickup spot and '
        'the photo are Tab stops, each with the ring, and Space or Enter chooses', (WidgetTester tester) async {
      final SemanticsHandle reader = tester.ensureSemantics();
      await openStudentAt(tester, RoutePaths.postListing);
      await tabTo(tester, 'post-title');
      final String category = firstKeyWith('post-category-');
      await tabTo(tester, category, most: 3);
      await press(tester, LogicalKeyboardKey.space);
      expect(heardSelected(tester, category), isTrue);
      // Electronics has kinds of its own: its Type chips follow the categories.
      await tabTo(tester, 'post-category-electronics');
      await press(tester, LogicalKeyboardKey.enter);
      expect(heardSelected(tester, 'post-category-electronics'), isTrue);
      final String type = firstKeyWith('post-type-', not: 'post-type-label');
      await tabTo(tester, type);
      await press(tester, LogicalKeyboardKey.space);
      expect(heardSelected(tester, type), isTrue);
      final String condition = firstKeyWith('post-condition-');
      await tabTo(tester, condition);
      await press(tester, LogicalKeyboardKey.space);
      expect(heardSelected(tester, condition), isTrue);
      await tabTo(tester, 'post-sale-kind-free');
      await press(tester, LogicalKeyboardKey.space);
      expect(find.byKey(const Key('post-free-note')), findsOneWidget, reason: 'Free is chosen');
      // Shift+Tab goes back one part: Price.
      await shiftTab(tester);
      expect(ringShows(tester, 'post-sale-kind-priced'), isTrue);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byKey(const Key('post-free-note')), findsNothing);
      final String major = firstKeyWith('post-major-');
      await tabTo(tester, major);
      await press(tester, LogicalKeyboardKey.space);
      expect(heardSelected(tester, major), isTrue);
      final String spot = firstKeyWith('post-pickup-');
      await tabTo(tester, spot);
      await press(tester, LogicalKeyboardKey.space);
      expect(heardSelected(tester, spot), isTrue);
      await tabTo(tester, 'post-description');
      await tabTo(tester, 'post-photo-add');
      reader.dispose();
    });

    // Browser run of 2026-12-17: the stops were laid over the switch's whole column, not over its parts.
    testOnDesktop('the price switch: one stop per part shown, each lying over its own part and inside the switch', (
      WidgetTester tester,
    ) async {
      await openStudentAt(tester, RoutePaths.postListing);
      expectSaleKindStopsOverTheirParts(tester);
    });

    testOnDesktop('the service form: "Kind of service" is a Tab stop; Space chooses it, heard as selected', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle reader = tester.ensureSemantics();
      await openStudentAt(tester, RoutePaths.newService);
      await tabTo(tester, 'service-name');
      final String kind = firstKeyWith('service-category-');
      await tabTo(tester, kind, most: 2);
      await press(tester, LogicalKeyboardKey.space);
      expect(heardSelected(tester, kind), isTrue);
      await tabTo(tester, 'service-description', most: 20);
      reader.dispose();
    });
  });

  group('R a confirm dialog\'s first stop is its safe choice', () {
    testOnDesktop('"Discard changes?" opened from the rail: the first Tab is on "Keep editing", Enter keeps editing',
        (WidgetTester tester) async {
      await openStudentAt(tester, RoutePaths.postListing);
      await tester.enterText(find.descendant(of: keyed('post-title'), matching: find.byType(EditableText)), 'Lamp');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tab-home')).last);
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.tab);
      expect(keyboardOn(tester, 'discard-keep'), isTrue,
          reason: 'the first Tab is on the safe choice, not ${focusedAt()}');
      expect(ringShows(tester, 'discard-keep'), isTrue);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Discard changes?'), findsNothing);
      expect(where(tester), RoutePaths.postListing);
    });
  });

  group('S the listing form keeps what Tab reaches in view', () {
    testOnDesktop('every stop from the title to the description is wholly in view, clear of the soft edges and the '
        'foot', (WidgetTester tester) async {
      await openStudentAt(tester, RoutePaths.postListing);
      await tabTo(tester, 'post-title');
      final Rect room = tester.getRect(
        find.descendant(of: find.byType(StudentDeskPage), matching: find.byType(CustomScrollView)).first,
      );
      final Rect foot = tester.getRect(keyed('post-submit'));
      expect(room.bottom, lessThan(foot.top));
      final List<String> seen = <String>[];
      for (int i = 0; i < 60 && !keyboardOn(tester, 'post-description'); i++) {
        await press(tester, LogicalKeyboardKey.tab);
        final String at = focusedAt();
        seen.add(at);
        final Rect r = tester.getRect(keyed(at).first);
        // The ring is drawn 4 points outside; the soft edge is 16 points deep.
        expect(r.top - 4, greaterThanOrEqualTo(room.top + AppMetrics.chromeFade - 0.5), reason: '$at under the top');
        expect(r.bottom + 4, lessThanOrEqualTo(room.bottom - AppMetrics.chromeFade + 0.5),
            reason: '$at under the foot');
      }
      expect(seen, containsAll(<String>['post-price', 'post-description']));
    });

    // Browser run of 2026-12-17: Tab to the description stopped with the box just above the foot, its line under the
    // panel ("Meet somewhere public…") hidden behind the foot.
    testOnDesktop('Tab to the description brings the box and the line under its panel into view, 40 points clear of '
        'the foot', (WidgetTester tester) async {
      await openStudentAt(tester, RoutePaths.postListing);
      await tabTo(tester, 'post-title');
      await tabTo(tester, 'post-description', most: 60);
      expectWholeAboveFoot(tester, keyed('post-description'));
      expectWholeAboveFoot(tester, find.textContaining('Meet somewhere public on campus'));
    });

    testOnDesktop('the request form and the service form: Tab to the last box brings the line under it into view too',
        (WidgetTester tester) async {
      await openStudentAt(tester, RoutePaths.newBounty);
      await tabTo(tester, 'bounty-title');
      await tabTo(tester, 'bounty-budget', most: 20);
      expectWholeAboveFoot(tester, find.textContaining('Whole dollars.'));
      await openStudentAt(tester, RoutePaths.newService);
      await tabTo(tester, 'service-name');
      await tabTo(tester, 'service-area', most: 30);
      expectWholeAboveFoot(tester, keyed('service-foot-area'));
    });
  });

  group('K4 Home, the boards and Bookmarks', () {
    testOnDesktop('Home: a category chip, "More", "See all", a card, its bookmark and an auction card are Tab stops; '
        'Space ticks the chip, Enter opens the card', (WidgetTester tester) async {
      final SemanticsHandle reader = tester.ensureSemantics();
      await pumpApp(tester, signedIn: true);
      await useWindow(tester, laptop);
      final String chip = firstKeyWith('browse-');
      await tabTo(tester, chip, most: 20);
      await press(tester, LogicalKeyboardKey.space);
      expect(heardChosen(tester, chip), isTrue);
      await press(tester, LogicalKeyboardKey.space);
      expect(heardChosen(tester, chip), isFalse);
      await tabTo(tester, 'home-categories-more', most: 20);
      await press(tester, LogicalKeyboardKey.enter);
      expect(tester.widget<Text>(find.descendant(of: keyed('home-categories-more'), matching: find.byType(Text))).data,
          'Less');
      // "See all" of the first row.
      final Finder seeAll =
          find.descendant(of: keyed('home-row-history'), matching: find.widgetWithText(GestureDetector, 'See all'));
      for (int i = 0; i < 30 && !keyboardIn(tester, seeAll); i++) {
        await press(tester, LogicalKeyboardKey.tab);
      }
      expect(keyboardIn(tester, seeAll), isTrue, reason: 'Tab reaches See all');
      expect(
        find
            .descendant(of: seeAll, matching: find.byType(CustomPaint))
            .evaluate()
            .map((Element e) => (e.widget as CustomPaint).foregroundPainter)
            .whereType<DeskFocusRing>()
            .any((DeskFocusRing ring) => ring.show),
        isTrue,
      );
      final String card = firstKeyWith('card-history-');
      await tabTo(tester, card, most: 3);
      final String id = card.substring('card-history-'.length);
      await tabTo(tester, 'save-history-$id', most: 1);
      final String auction = await tabToPrefix(tester, 'card-auctions-');
      await press(tester, LogicalKeyboardKey.enter);
      expect(where(tester), '/listing/${auction.substring('card-auctions-'.length)}');
      expect(where(tester), startsWith('/listing/'));
      reader.dispose();
    });

    testOnDesktop('the Service Hub: "Create Service" and every service card are Tab stops; Enter opens one', (
      WidgetTester tester,
    ) async {
      await openStudentAt(tester, RoutePaths.services);
      await tabTo(tester, 'service-post', most: 40);
      final List<String> cards = <String>[
        for (final Element e in find.byWidgetPredicate((Widget w) {
          final Key? k = w.key;
          return k is ValueKey<String> && RegExp(r'^business-b\d+$').hasMatch(k.value);
        }).evaluate())
          (e.widget.key! as ValueKey<String>).value,
      ];
      expect(cards, isNotEmpty);
      for (final String card in cards) {
        await tabTo(tester, card, most: 60);
      }
      await press(tester, LogicalKeyboardKey.enter);
      expect(where(tester), startsWith('/service/'));
    });

    testOnDesktop('the Bounty Board: every request note is a Tab stop; Enter opens one', (WidgetTester tester) async {
      await openStudentAt(tester, RoutePaths.bounties);
      final List<String> notes = <String>[
        for (final Element e in find.byWidgetPredicate((Widget w) {
          final Key? k = w.key;
          // A meal note's action word at its foot is part of its note (2026-12-20), not a stop of its own.
          return k is ValueKey<String> && RegExp(r'^bounty-note-(?!who-|status-|action-)').hasMatch(k.value);
        }).evaluate())
          (e.widget.key! as ValueKey<String>).value,
      ];
      expect(notes, isNotEmpty);
      for (final String note in notes) {
        await tabTo(tester, note, most: 60);
      }
      await press(tester, LogicalKeyboardKey.enter);
      expect(where(tester), startsWith('/bounty/'));
    });

    testOnDesktop('Bookmarks: a bookmarked item card and its bookmark, then a service and its bookmark, are Tab stops; '
        'Space on a bookmark takes it out', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await useWindow(tester, laptop);
      containerOf(tester).read(savedListingIdsProvider.notifier).toggle('p2');
      containerOf(tester).read(bookmarkedBusinessIdsProvider.notifier).toggle('b01');
      await openAddress(tester, RoutePaths.bookmarks);
      final String card = firstKeyWith('card-saved-');
      await tabTo(tester, card, most: 30);
      final String id = card.substring('card-saved-'.length);
      await tabTo(tester, 'save-saved-$id', most: 1);
      await press(tester, LogicalKeyboardKey.space);
      expect(keyed(card), findsNothing, reason: 'the bookmark was taken out');
      await tester.tap(keyed('bookmarks-tab-services').last);
      await tester.pumpAndSettle();
      await tabTo(tester, 'bookmarked-service-b01', most: 30);
      await tabTo(tester, 'bookmarked-service-disc-b01', most: 2);
      await press(tester, LogicalKeyboardKey.space);
      expect(keyed('bookmarked-service-b01'), findsNothing, reason: 'the bookmark was taken out');
    });
  });

  group('K5 the settle page, a service\'s ratings, a failed message', () {
    testOnDesktop('the settle page: the student who claimed it is a Tab stop, chosen by Space and heard as chosen', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle reader = tester.ensureSemantics();
      await pumpApp(tester, signedIn: true);
      await useWindow(tester, laptop);
      final String id = postClaimedRequest(tester);
      await openAddress(tester, RoutePaths.settleBounty(id));
      final String row = await tabToPrefix(tester, 'settle-claimant-', most: 20);
      expect(heardChosen(tester, row), isFalse);
      await press(tester, LogicalKeyboardKey.space);
      expect(heardChosen(tester, row), isTrue);
      reader.dispose();
    });

    testOnDesktop('a service\'s page: the folded ratings row and "Rate this service" are Tab stops; Enter opens', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
      await useWindow(tester, laptop);
      await openAddress(tester, RoutePaths.service('b01'));
      await tabTo(tester, 'flyer-ratings-fold', most: 30);
      await press(tester, LogicalKeyboardKey.enter);
      expect(keyed('flyer-ratings-open'), findsOneWidget);
      await tabTo(tester, 'flyer-rate', most: 10);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(RateServiceSheet), findsOneWidget);
    });

    testOnDesktop('a failed message: "Try again" is a Tab stop, read out on its own, and Enter sends it again', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle reader = tester.ensureSemantics();
      await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
      await useWindow(tester, laptop);
      final ProviderContainer c = containerOf(tester);
      c.read(simulatedStudentsProvider.notifier).set(on: false);
      const ChatSubject lamp =
          ChatSubject(kind: ChatSubjectKind.item, id: 'p2', title: 'Desk lamp with USB charging port',
              route: '/listing/p2');
      final SendAttempt first =
          c.read(messagesWritesProvider).send(peerId: 's1', peerName: 'Moshe Kaplowitz', subject: lamp, text: 'First');
      await tester.pump(messageSendLatency);
      await tester.pumpAndSettle();
      final String id = first.conversationId!;
      await openAddress(tester, RoutePaths.chat(id));
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      await tester.enterText(find.byKey(const Key('chat-box')).last, 'Still there?');
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.enter);
      await tester.pump(messageSendLatency);
      await tester.pumpAndSettle();
      final ChatMessage failed = c.read(conversationProvider(id))!.latest!;
      expect(failed.status, MessageStatus.failed);
      expect(keyed('chat-retry-${failed.id}'), findsOneWidget);
      // A screen reader reaches "Try again" as a button of its own (it was inside the message's "You wrote: …").
      final SemanticsData retry = tester.getSemantics(keyed('chat-retry-${failed.id}')).getSemanticsData();
      expect(retry.label, 'Try again');
      expect(retry.flagsCollection.isButton, isTrue);
      expect(retry.hasAction(SemanticsAction.tap), isTrue);
      c.read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      await shiftTab(tester);
      await tabTo(tester, 'chat-retry-${failed.id}', most: 3).catchError((Object _) async {
        await tabTo(tester, 'chat-retry-${failed.id}', most: 60);
      });
      await press(tester, LogicalKeyboardKey.enter);
      await tester.pump(messageSendLatency);
      await tester.pumpAndSettle();
      expect(c.read(conversationProvider(id))!.latest!.status, MessageStatus.sent);
      reader.dispose();
    });
  });

  group('K6 the practice sign-in', () {
    testOnDesktop('"Try the demo": every person is a Tab stop; Enter signs in as that person', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await useWindow(tester, laptop);
      await tabTo(tester, 'login-demo', most: 12);
      await press(tester, LogicalKeyboardKey.enter);
      final List<String> people = <String>[
        for (final Element e in find.byWidgetPredicate((Widget w) {
          final Key? k = w.key;
          return k is ValueKey<String> && k.value.startsWith('demo-sign-in-');
        }).evaluate())
          (e.widget.key! as ValueKey<String>).value,
      ];
      expect(people, isNotEmpty);
      for (final String person in people) {
        await tabTo(tester, person, most: people.length + 2);
      }
      await press(tester, LogicalKeyboardKey.enter);
      expect(where(tester), isNot(RoutePaths.login));
    });
  });

  group('F a laptop\'s text boxes show the chat box\'s ring while typed in', () {
    testOnDesktop('the sign-in page: the box with the keyboard has the ring, the other not', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await useWindow(tester, laptop);
      await tabTo(tester, 'login-username', most: 12);
      expect(boxRingShows(tester, 'login-password'), isFalse);
      await press(tester, LogicalKeyboardKey.tab);
      expect(boxRingShows(tester, 'login-password'), isTrue);
      expect(boxRingShows(tester, 'login-username'), isFalse);
    });

    testOnDesktop('the forms and the settle page\'s words: each box reached has the ring', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      await useWindow(tester, laptop);
      for (final (String address, String box) in <(String, String)>[
        (RoutePaths.postListing, 'post-title'),
        (RoutePaths.newService, 'service-name'),
        (RoutePaths.newBounty, 'bounty-title'),
      ]) {
        await openAddress(tester, address);
        await tabTo(tester, box, most: 20);
        expect(boxRingShows(tester, box), isTrue, reason: box);
        await tester.tap(find.byKey(const Key('tab-home')).last);
        await tester.pumpAndSettle();
      }
      final String id = postClaimedRequest(tester);
      await openAddress(tester, RoutePaths.settleBounty(id));
      await tabTo(tester, 'settle-text', most: 30);
      expect(boxRingShows(tester, 'settle-text'), isTrue);
    });

    testOnPhone('on a phone a box being typed in keeps its hairline', (WidgetTester tester) async {
      await pumpApp(tester);
      await tester.tap(find.descendant(of: keyed('login-username'), matching: find.byType(EditableText)));
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus?.context?.widget, isA<Focus>());
      expect(boxRingShows(tester, 'login-username'), isFalse);
      await pumpApp(tester, signedIn: true);
      await openAddress(tester, RoutePaths.newBounty);
      await tester.tap(find.descendant(of: keyed('bounty-title'), matching: find.byType(EditableText)));
      await tester.pumpAndSettle();
      expect(boxRingShows(tester, 'bounty-title'), isFalse);
    });
  });

  group('R rings that keep clear', () {
    /// Where the focus ring is drawn round the words [words] (a link draws it round its words).
    Rect ringRound(WidgetTester tester, String words) =>
        tester.getRect(find.text(words).last).inflate(AppDesk.focusGap + AppDesk.focusRing);

    testOnDesktop('"Create an account" and "Try the demo": the ring is round the words, clear of "Sign in"', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await useWindow(tester, laptop);
      final Rect signIn = tester.getRect(keyed('login-submit'));
      for (final (String key, String words) in <(String, String)>[
        ('login-create', 'Create an account'),
        ('login-demo', 'Try the demo'),
      ]) {
        await tabTo(tester, key, most: 12);
        final Rect ring = ringRound(tester, words);
        expect(ring.top - signIn.bottom, greaterThanOrEqualTo(AppSpace.s8), reason: key);
        final Rect card = tester.getRect(find.byKey(const Key('sign-in-card')));
        expect(ring.left, greaterThan(card.left), reason: key);
        expect(ring.right, lessThan(card.right), reason: key);
      }
    });

    testOnDesktop('"Is it already on LCM?": a suggestion row\'s ring is drawn inside the row, where nothing cuts it',
        (WidgetTester tester) async {
      await openStudentAt(tester, RoutePaths.newBounty);
      await tester.enterText(
        find.descendant(of: keyed('bounty-title'), matching: find.byType(EditableText)),
        'Desk lamp',
      );
      await tester.tap(keyed('bounty-kind-item').last);
      await pickBountyCategory(tester, 'home-furniture-kitchen');
      await tester.enterText(
        find.descendant(of: keyed('bounty-details'), matching: find.byType(EditableText)),
        'For my dorm desk.',
      );
      await tester.enterText(find.descendant(of: keyed('bounty-budget'), matching: find.byType(EditableText)), '15');
      await tester.pumpAndSettle();
      await tester.tap(keyed('bounty-submit').last);
      await tester.pumpAndSettle();
      expect(find.text('Is it already on LCM?'), findsOneWidget);
      final String row = await tabToPrefix(tester, 'suggestion-', most: 10);
      final DeskFocusRing ring = find
          .descendant(of: keyed(row), matching: find.byType(CustomPaint), matchRoot: true)
          .evaluate()
          .map((Element e) => (e.widget as CustomPaint).foregroundPainter)
          .whereType<DeskFocusRing>()
          .firstWhere((DeskFocusRing r) => r.show);
      expect(ring.inside, isTrue);
    });

  });

  group('W wording and marking', () {
    testOnDesktop('the request form: posted by keyboard with no choice made, "Item or service" is marked in red, in '
        'view', (WidgetTester tester) async {
      await openStudentAt(tester, RoutePaths.newBounty);
      await tabTo(tester, 'bounty-submit', most: 20);
      await press(tester, LogicalKeyboardKey.enter);
      expect(keyed('bounty-error-kind'), findsOneWidget);
      final Rect line = tester.getRect(keyed('bounty-error-kind'));
      final Rect room = tester.getRect(
        find.descendant(of: find.byType(StudentDeskPage), matching: find.byType(CustomScrollView)).first,
      );
      expect(line.top, greaterThanOrEqualTo(room.top));
      expect(line.bottom, lessThanOrEqualTo(room.bottom));
    });

    testOnDesktop('the sign-in: Enter on "Sign in" with both boxes empty marks both; typing a name clears only its '
        'mark', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await useWindow(tester, laptop);
      await tabTo(tester, 'login-submit', most: 12);
      await press(tester, LogicalKeyboardKey.enter);
      expect(keyed('login-username-error'), findsOneWidget);
      expect(keyed('login-password-error'), findsOneWidget);
      await tester.enterText(find.descendant(of: keyed('login-username'), matching: find.byType(EditableText)), 'yoni');
      await tester.pumpAndSettle();
      expect(keyed('login-username-error'), findsNothing);
      expect(keyed('login-password-error'), findsOneWidget);
    });

    testOnDesktop('"Is LCM up?" in the practice copy says it has no server; Bookmarks\' empty Items tab says "Use"', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await useWindow(tester, laptop);
      await tester.tap(keyed('login-status').last);
      await tester.pumpAndSettle();
      expect(find.text('The server and its database both answer.'), findsOneWidget);
      expect(find.text('This practice copy has no server, so these answers are made up.'), findsOneWidget);
      await pumpApp(tester, signedIn: true);
      await useWindow(tester, laptop);
      await openAddress(tester, RoutePaths.bookmarks);
      expect(find.text('Use the bookmark on any listing to keep it here.'), findsOneWidget);
      expect(find.textContaining('Tap the bookmark'), findsNothing);
    });

    test('a form\'s failure sentence has no dash; a bookmark\'s speaks of no entries', () {
      expect(const Failed(FailureReason.noConnection).sentence('Not posted'),
          "Not posted: LCM can't reach its server from this network. Your entries are kept. Try again.");
      expect(const Failed(FailureReason.serviceDown).sentence('Not saved'),
          'Not saved: LCM did not answer. Your entries are kept. Try again.');
      expect(bookmarkTroubleWords(const Failed(FailureReason.noConnection), on: true),
          "Not bookmarked: LCM can't reach its server from this network. Try again.");
    });
  });

  group('M the developer dashboard\'s Health page at 1280 x 800', () {
    testOnDesktop('Matching: the explanation first, the table one line to a row with room between its headings, what '
        'it counts, the button\'s words, and a result that moves nothing; the newest table change has its date', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester, size: laptop);
      demoApi(tester).matchingFillTakes = Duration.zero;
      await go(tester, DeskSection.health);
      final Rect note = tester.getRect(keyed('dash-matching-note'));
      expect(note.top, lessThan(tester.getRect(keyed('dash-matching-head')).top), reason: 'the words come first');
      expect(note.bottom, lessThanOrEqualTo(laptop.height), reason: 'in an 800-point window');
      for (final String row in <String>['head', 'listings', 'services', 'requests']) {
        for (final Element e
            in find.descendant(of: keyed('dash-matching-$row'), matching: find.byType(RichText)).evaluate()) {
          final RenderParagraph p = e.renderObject! as RenderParagraph;
          // One line: less than two lines' height.
          expect(p.size.height, lessThan(2 * p.text.style!.fontSize!), reason: '"${p.text.toPlainText()}" on one line');
        }
      }
      // The headings end at their cells' right edges: the room between "Up to date" and "Out of date" is the second
      // cell's width less the second heading's own (it was 4 points).
      final List<Element> heads =
          find.descendant(of: keyed('dash-matching-head'), matching: find.byType(RichText)).evaluate().toList();
      final RenderParagraph outOfDate = heads[2].renderObject! as RenderParagraph;
      final double between = tester.getRect(find.byWidget(heads[2].widget)).right -
          outOfDate.getMaxIntrinsicWidth(double.infinity) -
          tester.getRect(find.byWidget(heads[1].widget)).right;
      expect(between, greaterThanOrEqualTo(AppSpace.s12), reason: 'Up to date, Out of date');
      expect(tester.widget<DashQuiet>(keyed('dash-matching-counted')).text,
          'Counted: listings and services that are available, and Looking For posts that are open.');
      final Finder fill = find.descendant(of: keyed('dash-matching-fill'), matching: find.byType(DeskButton));
      expect(tester.widget<DeskButton>(fill).label, 'Embed what is missing or out of date');
      await tester.ensureVisible(fill);
      await tester.pumpAndSettle();
      final Rect before = tester.getRect(fill);
      await tester.tap(fill);
      await tester.pumpAndSettle();
      expect(keyed('dash-matching-result'), findsOneWidget);
      expect(tester.getRect(fill), before, reason: 'the button stays under the pointer');
      expect(tester.getRect(keyed('dash-matching-result')).top, greaterThan(before.bottom));
      expect(find.text('20261130065632039 (30 Nov 2026, 6:56 AM UTC)'), findsOneWidget);
    });
  });

  group('A the admin page and an admin\'s Settings', () {
    testOnDesktop('the admin page and an admin\'s Settings keep to a column in the middle at 1280', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoStaffId);
      await useWindow(tester, laptop);
      for (final String address in <String>[RoutePaths.admin, RoutePaths.settings]) {
        containerOf(tester).read(appRouterProvider).go(address);
        await tester.pumpAndSettle();
        final Finder panels = find.byType(GroupedPanel);
        expect(panels, findsWidgets, reason: address);
        for (final Element e in panels.evaluate()) {
          final Rect r = tester.getRect(find.byWidget(e.widget));
          expect(r.width, lessThanOrEqualTo(AppDesk.readingWidth + 2 * AppSpace.gutter), reason: address);
          expect(r.center.dx, closeTo(laptop.width / 2, 1), reason: address);
        }
      }
    });
  });

}
