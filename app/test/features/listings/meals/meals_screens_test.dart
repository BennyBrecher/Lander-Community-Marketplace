// Hefker meals on screen, drawn in a real font (support/real_font.dart): Home's "Meals today" row through a day
// driven by the clock, the two-tap give, Claim and its refusals, taking a meal back, the pass with every element of
// the approved sketch and its "over" state, releasing, the giver's side, and the line LCM writes in the chat.
//
// Each runs on a 375-wide and a 393-wide phone and in laptop windows 1024, 1280 and 1440 wide, as its group says.
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_layout.dart';
import 'package:lcm/core/widgets/ticket_paper.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/bounties/presentation/post_bounty_screen.dart';
import 'package:lcm/features/listings/meals/data/college_time.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_words.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/listings/meals/data/practice_meals.dart';
import 'package:lcm/features/listings/meals/presentation/meal_pass_screen.dart';
import 'package:lcm/features/listings/meals/presentation/meal_pass_ticket.dart';
import 'package:lcm/features/listings/meals/presentation/meals_today_row.dart';
import 'package:lcm/features/listings/presentation/home_screen.dart';
import 'package:lcm/features/listings/presentation/listing_card.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/presentation/conversation_screen.dart';

import '../../../support/pump_app.dart';
import '../../../support/real_font.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Finds [words] as a reader sees them: a space a line never breaks at (which keeps a time or a name on one line) is
/// a space.
Finder said(String words) => find.byWidgetPredicate(
      (Widget w) => w is Text && (w.data ?? '').replaceAll('\u00A0', ' ') == words,
      description: 'the words "$words"',
    );

/// Tuesday 15 December 2026 at [hour]:[minute] on the college's clock.
DateTime at(int hour, [int minute = 0, int second = 0]) => collegeInstant(2026, 12, 15, hour, minute, second);

const MealDay tuesday = MealDay(2026, 12, 15);

/// Dov Brenner's lunch, Naftali Stern's lunch, Meir Danziger's dinner: three of the practice copy's made-up meals.
final String dovsLunch = scriptedMealId(tuesday, 1);
final String avisLunch = scriptedMealId(tuesday, 2);
final String naftalisLunch = scriptedMealId(tuesday, 3);
final String meirsDinner = scriptedMealId(tuesday, 4);

/// A screen to test on: a phone (its size and the strips kept clear at its top and bottom) or a laptop's window.
typedef Screen = ({String name, Size size, double top, double bottom, bool laptop});

const Screen phone375 = (name: 'phone 375 x 812', size: Size(375, 812), top: 47, bottom: 34, laptop: false);
const Screen phone393 = (name: 'phone 393 x 852', size: Size(393, 852), top: 59, bottom: 34, laptop: false);
const Screen shortPhone = (name: 'phone 375 x 667', size: Size(375, 667), top: 20, bottom: 0, laptop: false);

/// The design's reference phone, the one the app's other tests run on.
const Screen phone440 = (name: 'phone 440 x 956', size: Size(440, 956), top: 62, bottom: 34, laptop: false);
const Screen laptop1024 = (name: 'laptop 1024 x 800', size: Size(1024, 800), top: 0, bottom: 0, laptop: true);
const Screen laptop1280 = (name: 'laptop 1280 x 800', size: Size(1280, 800), top: 0, bottom: 0, laptop: true);
const Screen laptop1440 = (name: 'laptop 1440 x 900', size: Size(1440, 900), top: 0, bottom: 0, laptop: true);

const List<Screen> phones = <Screen>[phone375, phone393];
const List<Screen> laptops = <Screen>[laptop1024, laptop1280, laptop1440];
const List<Screen> everyScreen = <Screen>[...phones, ...laptops];

/// The clock the test moves.
class Clock {
  Clock(this.now);
  DateTime now;
}

/// One test per screen in [screens]: a phone test runs as an iPhone, a laptop test as a Mac's browser.
void onEach(List<Screen> screens, String description, Future<void> Function(WidgetTester tester, Screen screen) body) {
  for (final Screen screen in screens) {
    testWidgets(
      '$description (${screen.name})',
      (WidgetTester tester) => body(tester, screen),
      variant: TargetPlatformVariant.only(screen.laptop ? TargetPlatform.macOS : TargetPlatform.iOS),
    );
  }
}

/// The screen the test in hand runs on ([open] sets it).
late Screen _screen;

/// Opens LCM on Home on [screen], signed in as the demo student (or [accountId]), with [clock] as the app's clock, and
/// brings the place of the "Meals today" row into view.
Future<void> open(WidgetTester tester, Screen screen, Clock clock, {String? accountId, bool simulated = true}) async {
  _screen = screen;
  // The app is "opened" at the clock's time, so the made-up listings (and their auctions) are of that day too.
  await pumpApp(tester, signedIn: true, sessionId: accountId, now: clock.now, clock: () => clock.now);
  if (!simulated) containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
  final double ratio = screen.laptop ? 1 : phonePixelRatio;
  tester.view.devicePixelRatio = ratio;
  tester.view.physicalSize = screen.size * ratio;
  tester.view.padding = FakeViewPadding(top: screen.top * ratio, bottom: screen.bottom * ratio);
  tester.view.viewPadding = tester.view.padding;
  await tester.pumpAndSettle();
  await toMeals(tester);
}

/// Home's own scrolling area.
Finder homeScroll() => find.ancestor(of: find.byType(HomeRowSection).first, matching: find.byType(Scrollable)).first;

/// Brings the place of the "Meals today" row into view. With a meal to show it is the first thing in Home's content,
/// at both sizes (2026-12-17). With only its one line that nobody is giving it is lower: on a phone under the first
/// row, still on the first screen; in a laptop's window under the second row, a turn of the wheel down. There Home
/// is scrolled until the foot of the second row is in the upper half of the window, so the row, when there is one,
/// is on screen and built (and "no row" really means no row).
Future<void> toMeals(WidgetTester tester) async {
  if (!_screen.laptop) return;
  final ScrollPosition position = tester.state<ScrollableState>(homeScroll()).position;
  position.jumpTo(0);
  await tester.pumpAndSettle();
  if (app(tester).read(mealsRowLeadsProvider)) return;
  // The foot of the second row, brought to two fifths of the way down the window.
  final double under = tester.getRect(find.byType(HomeRowSection).at(1)).bottom;
  position.jumpTo((under - _screen.size.height * 0.4).clamp(0, position.maxScrollExtent).toDouble());
  await tester.pumpAndSettle();
}

/// Moves the clock to [moment] and lets the app notice, as the minute's tick would.
Future<void> moveTo(WidgetTester tester, Clock clock, DateTime moment) async {
  clock.now = moment;
  await tester.pump(mealsRefreshEvery);
  await tester.pumpAndSettle();
  await toMeals(tester);
}

/// Taps the thing with [key], bringing it into view first (a stub further along the phone's sideways row).
Future<void> tap(WidgetTester tester, String key) async {
  // To the middle of whatever scrolls it, clear of the bars that float over the page's top and bottom.
  await Scrollable.ensureVisible(tester.element(keyed(key).last), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(keyed(key).last);
  await tester.pumpAndSettle();
}

/// Lets a toast leave (it stays four seconds), so it is not in the way of the next tap.
Future<void> toastGone(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

ProviderContainer app(WidgetTester tester) => containerOf(tester);

/// Every bit of text under [where] that ends cut ("…" or lines left out).
List<String> cutIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines) (e.widget as RichText).text.toPlainText(),
    ];

/// Every word under [where], as drawn, in reading order. (An icon is drawn as a letter of an icon font: left out.)
///
/// Read with ordinary spaces: a clock time is held on one line with a no-break space ("4:30 PM", 2026-12-21), which
/// is the same words.
List<String> wordsIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if (!((e.widget as RichText).text.style?.fontFamily ?? '').contains('Icons') &&
            // The card's small label (Free, Trade, Wanted, 2026-12-20) is not one of its words here.
            !<String>{'FREE', 'TRADE', 'WANTED'}.contains((e.widget as RichText).text.toPlainText()))
          (e.widget as RichText).text.toPlainText().replaceAll('\u00A0', ' '),
    ];

/// The pass's one sentence as a reader sees it. (Each name in it is held on one line by spaces a line never breaks
/// at; here they are plain spaces again.)
String sentenceOn(WidgetTester tester) =>
    tester.widget<Text>(keyed('meal-pass-sentence')).data!.replaceAll('\u00A0', ' ');

/// The words of the stub of the meal [id].
///
/// Read with ordinary spaces: when the row makes room for a second line, a stub's "Claimed by Noam S." keeps the name
/// together with a no-break space (keepLastTwo), which is the same words (2026-12-20: the row now makes that room
/// whenever some card's first line needs it, so the glue shows up at more widths).
List<String> stubWords(String id) =>
    <String>[for (final String w in wordsIn(keyed('meal-stub-$id'))) w.replaceAll('\u00A0', ' ')];

/// Signs in as [id] in the running app (the practice copy keeps everyone's meals in memory).
Future<void> signInAs(WidgetTester tester, String id) async {
  app(tester).read(sessionProvider.notifier).signOut();
  await tester.pumpAndSettle();
  expect(app(tester).read(sessionProvider.notifier).signInAs(id), isTrue);
  await tester.pumpAndSettle();
  await toMeals(tester);
}

void main() {
  setUpAll(loadRealFontOnPhone);

  group('Home\'s "Meals today" row through a day', () {
    onEach(everyScreen, 'morning to night: nobody giving, meals to claim, then no row at all',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(9));
      await open(tester, screen, clock);
      // 9:00 AM: both meals are open and nobody has given one. The row says so in one line.
      expect(keyed('meals-today'), findsOneWidget);
      expect(said('MEALS TODAY'), findsOneWidget);
      expect(
        wordsIn(keyed('meals-none')).join(),
        'Nobody is giving a meal right now. Want one? Ask for a meal.',
      );
      expect(keyed('meals-give'), findsOneWidget);
      expect(keyed('meals-stubs'), findsNothing);

      // Noon: Dov Brenner's lunch is there to claim.
      await moveTo(tester, clock, at(12));
      expect(keyed('meals-none'), findsNothing);
      expect(stubWords(dovsLunch), <String>['Lunch from Dov B.', 'until 4:30 PM', 'Claim']);
      expect(cutIn(keyed('meals-today')), isEmpty);

      // 2:10 PM: two lunches (the one a made-up student claimed at 12:32 is gone).
      await moveTo(tester, clock, at(14, 10));
      expect(keyed('meal-stub-$avisLunch'), findsNothing);
      expect(stubWords(naftalisLunch), <String>['Lunch from Naftali S.', 'until 4:30 PM', 'Claim']);

      // Between the two release times: lunch is gone, dinner is there.
      await moveTo(tester, clock, at(17, 20));
      expect(keyed('meal-stub-$dovsLunch'), findsNothing);
      expect(stubWords(meirsDinner), <String>['Dinner from Meir D.', 'until 10:30 PM', 'Claim']);

      // After dinner's release time: no row.
      await moveTo(tester, clock, at(22, 30));
      expect(keyed('meals-today'), findsNothing);
      expect(said('MEALS TODAY'), findsNothing);
      // Home's own rows are as they were.
      expect(find.byType(HomeRowSection), findsWidgets);
    });

    onEach(<Screen>[phone393, laptop1280], 'Friday: lunch until 1:30 PM, then no row; Saturday: no row',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(collegeInstant(2026, 12, 18, 12));
      await open(tester, screen, clock);
      expect(stubWords(scriptedMealId(const MealDay(2026, 12, 18), 1)),
          <String>['Lunch from Dov B.', 'until 1:30 PM', 'Claim']);
      await moveTo(tester, clock, collegeInstant(2026, 12, 18, 13, 30));
      expect(keyed('meals-today'), findsNothing);
      await moveTo(tester, clock, collegeInstant(2026, 12, 18, 20));
      expect(keyed('meals-today'), findsNothing);
      await moveTo(tester, clock, collegeInstant(2026, 12, 19, 12));
      expect(keyed('meals-today'), findsNothing);
      // Sunday morning it is back.
      await moveTo(tester, clock, collegeInstant(2026, 12, 20, 11));
      expect(keyed('meals-today'), findsOneWidget);
    });

    onEach(<Screen>[phone393], 'the row comes at a release time by itself, without a minute passing',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(22, 29, 30));
      await open(tester, screen, clock);
      expect(keyed('meals-today'), findsOneWidget);
      // 31 seconds on: the release time has come, and the app asked again a second after it.
      clock.now = at(22, 30, 1);
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      expect(keyed('meals-today'), findsNothing);
    });

    onEach(phones, 'the phone: stubs run sideways from the page margin, and a single stub is as wide as the page',
        (WidgetTester tester, Screen screen) async {
      // 10:50 AM: Dov's lunch alone (the made-up ask comes at 11:10, the first trade at 11:30).
      final Clock clock = Clock(at(10, 50));
      await open(tester, screen, clock);
      final Rect one = tester.getRect(keyed('meal-stub-$dovsLunch'));
      expect(one.left, AppSpace.gutter);
      expect(one.right, screen.size.width - AppSpace.gutter);
      // Its small label (Free, Trade, Wanted) has a line of its own on a phone (2026-12-20).
      expect(one.height, MealStub.heightFor(TextScaler.noScaling));
      // The heading starts at the same margin, above the stub.
      expect(tester.getRect(said('MEALS TODAY')).left, AppSpace.gutter);
      expect(tester.getRect(said('MEALS TODAY')).bottom, lessThan(one.top));
      // With a meal to claim the row is the first thing in Home's content, above row 01, where a student sees it
      // at once (2026-12-17; it used to sit under the first row). The first row starts where the strip ends.
      final Rect strip = tester.getRect(keyed('meals-today'));
      final Rect firstRow = tester.getRect(find.byType(HomeRowSection).first);
      expect(firstRow.top, strip.bottom);
      expect(strip.top, lessThan(firstRow.top));
      expect(strip.top, closeTo(tester.getRect(find.byKey(const Key('home-search-field'))).bottom, 40),
          reason: 'straight under the search row');
      // Whole on the first screen, with the first row's heading and the top of its cards under it.
      final double tabBarTop = screen.size.height - screen.bottom - AppMetrics.tabBarReach;
      expect(one.bottom, lessThan(tabBarTop));
      expect(tester.getRect(find.byType(ListingCard).first).top, lessThan(tabBarTop));
      // "Give my meal" is level with the heading's words and has a thumb's target.
      final Rect give = tester.getRect(keyed('meals-give'));
      expect(give.height, greaterThanOrEqualTo(AppMetrics.minTapTarget));
      expect(give.center.dy, closeTo(tester.getRect(said('MEALS TODAY')).center.dy, 1));
      expect(give.right, lessThanOrEqualTo(screen.size.width));
      // Claim's target is a thumb's too.
      expect(tester.getSize(keyed('meal-claim-$dovsLunch')).height, greaterThanOrEqualTo(AppMetrics.minTapTarget));
      // The whole strip is lighter than a row of listings: under half of one.
      expect(strip.height, lessThan(firstRow.height / 2), reason: 'strip ${strip.height} against ${firstRow.height}');

      // Two stubs: each narrow enough that a slice of the next shows.
      await moveTo(tester, clock, at(14, 10));
      final Rect first = tester.getRect(keyed('meal-stub-$dovsLunch'));
      final Rect second = tester.getRect(keyed('meal-stub-$naftalisLunch'));
      expect(first.left, AppSpace.gutter);
      expect(second.left, first.right + AppSpace.cardGap);
      expect(second.left, lessThan(screen.size.width - AppSpace.s32));
      expect(second.right, greaterThan(screen.size.width));
      expect(cutIn(keyed('meals-today')), isEmpty);
    });

    onEach(laptops, 'the laptop: the row keeps Home\'s own left and right edges, in columns',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(14, 10));
      await open(tester, screen, clock);
      // The first section's cards start and end where the row's stubs do.
      final Rect card = tester.getRect(find.byType(ListingCard).first);
      final Rect first = tester.getRect(keyed('meal-stub-$dovsLunch'));
      final Rect second = tester.getRect(keyed('meal-stub-$naftalisLunch'));
      expect(first.left, closeTo(card.left, 0.5));
      expect(tester.getRect(said('MEALS TODAY')).left, closeTo(card.left, 0.5));
      // Side by side on one line, a card's gap apart, every stub one width.
      expect(second.top, first.top);
      expect(second.left, closeTo(first.right + 20, 0.5));
      expect(second.width, closeTo(first.width, 0.5));
      expect(first.width, greaterThanOrEqualTo(AppMeals.stubDeskLeast));
      // "Give my meal" ends where the page's content ends: under "Post a listing".
      final Rect give = tester.getRect(keyed('meals-give'));
      expect(give.right, closeTo(tester.getRect(keyed('shell-post')).right, 0.5));
      expect(give.center.dy, closeTo(tester.getRect(said('MEALS TODAY')).center.dy, 1));
      // With meals to claim the row is first, on the first window, above the first section and under the line of
      // category chips (2026-12-17; it used to sit between the second section and the third, below the fold).
      final Rect strip = tester.getRect(keyed('meals-today'));
      expect(tester.state<ScrollableState>(homeScroll()).position.pixels, 0, reason: 'nothing was scrolled');
      expect(tester.getRect(find.byKey(const Key('home-row-history'))).top, strip.bottom);
      expect(strip.top, tester.getRect(find.byKey(const Key('home-categories'))).bottom + AppSpace.s16);
      // Since asks and trades joined the row (2026-12-20) it can take two lines of stubs: it starts in the upper half.
      expect(strip.top, lessThan(screen.size.height / 2), reason: 'in the upper half of the first window');
      // The first section's cards still start on the first window.
      expect(card.top, lessThan(screen.size.height));
      expect(cutIn(keyed('meals-today')), isEmpty);
      // The one line, when nobody is giving, is one line, and waits lower: under the second section, so the first
      // window is not spent on it.
      // (The next morning at ten: since 2026-12-23 there are early dinners to claim as soon as lunch is released.)
      await moveTo(tester, clock, at(10).add(const Duration(days: 1)));
      expect(wordsIn(keyed('meals-none')).join(),
          'Nobody is giving a meal right now. Want one? Ask for a meal.');
      expect(tester.getSize(keyed('meals-none')).height, lessThan(30));
      final Rect quiet = tester.getRect(keyed('meals-today'));
      expect(quiet.top, tester.getRect(find.byKey(const Key('home-row-major'))).bottom);
      tester.state<ScrollableState>(homeScroll()).position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(const Key('home-row-history'))).top,
          tester.getRect(find.byKey(const Key('home-categories'))).bottom + AppSpace.s16,
          reason: 'Home opens on its first section again');
      expect(tester.getRect(keyed('meals-today')).top, greaterThan(screen.size.height * 0.75),
          reason: 'the empty line is not on the first window\'s upper part');
    });

    onEach(phones, 'the phone: with nobody giving, the one line waits under the first row',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(9));
      await open(tester, screen, clock);
      final Rect quiet = tester.getRect(keyed('meals-today'));
      final Rect firstRow = tester.getRect(find.byType(HomeRowSection).first);
      expect(quiet.top, firstRow.bottom);
      expect(tester.getRect(find.byType(HomeRowSection).at(1)).top, quiet.bottom);
      // Home opens on its listings: the first row starts where the content starts.
      final double contentTop = firstRow.top;
      // A meal appears at noon: the row moves to the top, and the first row starts under it.
      await moveTo(tester, clock, at(12));
      final Rect strip = tester.getRect(keyed('meals-today'));
      expect(strip.top, contentTop);
      expect(tester.getRect(find.byType(HomeRowSection).first).top, strip.bottom);
    });

    // (On the reference phone: the results' own two-card grid needs 428 points of width, which is not this row's
    // business.)
    onEach(<Screen>[phone440, laptop1280], 'while searching, the results take the page and the row steps aside',
        (WidgetTester tester, Screen screen) async {
      await open(tester, screen, Clock(at(12)));
      expect(keyed('meals-today'), findsOneWidget);
      await tester.enterText(keyed('home-search-field'), 'desk');
      await tester.pumpAndSettle();
      expect(keyed('meals-today'), findsNothing);
    });

    onEach(<Screen>[phone393], 'the link in the empty line opens a new Looking For request, started as one for a meal',
        (WidgetTester tester, Screen screen) async {
      await open(tester, screen, Clock(at(9)));
      await tap(tester, 'meals-request');
      expect(app(tester).read(appRouterProvider).routerDelegate.currentConfiguration.matches.last.matchedLocation,
          RoutePaths.newBounty);
      expect(tester.widget<PostBountyScreen>(find.byType(PostBountyScreen)).forMeal, isTrue);
      // It opens with Meal chosen, on "Ask for a meal" (2026-12-20).
      expect(keyed('meal-mode-ask'), findsOneWidget);
    });
  });

  group('giving: two taps', () {
    onEach(everyScreen, 'pick the meal, confirm; the row then shows it, and it can be taken back',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(12));
      await open(tester, screen, clock, simulated: false);
      await tap(tester, 'meals-give'); // "Give, ask or trade", then its first choice (2026-12-20).
      await tap(tester, 'meal-action-give');
      expect(said('Give my meal'), findsWidgets);
      expect(
        said('The first student to claim it gets it. At its release time an unclaimed meal is free for everyone, so '
            'giving and claiming both stop then.'),
        findsOneWidget,
      );
      // The meals still open today, each with its release time. Nothing is picked: the button waits.
      expect(wordsIn(keyed('give-lunch')), <String>['Lunch', 'Free for everyone at 4:30 PM']);
      expect(wordsIn(keyed('give-dinner')), <String>['Dinner', 'Free for everyone at 10:30 PM']);
      expect(find.descendant(of: keyed('give-confirm'), matching: said('Choose a meal')), findsOneWidget);
      // In a laptop's window it is a dialog in the middle of it; on a phone a sheet from the bottom.
      final Rect title = tester.getRect(keyed('give-title'));
      expect(
        find.ancestor(of: keyed('give-title'), matching: find.byType(DashDesktop)),
        screen.laptop ? findsOneWidget : findsNothing,
      );
      if (screen.laptop) {
        expect(title.center.dx, closeTo(screen.size.width / 2, 1));
        expect(title.top, greaterThan(screen.size.height * 0.2));
        expect(title.top, lessThan(screen.size.height * 0.5));
      } else {
        expect(title.top, greaterThan(screen.size.height * 0.35));
        // Everything in the sheet shows at once, with one margin under "Cancel" (as the confirm sheets end, since the
        // simulator review of 2026-12-17).
        final Rect panel =
            tester.getRect(find.ancestor(of: keyed('give-cancel'), matching: find.byType(ClipRSuperellipse)).first);
        expect(panel.bottom - tester.getRect(keyed('give-cancel')).bottom, closeTo(24, 1));
        expect(panel.bottom, lessThanOrEqualTo(screen.size.height));
      }
      expect(cutIn(find.byType(MealPassScreen)), isEmpty);

      // Tap one: the meal. Tap two: confirm.
      await tap(tester, 'give-lunch');
      expect(find.descendant(of: keyed('give-confirm'), matching: said('Give my lunch')), findsOneWidget);
      await tap(tester, 'give-confirm');
      expect(keyed('give-title'), findsNothing);
      expect(said('Your lunch is up until 4:30 PM.'), findsOneWidget);
      final String mine = app(tester).read(mealsTodayProvider)!.myOffers.single.id;
      expect(stubWords(mine), <String>['Your lunch', 'Up until 4:30 PM', 'Take back']);
      // The student's own meal comes before the others'.
      expect(
        tester.getRect(keyed('meal-stub-$mine')).left,
        lessThan(tester.getRect(keyed('meal-stub-$dovsLunch')).left),
      );
      await toastGone(tester);

      // Giving again: lunch is greyed with the reason, so dinner is the one that can be picked.
      await tap(tester, 'meals-give'); // "Give, ask or trade", then its first choice (2026-12-20).
      await tap(tester, 'meal-action-give');
      expect(wordsIn(keyed('give-lunch')), <String>['Lunch', "You already gave today's lunch."]);
      await tap(tester, 'give-lunch');
      expect(find.descendant(of: keyed('give-confirm'), matching: said('Give my dinner')), findsOneWidget,
          reason: 'the one meal left to give is picked already, and the greyed one cannot be');
      await tap(tester, 'give-cancel');
      expect(app(tester).read(mealsTodayProvider)!.myOffers, hasLength(1));

      // Take back: asks first.
      await tap(tester, 'meal-take-back-$mine');
      expect(said('Take your lunch back?'), findsOneWidget);
      expect(
        said('Nobody has claimed it. It comes off Home, and you can give it again before 4:30 PM.'),
        findsOneWidget,
      );
      await tap(tester, 'meal-take-back-cancel');
      expect(keyed('meal-stub-$mine'), findsOneWidget);
      await tap(tester, 'meal-take-back-$mine');
      await tap(tester, 'meal-take-back-confirm');
      expect(keyed('meal-stub-$mine'), findsNothing);
      expect(said('Your lunch is yours again.'), findsOneWidget);
    });

    onEach(<Screen>[phone375, laptop1280], 'one meal left to give is one tap; with both given the action goes',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(17, 20));
      await open(tester, screen, clock, simulated: false);
      // How far under the heading's words the stubs start.
      double stubsUnderHeading() =>
          tester.getRect(keyed('meal-stub-$meirsDinner')).top - tester.getRect(said('MEALS TODAY')).top;
      final double before = stubsUnderHeading();
      await tap(tester, 'meals-give'); // "Give, ask or trade", then its first choice (2026-12-20).
      await tap(tester, 'meal-action-give');
      // Lunch was released at 4:30 PM: only dinner is listed, and it is picked.
      expect(keyed('give-lunch'), findsNothing);
      expect(find.descendant(of: keyed('give-confirm'), matching: said('Give my dinner')), findsOneWidget);
      await tap(tester, 'give-confirm');
      expect(said('Your dinner is up until 10:30 PM.'), findsOneWidget);
      // Nothing is left to give today, but a meal can still be asked for or traded (2026-12-20): the way in stays,
      // its "Give my meal" greyed, and the stubs stay where they were.
      expect(keyed('meals-give'), findsOneWidget);
      expect(stubsUnderHeading(), before);
    });

    onEach(<Screen>[phone393, laptop1280], 'a refusal and a failure are said in the sheet, in plain words',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(16, 29));
      await open(tester, screen, clock, simulated: false);
      await tap(tester, 'meals-give'); // "Give, ask or trade", then its first choice (2026-12-20).
      await tap(tester, 'meal-action-give');
      // No connection: the sentence, "Try again", the choice kept.
      app(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      await tap(tester, 'give-lunch');
      await tap(tester, 'give-confirm');
      expect(said("LCM can't reach its server from this network. Try again."), findsOneWidget);
      expect(find.descendant(of: keyed('give-confirm'), matching: said('Try again')), findsOneWidget);
      app(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      // The sheet stayed open past 4:30 PM: LCM refuses, and says why. Dinner can still be picked.
      clock.now = at(16, 30);
      await tap(tester, 'give-confirm');
      expect(said('Lunch is already free for everyone since 4:30 PM.'), findsOneWidget);
      await tap(tester, 'give-dinner');
      expect(keyed('give-problem'), findsNothing);
      await tap(tester, 'give-confirm');
      expect(said('Your dinner is up until 10:30 PM.'), findsOneWidget);
    });

    onEach(
        <Screen>[phone393, laptop1280], 'a simulated student claims the meal you gave: the notice, and the row says who',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(12));
      await open(tester, screen, clock);
      await tap(tester, 'meals-give'); // "Give, ask or trade", then its first choice (2026-12-20).
      await tap(tester, 'meal-action-give');
      await tap(tester, 'give-dinner');
      await tap(tester, 'give-confirm');
      // Eight seconds on (the toast about giving has left by then), a simulated student claims it.
      clock.now = at(12, 0, 8);
      await tester.pump(simulatedClaimDelay);
      await tester.pump(const Duration(milliseconds: 400));
      final MealOffer mine = app(tester).read(mealsTodayProvider)!.myOffers.single;
      final String taker = mine.claimer!.name;
      // The notice, in the style of the others.
      expect(tester.widget<Text>(keyed('notification-banner-title')).data, '$taker claimed your dinner');
      expect(tester.widget<Text>(keyed('notification-banner-body')).data, 'Dinner, Tue 15 Dec');
      // The row: who claimed it, and the way to the pass (and, on a laptop, to the chat).
      expect(
        stubWords(mine.id).take(2),
        <String>['Your dinner', 'Claimed by ${shortName(taker).replaceAll('\u00A0', ' ')}'],
      );
      expect(keyed('meal-show-pass-${mine.id}'), findsOneWidget);
      expect(keyed('meal-chat-${mine.id}'), screen.laptop ? findsOneWidget : findsNothing);
      expect(keyed('meal-take-back-${mine.id}'), findsNothing);
      expect(cutIn(keyed('meals-today')), isEmpty);
      // The notice opens the pass; the giver's pass has the chat and no "Release".
      await tap(tester, 'notification-banner');
      expect(find.byType(MealPassTicket), findsOneWidget);
      expect(sentenceOn(tester), "Yoni Adler gave tonight's dinner to $taker.");
      expect(keyed('meal-pass-chat'), findsOneWidget);
      expect(keyed('meal-release'), findsNothing);
      await tap(tester, 'meal-pass-chat');
      expect(find.byType(ConversationScreen), findsOneWidget);
      expect(
        find.descendant(
          of: keyed('chat-messages'),
          matching: said("Yoni Adler gave Tuesday's dinner to $taker. Claimed 12:00 PM."),
        ),
        findsOneWidget,
      );
    });
  });

  group('claiming: one tap, first wins', () {
    onEach(everyScreen, 'Claim opens the pass at once, with every element of the approved sketch',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(18, 12));
      await open(tester, screen, clock);
      await tap(tester, 'meal-claim-$meirsDinner');
      expect(find.byType(MealPassScreen), findsOneWidget);
      final Finder ticket = find.byType(MealPassTicket);
      expect(ticket, findsOneWidget);
      // The green band: "Meal pass" and "Claimed".
      expect(find.descendant(of: keyed('meal-pass-band'), matching: said('Meal pass')), findsOneWidget);
      expect(tester.widget<Text>(keyed('meal-pass-state')).data, 'Claimed');
      expect(tester.widget<ColoredBox>(keyed('meal-pass-band')).color, AppMeals.passBand);
      // The meal and the day.
      expect(tester.widget<Text>(keyed('meal-pass-meal')).data, 'Dinner');
      expect(tester.widget<Text>(keyed('meal-pass-meal')).style!.fontSize, AppType.display.fontSize);
      expect(tester.widget<Text>(keyed('meal-pass-day')).data, 'Tuesday, December 15');
      // The giver's disc with "gives", the arrow, the receiver's disc with "receives".
      expect(wordsIn(keyed('meal-pass-giver')), <String>['MD', 'Meir Danziger', 'gives']);
      expect(wordsIn(keyed('meal-pass-receiver')), <String>['YA', 'Yoni Adler', 'receives']);
      expect(find.descendant(of: ticket, matching: find.byIcon(AppIcons.handOver)), findsOneWidget);
      final Rect giver = tester.getRect(keyed('meal-pass-giver'));
      final Rect receiver = tester.getRect(keyed('meal-pass-receiver'));
      final Rect arrow = tester.getRect(find.descendant(of: ticket, matching: find.byIcon(AppIcons.handOver)));
      expect(giver.right, lessThanOrEqualTo(arrow.left));
      expect(arrow.right, lessThanOrEqualTo(receiver.left));
      // The sentence. Neither name is ever broken across two lines.
      expect(tester.widget<Text>(keyed('meal-pass-sentence')).data, contains('Meir\u00A0Danziger'));
      expect(tester.widget<Text>(keyed('meal-pass-sentence')).data, contains('Yoni\u00A0Adler'));
      expect(sentenceOn(tester), "Meir Danziger gave tonight's dinner to Yoni Adler.");
      // The tear: a dashed line with a notch each side, under the sentence and over the three facts.
      final RenderTicketPaper paper = tester.renderObject(find.byType(TicketPaper));
      final double tearY = tester.getRect(find.byType(TicketPaper)).top + paper.tearAt;
      expect(tearY, greaterThan(tester.getRect(keyed('meal-pass-sentence')).bottom));
      expect(tearY, lessThanOrEqualTo(tester.getRect(keyed('meal-pass-claimed-at')).top));
      expect(paper.notch, AppMeals.passNotch);
      // The three facts, the note, and the bar of time left.
      expect(wordsIn(keyed('meal-pass-claimed-at')), <String>['Claimed at', '6:12 PM']);
      expect(wordsIn(keyed('meal-pass-good-until')), <String>['Good until', '10:30 PM tonight']);
      expect(wordsIn(keyed('meal-pass-now')), <String>['Right now', '6:12:00 PM']);
      expect(
        tester.widget<Text>(keyed('meal-pass-note')).data,
        'The clock keeps moving, so a saved screenshot is easy to spot.',
      );
      expect(tester.widget<TimeBar>(keyed('meal-pass-time-bar')).share, 1);

      // THE CLOCK MOVES, a second at a time.
      clock.now = at(18, 12, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(wordsIn(keyed('meal-pass-now')).last, '6:12:01 PM');
      clock.now = at(18, 14, 7);
      await tester.pump(const Duration(seconds: 1));
      expect(wordsIn(keyed('meal-pass-now')).last, '6:14:07 PM');
      clock.now = at(20, 21);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<TimeBar>(keyed('meal-pass-time-bar')).share, closeTo(0.5, 0.01));

      // Nothing is cut and nothing runs off the screen.
      expect(cutIn(find.byType(MealPassScreen)), isEmpty);
      final Rect drawn = tester.getRect(ticket);
      expect(drawn.left, greaterThanOrEqualTo(screen.laptop ? 0 : AppSpace.gutter));
      expect(drawn.right, lessThanOrEqualTo(screen.size.width - (screen.laptop ? 0 : AppSpace.gutter)));
      expect(drawn.width, lessThanOrEqualTo(AppMeals.passWidth));
      expect(drawn.top, greaterThanOrEqualTo(screen.top));
      expect(tester.getRect(keyed('meal-release')).bottom, lessThanOrEqualTo(screen.size.height - screen.bottom));
      // Under the ticket: the chat, and for the student who claimed it, "Release this meal".
      expect(find.descendant(of: keyed('meal-pass-chat'), matching: said('Open chat')), findsOneWidget);
      expect(find.descendant(of: keyed('meal-release'), matching: said('Release this meal')), findsOneWidget);
      expect(tester.getSize(keyed('meal-release')).height, greaterThanOrEqualTo(AppMetrics.minTapTarget));

      if (screen.laptop) {
        // A dialog: the page that opened it is still there, dimmed, with the rail beside it.
        expect(keyed('meal-pass-dialog'), findsOneWidget);
        expect(keyed('meal-pass-page'), findsNothing);
        expect(keyed('student-rail'), findsWidgets);
        expect(find.byType(HomeScreen, skipOffstage: false), findsOneWidget);
        final Rect dialog = tester.getRect(keyed('meal-pass-dialog'));
        final double railRight = tester.getRect(keyed('student-rail').last).right;
        expect(dialog.left, greaterThan(railRight));
        expect(dialog.center.dx, closeTo((railRight + screen.size.width) / 2, 1));
        expect(dialog.top, greaterThanOrEqualTo(0));
        expect(dialog.bottom, lessThanOrEqualTo(screen.size.height));
      } else {
        // A page of its own, edge to edge.
        expect(tester.getRect(keyed('meal-pass-page')), Offset.zero & screen.size);
        expect(keyed('meal-pass-dialog'), findsNothing);
      }

      // Closing it comes back to Home, where the row now holds the meal with the way back to its pass.
      await tap(tester, 'meal-pass-close');
      expect(find.byType(MealPassScreen), findsNothing);
      expect(stubWords(meirsDinner).take(2), <String>['Dinner from Meir D.', 'Yours until 10:30 PM']);
      await tap(tester, 'meal-show-pass-$meirsDinner');
      expect(find.byType(MealPassTicket), findsOneWidget);
    });

    onEach(<Screen>[shortPhone], 'on a short phone the pass scrolls: every part of it can be reached',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(18, 12));
      await open(tester, screen, clock);
      await tap(tester, 'meal-claim-$meirsDinner');
      expect(cutIn(find.byType(MealPassScreen)), isEmpty);
      expect(tester.getRect(find.byType(MealPassTicket)).top, greaterThanOrEqualTo(screen.top));
      await tester.ensureVisible(keyed('meal-release'));
      await tester.pumpAndSettle();
      expect(tester.getRect(keyed('meal-release')).bottom, lessThanOrEqualTo(screen.size.height));
    });

    onEach(<Screen>[phone375, laptop1280], 'at large text the pass is still one ticket, with nothing cut',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(18, 12));
      await open(tester, screen, clock);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(cutIn(keyed('meals-today')), isEmpty);
      await tap(tester, 'meal-claim-$meirsDinner');
      expect(cutIn(find.byType(MealPassTicket)), isEmpty);
      expect(tester.getRect(find.byType(MealPassTicket)).right, lessThanOrEqualTo(screen.size.width));
    });

    onEach(<Screen>[phone393, laptop1280], 'after the release time the pass is plainly over',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(22, 29, 58));
      await open(tester, screen, clock);
      await tap(tester, 'meal-claim-$meirsDinner');
      expect(tester.widget<Text>(keyed('meal-pass-state')).data, 'Claimed');
      // Two seconds later it is 10:30 PM: over, by itself.
      clock.now = at(22, 30);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(keyed('meal-pass-state')).data, 'Over');
      expect(tester.widget<ColoredBox>(keyed('meal-pass-band')).color, AppMeals.passBandOver);
      expect(sentenceOn(tester), "Meir Danziger gave Tuesday's dinner to Yoni Adler.");
      expect(wordsIn(keyed('meal-pass-good-until')), <String>['Ended at', '10:30 PM']);
      expect(
        tester.widget<Text>(keyed('meal-pass-note')).data!.replaceAll('\u00A0', ' '),
        'This pass is over. Since 10:30 PM dinner is free for everyone, with no pass.',
      );
      expect(tester.widget<TimeBar>(keyed('meal-pass-time-bar')).share, 0);
      // The clock still moves, no longer in the pass's green.
      expect(wordsIn(keyed('meal-pass-now')).last, '10:30:00 PM');
      // Nothing to release any more; the chat stays.
      expect(keyed('meal-release'), findsNothing);
      expect(keyed('meal-pass-chat'), findsOneWidget);
      expect(cutIn(find.byType(MealPassScreen)), isEmpty);
      // And Home has no row left for it (it went a second after the release time).
      await tap(tester, 'meal-pass-close');
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(keyed('meals-today'), findsNothing);
    });

    onEach(<Screen>[phone393, laptop1280], 'someone was faster: the refusal in a toast, and the meal leaves the row',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(12, 25));
      await open(tester, screen, clock);
      expect(stubWords(avisLunch).first, 'Lunch from Avi L.');
      // The student keeps looking; at 12:32 PM a made-up student claims it; at 12:33 PM they press Claim.
      clock.now = at(12, 33);
      await tap(tester, 'meal-claim-$avisLunch');
      expect(said('Someone claimed it a moment before you.'), findsOneWidget);
      expect(find.byType(MealPassScreen), findsNothing);
      expect(keyed('meal-stub-$avisLunch'), findsNothing);
      expect(keyed('meal-stub-$dovsLunch'), findsOneWidget);
    });

    onEach(<Screen>[phone393, laptop1280], 'RULE one claim: a second lunch is refused until the first is released',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(14, 10));
      await open(tester, screen, clock);
      await tap(tester, 'meal-claim-$dovsLunch');
      await tap(tester, 'meal-pass-close');
      await tap(tester, 'meal-claim-$naftalisLunch');
      expect(said('You already hold a lunch today. Release it to claim another.'), findsOneWidget);
      expect(find.byType(MealPassScreen), findsNothing);
      // Both are still on the row: the one held first, then the one that can still be claimed.
      expect(
        tester.getRect(keyed('meal-stub-$dovsLunch')).left,
        lessThan(tester.getRect(keyed('meal-stub-$naftalisLunch')).left),
      );
    });

    onEach(<Screen>[phone393], 'no connection: said in a toast, and nothing is claimed',
        (WidgetTester tester, Screen screen) async {
      await open(tester, screen, Clock(at(12)));
      app(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      await tap(tester, 'meal-claim-$dovsLunch');
      expect(said("LCM can't reach its server from this network. Try again."), findsOneWidget);
      expect(find.byType(MealPassScreen), findsNothing);
      expect(keyed('meal-claim-$dovsLunch'), findsOneWidget);
    });
  });

  group('RULE release: the pass\'s "Release this meal" asks first, then reopens the meal', () {
    onEach(everyScreen, 'release it, and it can be claimed again', (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(12));
      await open(tester, screen, clock);
      await tap(tester, 'meal-claim-$dovsLunch');
      await tap(tester, 'meal-release');
      expect(said('Release this meal?'), findsOneWidget);
      expect(
        said("Dov Brenner's lunch goes back up for someone else until 4:30 PM, and Dov Brenner is told."),
        findsOneWidget,
      );
      // The question is asked on a LIGHT sheet (its words are dark), though the pass's own ground is deep blue. (Seen
      // in a browser on 2026-12-17: it had taken the pass's blue, and could not be read.)
      if (!screen.laptop) {
        final Finder sheet = find.ancestor(of: keyed('meal-release-confirm'), matching: find.byType(GlassSchemeScope));
        expect(tester.widget<GlassSchemeScope>(sheet.first).scheme, GlassScheme.light);
      }
      // "Keep it" keeps it.
      await tap(tester, 'meal-release-cancel');
      expect(find.byType(MealPassTicket), findsOneWidget);
      expect(app(tester).read(mealsTodayProvider)!.myClaims.single.state, MealOfferState.claimed);
      await tap(tester, 'meal-release');
      await tap(tester, 'meal-release-confirm');
      // The pass is gone with the meal: back on Home, told what happened, the meal up for a claim again.
      expect(find.byType(MealPassScreen), findsNothing);
      expect(said('Released. It is up for someone else until 4:30 PM.'), findsOneWidget);
      expect(stubWords(dovsLunch), <String>['Lunch from Dov B.', 'until 4:30 PM', 'Claim']);
      expect(app(tester).read(mealsTodayProvider)!.myClaims, isEmpty);
    });
  });

  group('the giver\'s side, with two students on one phone', () {
    onEach(
        <Screen>[phone375, laptop1280], 'who claimed it, the pass, the chat; and the claimer\'s release tells the giver',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(12));
      await open(tester, screen, clock, simulated: false);
      // Yoni gives his lunch.
      await tap(tester, 'meals-give'); // "Give, ask or trade", then its first choice (2026-12-20).
      await tap(tester, 'meal-action-give');
      await tap(tester, 'give-lunch');
      await tap(tester, 'give-confirm');
      final String id = app(tester).read(mealsTodayProvider)!.myOffers.single.id;
      await toastGone(tester);
      // Noam signs in on the same phone and claims it.
      await signInAs(tester, demoOwnerId);
      expect(stubWords(id), <String>['Lunch from Yoni A.', 'until 4:30 PM', 'Claim']);
      clock.now = at(12, 6);
      await tap(tester, 'meal-claim-$id');
      expect(sentenceOn(tester), "Yoni Adler gave today's lunch to Noam Sternberg.");
      expect(wordsIn(keyed('meal-pass-good-until')), <String>['Good until', '4:30 PM today']);
      await tap(tester, 'meal-pass-close');
      // Yoni again: the row says who, and leads to the pass and (through it) the chat. He cannot take it back.
      await signInAs(tester, demoStudentId);
      expect(stubWords(id).take(2), <String>['Your lunch', 'Claimed by Noam S.']);
      expect(keyed('meal-take-back-$id'), findsNothing);
      await tap(tester, 'meal-show-pass-$id');
      expect(wordsIn(keyed('meal-pass-receiver')), <String>['NS', 'Noam Sternberg', 'receives']);
      expect(wordsIn(keyed('meal-pass-claimed-at')), <String>['Claimed at', '12:06 PM']);
      expect(keyed('meal-release'), findsNothing, reason: 'only the student who claimed it may release it');
      await tap(tester, 'meal-pass-chat');
      expect(
        find.descendant(
          of: keyed('chat-messages'),
          matching: said("Yoni Adler gave Tuesday's lunch to Noam Sternberg. Claimed 12:06 PM."),
        ),
        findsOneWidget,
      );
      // Noam releases it: Yoni's bell has the notice, and his meal is up again.
      await signInAs(tester, demoOwnerId);
      expect(await app(tester).read(mealsTodayProvider.notifier).release(id), isA<Succeeded>());
      await signInAs(tester, demoStudentId);
      await tester.pumpAndSettle();
      expect(stubWords(id), <String>['Your lunch', 'Up until 4:30 PM', 'Take back']);
    });

    onEach(<Screen>[phone393, laptop1280], 'a pass that is not yours says so, in plain words',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(12, 40));
      await open(tester, screen, clock);
      // The made-up student's pass for Avi Lerner's lunch, by its address.
      unawaited(app(tester).read(appRouterProvider).push(RoutePaths.mealPass(avisLunch)));
      await tester.pumpAndSettle();
      expect(find.byType(MealPassTicket), findsNothing);
      expect(said('No pass to show'), findsOneWidget);
      expect(
        tester.widget<Text>(keyed('meal-pass-reason')).data,
        'A meal pass opens only for the student who gave the meal and the student who holds it now.',
      );
      await tap(tester, 'meal-pass-done');
      expect(find.byType(MealPassScreen), findsNothing);
    });

    onEach(<Screen>[laptop1280], 'the laptop\'s dialog closes with Escape and with a click outside it',
        (WidgetTester tester, Screen screen) async {
      await open(tester, screen, Clock(at(12)));
      await tap(tester, 'meal-claim-$dovsLunch');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(MealPassScreen), findsNothing);
      await tap(tester, 'meal-show-pass-$dovsLunch');
      await tester.tapAt(tester.getRect(keyed('meal-pass-dialog')).topLeft - const Offset(40, 0));
      await tester.pumpAndSettle();
      expect(find.byType(MealPassScreen), findsNothing);
    });
  });

  group('the status line in the chat', () {
    onEach(everyScreen, 'no bubble, no side: a small centred line in the thread, which scrolls with the messages',
        (WidgetTester tester, Screen screen) async {
      final Clock clock = Clock(at(12, 4));
      await open(tester, screen, clock, simulated: false);
      await tap(tester, 'meal-claim-$dovsLunch');
      await tap(tester, 'meal-pass-chat');
      expect(find.byType(ConversationScreen), findsOneWidget);
      final Conversation chat = app(tester).read(chatArchiveProvider).all.firstWhere(
            (Conversation c) => c.subject.kind == ChatSubjectKind.other,
          );
      final Finder line = keyed('chat-status-line-${chat.messages.single.id}');
      const String lineWords = "Dov Brenner gave Tuesday's lunch to Yoni Adler. Claimed 12:04 PM.";
      // (In the laptop's two panes the list beside the thread shows the same words as the chat's newest line.)
      final Finder words = find.descendant(of: line, matching: said(lineWords));
      expect(words, findsOneWidget);
      // What the chat is about, at its top: the meal, and it opens the pass.
      expect(find.descendant(of: keyed('chat-subject'), matching: said('Meal · Lunch, Tue 15 Dec')), findsOneWidget);

      // Not a bubble: nothing painted behind the words, no "Sent", no time line of its own on a phone.
      expect(find.descendant(of: line, matching: find.byType(DecoratedBox)), findsNothing);
      expect(find.descendant(of: line, matching: find.byType(Container)), findsNothing);
      expect(keyed('chat-status-${chat.messages.single.id}'), findsNothing);
      // Centred in the thread, in the small grey type, clear of both sides.
      final Finder thread = keyed('chat-messages');
      expect(find.descendant(of: thread, matching: line), findsOneWidget);
      final Rect threadBox = tester.getRect(thread);
      final Rect text = tester.getRect(words);
      expect(text.center.dx, closeTo(threadBox.center.dx, 1));
      expect(text.left, greaterThan(threadBox.left + AppSpace.gutter));
      expect(text.right, lessThan(threadBox.right - AppSpace.gutter));
      final Text drawn = tester.widget<Text>(words);
      expect(drawn.textAlign, TextAlign.center);
      expect(drawn.style!.fontSize, AppType.footnote.fontSize);
      expect(drawn.style!.color, AppColors.inkSecondary);
      expect(cutIn(line), isEmpty);

      // A message under it is a bubble on the sender's side, and the line stays where it was in the order: above.
      await tester.enterText(keyed('chat-box'), 'Thank you, Dov!');
      await tester.pumpAndSettle();
      await tap(tester, 'chat-send');
      await tester.pump(messageSendLatency);
      await tester.pumpAndSettle();
      final Rect bubble = tester.getRect(said('Thank you, Dov!'));
      expect(bubble.top, greaterThan(tester.getRect(words).bottom));
      expect(bubble.center.dx, greaterThan(threadBox.center.dx), reason: 'my message sits on my side');

      // It scrolls with the thread. With enough messages to scroll, the line (the oldest thing in the chat) is at
      // the top of the thread, and moving the thread moves the line by the very same amount as the message under it.
      for (int i = 0; i < 20; i++) {
        await tester.enterText(keyed('chat-box'), 'Line $i of a longer chat');
        await tester.pump();
        await tester.tap(keyed('chat-send'));
        await tester.pump(messageSendLatency);
      }
      await tester.pumpAndSettle();
      final ScrollPosition position = tester
          .state<ScrollableState>(find.descendant(of: thread, matching: find.byType(Scrollable)).first)
          .position;
      expect(position.maxScrollExtent, greaterThan(120), reason: 'the thread is long enough to scroll');
      // The newest message is at the foot, so the oldest end of the thread is its far end. (Twice: the thread only
      // knows its whole length once its oldest messages have been laid out.)
      for (int i = 0; i < 2; i++) {
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
      }
      final double lineAt = tester.getRect(line).top;
      final double firstAt = tester.getRect(said('Thank you, Dov!')).top;
      expect(lineAt, lessThan(firstAt));
      position.jumpTo(position.pixels - 60);
      await tester.pumpAndSettle();
      expect(tester.getRect(line).top - lineAt, closeTo(-60, 0.5), reason: 'the line moves up with the messages');
      expect(tester.getRect(said('Thank you, Dov!')).top - firstAt, closeTo(-60, 0.5));
    });

    onEach(<Screen>[phone393, laptop1280], 'Chat Archives shows the line as it is, never as "You: ..."',
        (WidgetTester tester, Screen screen) async {
      await open(tester, screen, Clock(at(12, 4)), simulated: false);
      await tap(tester, 'meal-claim-$dovsLunch');
      await tap(tester, 'meal-pass-close');
      await tap(tester, 'tab-chats');
      expect(find.textContaining("Dov Brenner gave Tuesday's lunch to Yoni Adler."), findsWidgets);
      expect(find.textContaining("You: Dov Brenner gave"), findsNothing);
      expect(find.textContaining('Meal · Lunch, Tue 15 Dec'), findsWidgets);
    });
  });
}
