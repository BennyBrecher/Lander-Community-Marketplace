// The PRACTICE copy's two halves of matching a Looking For request with what is on LCM (2026-12-17), in a real font,
// on a phone 393 wide and in laptop windows 1024 and 1280 wide:
//
//   A. "N students are looking for this". Posting a NEW listing opens its page as always, and then, by itself and
//      once, the list of open requests it may answer: one, several, or none at all; each row messages the student who
//      asked with a first line that names the listing, through the claim path, and then says "Message sent" with
//      "Open chat". The seller's own listing page keeps a quiet line that opens the same list; nobody else's page has
//      it; and a fetch that fails shows nothing.
//   B. "Is it already on LCM?" by the strict rule: the rows, "Message seller" with the request's own words in the box,
//      and the sentence and the button that say posting anyway is always possible.
//   C. The strict word rule itself: most of the request TITLE's meaningful words must be in the thing's title. One
//      shared word is not enough ("bike lock" is not answered by a bike), and the details never match by themselves
//      ("for the stats final" does not find the coffee stand Finals Fuel).
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_layout.dart';
import 'package:lcm/core/widgets/toast.dart';
import 'package:lcm/features/auth/data/tenants.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_suggestions.dart';
import 'package:lcm/features/bounties/data/match_words.dart';
import 'package:lcm/features/bounties/data/request_matches.dart';
import 'package:lcm/features/bounties/presentation/looking_for_this.dart';
import 'package:lcm/features/bounties/presentation/post_bounty_screen.dart';
import 'package:lcm/features/bounties/presentation/suggestions_sheet.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/service_suggestions.dart';
import 'package:lcm/features/listings/data/category_providers.dart';
import 'package:lcm/features/listings/data/listing_suggestions.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/presentation/listing_detail_screen.dart';
import 'package:lcm/features/listings/presentation/post_listing_screen.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/presentation/conversation_screen.dart';

import '../../support/dashboard_driver.dart' show useWindow;
import '../../support/practice_sales.dart';
import '../../support/pump_app.dart';
import '../../support/real_font.dart';
import '../../support/test_container.dart';

/// The screens every part is checked on: an iPhone 393 wide, and laptop windows 1024 and 1280 wide.
enum _Screen {
  phone393(Size(393, 852)),
  laptop1024(Size(1024, 768)),
  laptop1280(Size(1280, 800));

  const _Screen(this.size);

  final Size size;

  bool get laptop => this != _Screen.phone393;
}

/// Starts the practice copy signed in as the demo student, on [screen], with the simulated students' answers off (so
/// no answer is still on its way when a test ends).
Future<void> _start(WidgetTester tester, _Screen screen) async {
  await pumpApp(tester, signedIn: true, overrides: <Override>[withoutPracticeSaleChats]);
  containerOf(tester).read(simulatedStudentsProvider.notifier).set(on: false);
  if (screen.laptop) {
    await useWindow(tester, screen.size);
  } else {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = screen.size * 3;
    tester.view.padding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
    tester.view.viewPadding = tester.view.padding;
    await tester.pumpAndSettle();
  }
}

/// Runs [body] on each screen, the laptops as a Mac, the phone as an iPhone.
void _onEachScreen(String description, Future<void> Function(WidgetTester tester, _Screen screen) body) {
  for (final _Screen screen in _Screen.values) {
    testWidgets(
      '${screen.name}: $description',
      (WidgetTester tester) => body(tester, screen),
      variant: TargetPlatformVariant.only(screen.laptop ? TargetPlatform.macOS : TargetPlatform.iOS),
    );
  }
}

ProviderContainer _c(WidgetTester tester) => containerOf(tester);

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Opens the page at [address] over the app, the way a tap would.
Future<void> _open(WidgetTester tester, String address) async {
  unawaited(_c(tester).read(appRouterProvider).push(address));
  await tester.pumpAndSettle();
}

/// Taps the thing with [key], brought to the middle of whatever scrolls it first.
Future<void> _tap(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.enterText(find.descendant(of: _keyed(key), matching: find.byType(EditableText), matchRoot: true), text);
  await tester.pumpAndSettle();
}

/// Posts a new listing titled [title] through the form, and waits for whatever follows.
Future<void> _postListing(WidgetTester tester, String title) async {
  await _open(tester, RoutePaths.postListing);
  expect(find.byType(PostListingScreen), findsOneWidget);
  await _type(tester, 'post-title', title);
  await _tap(tester, 'post-category-electronics');
  await _type(tester, 'post-price', '45');
  await _tap(tester, 'post-submit');
}

/// Presses Send on the message sheet and waits for the practice copy's pretend server to answer.
Future<void> _send(WidgetTester tester) async {
  await tester.tap(_keyed('message-send'));
  await tester.pump(messageSendLatency);
  await tester.pumpAndSettle();
}

/// What is in the message sheet's box.
String _boxWords(WidgetTester tester) => tester
    .widget<EditableText>(find.descendant(of: _keyed('message-box'), matching: find.byType(EditableText)))
    .controller
    .text;

/// Every text under [where] that ends cut ("…"), other than a box's grey hint.
List<String> _cutIn(Finder where) => <String>[
      for (final Element e in find.descendant(of: where, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines &&
            e.findAncestorWidgetOfExactType<CupertinoTextField>() == null)
          (e.widget as RichText).text.toPlainText(),
    ];

/// Checks the list (or the suggestions) is a sheet across the phone, or a dialog in the middle of a laptop's window.
void _expectSheetOrDialog(WidgetTester tester, Finder sheet, _Screen screen) {
  final Rect r = tester.getRect(sheet);
  expect(r.left, greaterThanOrEqualTo(0));
  expect(r.right, lessThanOrEqualTo(screen.size.width));
  expect(r.bottom, lessThanOrEqualTo(screen.size.height));
  if (screen.laptop) {
    expect(find.ancestor(of: sheet, matching: find.byType(DashDesktop)), findsOneWidget, reason: 'a dialog');
    expect(r.center.dx, closeTo(screen.size.width / 2, 1));
    expect(r.width, lessThanOrEqualTo(AppDesk.dialogWidth + 2 * AppDesk.dialogPadding));
  } else {
    expect(find.ancestor(of: sheet, matching: find.byType(DashDesktop)), findsNothing, reason: 'a sheet');
    expect(r.width, greaterThan(screen.size.width * 0.9), reason: 'across the phone');
  }
}

/// Checks the action with [key] is, on a laptop, a button as wide as its words; on a phone, a tap area 44 tall.
void _expectAction(WidgetTester tester, String key, _Screen screen) {
  final Rect r = tester.getRect(_keyed(key));
  if (screen.laptop) {
    expect(find.descendant(of: _keyed(key), matching: find.byType(DeskButton)), findsOneWidget, reason: key);
    expect(r.width, lessThan(260), reason: '$key is as wide as its words');
  } else {
    expect(r.height, greaterThanOrEqualTo(AppMetrics.minTapTarget), reason: '$key can be tapped with a thumb');
  }
}

/// Lets a toast's time run out, so no timer is left when the test ends.
Future<void> _toastGone(WidgetTester tester) async {
  await tester.pump(toastMinimum);
  await tester.pumpAndSettle();
}

/// A request by another Lander student, put on the board as the pretend server would.
Bounty _request(String id, String title, {String owner = 's5', String name = 'Avi Lerner', int hoursAgo = 1}) => Bounty(
      id: id,
      ownerId: owner,
      ownerName: name,
      tenantId: landerCollegeId,
      kind: BountyKind.item,
      title: title,
      details: 'Details of $title.',
      budget: 20,
      postedAt: appTestNow.subtract(Duration(hours: hoursAgo)),
    );

void main() {
  // The words are drawn in Roboto, close to the phone's and the browser's own font, so "cut" means what a reader sees.
  setUpAll(loadRealFontOnPhone);

  group('C. the strict word rule', () {
    test('one shared word is not enough: "bike lock" is not answered by a bike, and is by a bike lock', () {
      expect(wordRuleScore('Bike lock', 'Trek FX1 hybrid bike — needs a new tube'), 0);
      expect(wordRuleScore('Bike lock', 'Kryptonite bike lock, 2 keys'), 100);
      expect(wordRuleScore('bike locks', 'Bike lock'), 100, reason: 'a plain plural is the same word');
      // Two of three words: above the bar of 0.6. One of three: under it.
      expect(wordRuleScore('Graphing calculator to borrow for finals', 'TI-84 graphing calculator'), 67);
      expect(wordRuleScore('Graphing calculator to borrow for finals', 'Finals week planner'), 0);
    });

    test('the same word: equal, the shorter beginning or ending the longer, or a long word one slip away', () {
      expect(sameWord('book', 'textbook'), isTrue);
      expect(sameWord('calc', 'calculus'), isTrue);
      expect(sameWord('labtop', 'laptop'), isTrue);
      expect(sameWord('bike', 'bake'), isFalse, reason: 'a short word must be equal');
      expect(sameWord('cat', 'catalog'), isFalse, reason: 'three letters do not begin a longer word');
      expect(wordRuleScore('Labtop charger', 'Dell laptop charger, 65W'), 100);
    });

    test('beside the point: for "a case for my airpods", the AirPods themselves are not the answer', () {
      expect(wordRuleScore('AirPods', 'AirPods Pro, 2nd gen'), 100);
      expect(besideThePoint(requestShape('A case for my airpods'), 'AirPods Pro, 2nd gen'), isTrue);
      expect(wordRuleScore('Case for airpods', 'AirPods Pro, 2nd gen'), 0);
      expect(wordRuleScore('Case for airpods', 'AirPods case, silicone'), 100);
      expect(requestShape('Mini fridge'), isNull, reason: 'no "for" or "to": the whole title is the thing');
    });

    test('a title with no meaningful word matches nothing', () {
      expect(titleWords('I need someone to help'), isEmpty);
      expect(wordRuleScore('I need someone to help', 'Help desk'), 0);
    });

    test('"graphing calculator, for the stats final" finds the calculator and never the coffee stand', () async {
      final ProviderContainer c = await makeContainer(signedIn: true);
      List<MatchSuggestion> items(String title) => suggestListings(
            c.read(browsableListingsProvider),
            titleScoreFor(title),
            catalog: c.read(categoryCatalogProvider),
          );
      List<MatchSuggestion> services(String title) =>
          suggestServices(c.read(browsableBusinessesProvider), titleScoreFor(title));

      // As the form holds it: the title, and the details (which never reach a finder).
      expect(items('Graphing calculator').map((MatchSuggestion s) => s.title), <String>[
        'TI-84 Plus CE graphing calculator',
      ]);
      expect(services('Graphing calculator'), isEmpty);
      // All of it typed as the title: still no coffee. (Finals Fuel holds "final", one word of four.)
      expect(services('Graphing calculator, for the stats final'), isEmpty);
      expect(
        c.read(browsableBusinessesProvider).map((b) => b.name),
        contains('Finals Fuel'),
        reason: 'the coffee stand is there to be wrongly found',
      );
      expect(items('Graphing calculator, for the stats final').map((MatchSuggestion s) => s.title),
          isNot(contains(contains('coffee'))));
    });

    test('"bike lock" does not get the bike; "mini fridge" gets the mini fridge; nobody gets their own listing',
        () async {
      final ProviderContainer c = await makeContainer(signedIn: true);
      List<MatchSuggestion> items(String title, {String? notBy}) => suggestListings(
            c.read(browsableListingsProvider),
            titleScoreFor(title),
            catalog: c.read(categoryCatalogProvider),
            notBy: notBy,
          );
      expect(
        c.read(browsableListingsProvider).map((l) => l.title),
        contains('Trek FX1 hybrid bike — needs a new tube'),
        reason: 'the bike is there to be wrongly found',
      );
      expect(items('Bike lock'), isEmpty);
      expect(items('Mini fridge').single.title, 'Mini fridge, 3.2 cu ft — works great');
      expect(items('Mini fridge').single.ownerName, 'Yaakov Hersh');
      expect(items('Mini fridge').single.score, 100);
      // The demo student's own bookshelf is never offered to him.
      final String me = c.read(currentStudentProvider).id;
      expect(items('White bookshelf').map((MatchSuggestion s) => s.title), contains('Bookshelf, 3-tier, white'));
      expect(items('White bookshelf', notBy: me), isEmpty);
    });

    test('the requests a listing may answer: open ones of other students at the same college, best first, five at most',
        () {
      final List<Bounty> all = <Bounty>[
        _request('a', 'Graphing calculator', hoursAgo: 5),
        _request('b', 'Graphing calculator for the stats final', hoursAgo: 1),
        _request('c', 'Bike lock'),
        _request('d', 'TI-84 graphing calculator', owner: 'me'),
        _request('e', 'Graphing calculator').copyWith(status: BountyStatus.takenDown),
        Bounty(
          id: 'f',
          ownerId: 'x1',
          ownerName: 'Rivka Sample',
          tenantId: sampleCollegeId,
          kind: BountyKind.item,
          title: 'Graphing calculator',
          details: 'Another college.',
          budget: 5,
          postedAt: appTestNow,
        ),
        _request('g', 'Calculator graphing', hoursAgo: 2).copyWith(
          claims: <BountyClaim>[BountyClaim(claimantId: 'me', claimantName: 'Me', at: appTestNow)],
        ),
      ];
      final List<RequestMatch> found = practiceRequestMatches(
        all,
        thingTitle: 'TI-84 Plus graphing calculator',
        ownerId: 'me',
        tenantId: landerCollegeId,
      );
      // 'b' holds two of its four words (under the bar); 'c' none; 'd' is mine; 'e' is closed; 'f' another college's.
      expect(found.map((RequestMatch m) => m.request.id), <String>['g', 'a'], reason: 'equal scores: the newest first');
      expect(found.map((RequestMatch m) => m.score), <int>[100, 100]);
      expect(found.first.claimedByMe, isTrue);
      expect(found.last.claimedByMe, isFalse);
      expect(
        practiceRequestMatches(
          <Bounty>[for (int i = 0; i < 8; i++) _request('n$i', 'Graphing calculator', hoursAgo: i)],
          thingTitle: 'Graphing calculator',
          ownerId: 'me',
          tenantId: landerCollegeId,
        ),
        hasLength(maxRequestMatches),
      );
      // A bike is not what "bike lock" asks for.
      expect(
        practiceRequestMatches(all, thingTitle: 'Trek mountain bike', ownerId: 'me', tenantId: landerCollegeId),
        isEmpty,
      );
    });
  });

  group('A. students are looking for this', () {
    _onEachScreen('one request: the list opens by itself over the new listing; messaging the student claims the '
        'request, and the row then says "Message sent" with "Open chat"', (WidgetTester tester, _Screen screen) async {
      await _start(tester, screen);
      await _postListing(tester, 'TI-84 graphing calculator');

      // Posting ended where it always does: on the listing's own page.
      expect(find.byType(PostListingScreen), findsNothing);
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      expect(find.text('This is your listing'), findsOneWidget);
      // And over it, by itself: the one student who asked for a graphing calculator.
      final Finder list = _keyed('requests-for-this');
      expect(list, findsOneWidget);
      _expectSheetOrDialog(tester, list, screen);
      expect(find.text('One student is looking for this'), findsOneWidget);
      expect(
        find.text('Your listing is posted. It may be what this student asked for on the Bounty Board. Message them '
            'to offer it.'),
        findsOneWidget,
      );
      expect(_keyed('request-match-lf-4'), findsOneWidget);
      expect(find.text('Graphing calculator to borrow for finals'), findsOneWidget);
      expect(find.textContaining('Any TI-84 for the last two weeks'), findsOneWidget, reason: 'a line of its details');
      expect(find.text(r'Up to $15 · Asked by Zev Kramer'), findsOneWidget);
      expect(find.descendant(of: _keyed('request-match-message-lf-4'), matching: find.text('Message Zev Kramer')),
          findsOneWidget);
      _expectAction(tester, 'request-match-message-lf-4', screen);
      // Only the one line of details may be cut; the title, the sentence, who asked and the button never are.
      expect(_cutIn(list).where((String words) => !words.startsWith('Any TI-84')), isEmpty);
      expect(tester.widget(_keyed('requests-not-now')), screen.laptop ? isA<DeskButton>() : isA<GestureDetector>());
      expect(find.descendant(of: _keyed('requests-not-now'), matching: find.text('Not now')), findsOneWidget);

      // Message: the app's own message sheet, with a first line that names the listing, which can be changed.
      await _tap(tester, 'request-match-message-lf-4');
      expect(list, findsNothing);
      expect(find.text('Message Zev Kramer'), findsOneWidget);
      expect(find.text('Looking For · Graphing calculator to borrow for finals'), findsOneWidget);
      expect(
        _boxWords(tester),
        'Hi, I have “TI-84 graphing calculator” listed on LCM. Is it what you are looking for?',
      );
      await tester.enterText(
        find.descendant(of: _keyed('message-box'), matching: find.byType(EditableText)),
        '${_boxWords(tester)} It has fresh batteries.',
      );
      await tester.pumpAndSettle();
      await _send(tester);
      expect(find.text('Message sent'), findsOneWidget);
      // Through the claim path: the request now counts the seller's claim.
      final Bounty asked = _c(tester).read(openBountiesProvider).singleWhere((Bounty b) => b.id == 'lf-4');
      expect(asked.claimWords, '1 claim');
      expect(asked.claimedBy(_c(tester).read(currentStudentProvider).id), isTrue);

      // Done: the list is back, and the row says so.
      await _tap(tester, 'sheet-done');
      expect(list, findsOneWidget);
      expect(find.descendant(of: _keyed('request-match-sent-lf-4'), matching: find.text('Message sent')),
          findsOneWidget);
      expect(_keyed('request-match-message-lf-4'), findsNothing);
      expect(find.descendant(of: _keyed('request-match-chat-lf-4'), matching: find.text('Open chat')), findsOneWidget);
      _expectAction(tester, 'request-match-chat-lf-4', screen);
      expect(find.descendant(of: _keyed('requests-not-now'), matching: find.text('Done')), findsOneWidget);
      // Nobody is left to message, so the sentence stops asking.
      expect(
        find.text('Your listing is posted. It may be what this student asked for on the Bounty Board. You have '
            'messaged them.'),
        findsOneWidget,
      );
      _expectSheetOrDialog(tester, list, screen);

      // Open chat: the conversation about the request, with the message, tagged as a bounty.
      await _tap(tester, 'request-match-chat-lf-4');
      expect(list, findsNothing);
      expect(find.byType(ConversationScreen), findsOneWidget);
      // (In a laptop's window the words show twice: in the conversation, and in its row of the list beside it.)
      expect(find.textContaining('It has fresh batteries.'), findsWidgets);
      final Conversation chat = _c(tester).read(chatArchiveProvider).all.singleWhere(
            (Conversation c) => c.subject.kind == ChatSubjectKind.lookingFor && c.subject.id == 'lf-4',
          );
      expect(chat.peerName, 'Zev Kramer');
      expect(chat.messages.single.bounty, isTrue);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('several requests: "Not now" closes the list, and the quiet line on the listing opens it again',
        (WidgetTester tester, _Screen screen) async {
      await _start(tester, screen);
      await _postListing(tester, 'Black hat box and a graphing calculator for finals');

      final Finder list = _keyed('requests-for-this');
      expect(list, findsOneWidget);
      expect(find.text('2 students are looking for this'), findsOneWidget);
      expect(
        find.text('Your listing is posted. It may be what these students asked for on the Bounty Board. Message any '
            'of them to offer it.'),
        findsOneWidget,
      );
      // Equal matches: the newest request first.
      expect(
        tester.getTopLeft(_keyed('request-match-lf-2')).dy,
        lessThan(tester.getTopLeft(_keyed('request-match-lf-4')).dy),
      );
      expect(find.text(r'Up to $25 · Asked by Shmuel Tessler'), findsOneWidget);
      _expectSheetOrDialog(tester, list, screen);

      await _tap(tester, 'requests-not-now');
      expect(list, findsNothing);
      expect(find.byType(ListingDetailScreen), findsOneWidget);

      // The line: quiet, on the seller's own page, and it opens the same list (which no longer says "is posted").
      final Finder line = _keyed('requests-line');
      expect(line, findsOneWidget);
      expect(find.descendant(of: line, matching: find.text('2 students may be looking for this')), findsOneWidget);
      expect(_cutIn(line), isEmpty);
      final Rect at = tester.getRect(line);
      expect(at.left, greaterThanOrEqualTo(0));
      expect(at.right, lessThanOrEqualTo(screen.size.width));
      if (screen.laptop) {
        expect(tester.widget(line), isA<DeskButton>());
        expect(at.width, lessThan(340), reason: 'as wide as its words');
        expect(at.top, greaterThan(tester.getRect(_keyed('detail-edit')).bottom), reason: 'under "Edit listing"');
      } else {
        expect(at.height, greaterThanOrEqualTo(AppMetrics.minTapTarget));
        expect(at.top, greaterThan(tester.getRect(_keyed('detail-price')).bottom), reason: 'under the price');
        expect(at.bottom, lessThan(tester.getRect(_keyed('detail-seller')).top), reason: 'above the seller');
      }
      await _tap(tester, 'requests-line');
      expect(list, findsOneWidget);
      expect(
        find.text('Your listing may be what these students asked for on the Bounty Board. Message any of them to '
            'offer it.'),
        findsOneWidget,
      );
      expect(_keyed('request-match-lf-2'), findsOneWidget);
      expect(_keyed('request-match-lf-4'), findsOneWidget);
      // Escape (a laptop) or a tap on the dimmed page closes it like "Not now".
      await _tap(tester, 'requests-not-now');
      expect(list, findsNothing);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('no request: nothing opens and the page has no line', (WidgetTester tester, _Screen screen) async {
      await _start(tester, screen);
      await _postListing(tester, 'Desk organizer, bamboo');
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      expect(find.text('This is your listing'), findsOneWidget);
      expect(_keyed('requests-for-this'), findsNothing);
      expect(_keyed('requests-line'), findsNothing);
      expect(find.byType(LookingForThisLine), findsOneWidget, reason: 'it was asked');
      expect(tester.getSize(find.byType(LookingForThisLine)).height, 0, reason: 'and takes no room');
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('the list opens by itself once only; a fetch that fails shows nothing, and the line is back when it '
        'gets through', (WidgetTester tester, _Screen screen) async {
      await _start(tester, screen);
      await _postListing(tester, 'TI-84 graphing calculator');
      expect(_keyed('requests-for-this'), findsOneWidget);
      await _tap(tester, 'requests-not-now');
      final String id = _c(tester).read(postedListingsProvider).single.id;

      // Back, and in again: the line is there, and nothing opens by itself a second time.
      _c(tester).read(appRouterProvider).pop();
      await tester.pumpAndSettle();
      await _open(tester, RoutePaths.listing(id));
      expect(_keyed('requests-for-this'), findsNothing);
      expect(find.descendant(of: _keyed('requests-line'), matching: find.text('One student may be looking for this')),
          findsOneWidget);

      // The pretend connection goes: asking who is looking fails, and the page shows nothing about it at all.
      _c(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      await tester.pumpAndSettle();
      expect(_keyed('requests-line'), findsNothing);
      expect(_keyed('requests-for-this'), findsNothing);
      expect(find.text('This is your listing'), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);
      _c(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      await tester.pumpAndSettle();
      expect(_keyed('requests-line'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('another student\'s listing has no line, though a request matches it', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      await _start(tester, screen);
      // Eitan Roth's TI-84, which Zev Kramer's request matches.
      await _open(tester, RoutePaths.listing('e2'));
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      expect(find.byType(LookingForThisLine), findsNothing);
      expect(_keyed('requests-line'), findsNothing);
      expect(_keyed('requests-for-this'), findsNothing);
    });

    _onEachScreen('a request the seller already answered says so, with the chat to open', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      await _start(tester, screen);
      await _postListing(tester, 'TI-84 graphing calculator');
      await _tap(tester, 'request-match-message-lf-4');
      await _send(tester);
      await _tap(tester, 'sheet-done');
      await _tap(tester, 'requests-not-now');
      final String id = _c(tester).read(postedListingsProvider).single.id;
      _c(tester).read(appRouterProvider).pop();
      await tester.pumpAndSettle();

      // Another day, the same page: the list knows the request was answered.
      await _open(tester, RoutePaths.listing(id));
      await _tap(tester, 'requests-line');
      expect(
        find.descendant(of: _keyed('request-match-sent-lf-4'), matching: find.text('You already messaged them')),
        findsOneWidget,
      );
      expect(_keyed('request-match-message-lf-4'), findsNothing);
      expect(_keyed('request-match-chat-lf-4'), findsOneWidget);
      expect(
        find.text('Your listing may be what this student asked for on the Bounty Board. You have messaged them.'),
        findsOneWidget,
      );
      expect(find.descendant(of: _keyed('requests-not-now'), matching: find.text('Not now')), findsOneWidget);
      await _tap(tester, 'request-match-chat-lf-4');
      expect(find.byType(ConversationScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('B. is it already on LCM?', () {
    Future<void> fillRequest(WidgetTester tester, {
      required String title,
      required String details,
      String category = 'electronics',
    }) async {
      await _open(tester, RoutePaths.newBounty);
      await _type(tester, 'bounty-title', title);
      await _tap(tester, 'bounty-kind-item');
      await pickBountyCategory(tester, category);
      await _type(tester, 'bounty-details', details);
      await _type(tester, 'bounty-budget', '40');
      await _tap(tester, 'bounty-submit');
    }

    _onEachScreen('"graphing calculator, for the stats final": the calculator and no coffee; "Message seller" opens a '
        'message with the request\'s own words; posting anyway stays possible', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      await _start(tester, screen);
      await fillRequest(tester, title: 'Graphing calculator', details: 'For the stats final.');

      final Finder sheet = find.byType(SuggestionsSheet);
      expect(sheet, findsOneWidget);
      _expectSheetOrDialog(tester, sheet, screen);
      expect(_keyed('suggestion-item-e2'), findsOneWidget);
      expect(find.text('TI-84 Plus CE graphing calculator'), findsOneWidget);
      expect(find.text('Finals Fuel'), findsNothing, reason: 'coffee is not a graphing calculator');
      expect(find.byWidgetPredicate((Widget w) => w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('suggestion-')), findsOneWidget);
      // Posting anyway is always possible: said in words, and the main button is in view.
      expect(
        find.text('This one looks close to what you need. Open it, or message who posted it. You can always post '
            'your request anyway.'),
        findsOneWidget,
      );
      final Rect anyway = tester.getRect(_keyed('bounty-post-anyway'));
      expect(anyway.bottom, lessThanOrEqualTo(screen.size.height));
      expect(anyway.top, greaterThan(tester.getRect(_keyed('message-suggestion-item-e2')).bottom));
      expect(find.descendant(of: _keyed('message-suggestion-item-e2'), matching: find.text('Message seller')),
          findsOneWidget);
      _expectAction(tester, 'message-suggestion-item-e2', screen);
      expect(_cutIn(sheet), isEmpty);

      // Message seller: to the listing's seller, about the listing, with what the student typed on the form.
      await _tap(tester, 'message-suggestion-item-e2');
      expect(sheet, findsNothing);
      expect(find.text('Message Eitan Roth'), findsOneWidget);
      expect(find.text('Item · TI-84 Plus CE graphing calculator'), findsOneWidget);
      expect(_boxWords(tester), 'Hi, I am looking for: Graphing calculator. For the stats final.');
      await _send(tester);
      expect(find.text('Message sent'), findsOneWidget);
      await _tap(tester, 'sheet-open-chat');
      expect(find.byType(ConversationScreen), findsOneWidget);
      final Conversation chat = _c(tester).read(chatArchiveProvider).all.singleWhere(
            (Conversation c) => c.subject.kind == ChatSubjectKind.item && c.subject.id == 'e2',
          );
      expect(chat.peerId, 's7');
      expect(chat.messages.single.text, 'Hi, I am looking for: Graphing calculator. For the stats final.');
      expect(chat.messages.single.bounty, isFalse, reason: 'a message to a seller is not a claim');

      // Back on the form, with everything typed, and nothing was posted.
      _c(tester).read(appRouterProvider).pop();
      await tester.pumpAndSettle();
      expect(find.byType(PostBountyScreen), findsOneWidget);
      expect(find.text('Graphing calculator'), findsWidgets);
      expect(_c(tester).read(myBountiesProvider), isEmpty);

      // Post anyway still posts.
      await _tap(tester, 'bounty-submit');
      await _tap(tester, 'bounty-post-anyway');
      expect(find.byType(PostBountyScreen), findsNothing);
      expect(_c(tester).read(myBountiesProvider).single.title, 'Graphing calculator');
      expect(tester.takeException(), isNull);
      await _toastGone(tester);
    });

    _onEachScreen('"bike lock" is not offered the bike: with nothing to show the sheet never opens, and the request '
        'is posted at once', (WidgetTester tester, _Screen screen) async {
      await _start(tester, screen);
      await fillRequest(tester, title: 'Bike lock', details: 'A U-lock or a chain, for my hybrid bike.');
      expect(find.byType(SuggestionsSheet), findsNothing);
      expect(find.text(bountyPostedWords), findsOneWidget);
      expect(_c(tester).read(myBountiesProvider).single.title, 'Bike lock');
      await _toastGone(tester);
    });

    testOnPhone('handed nothing, the sheet is never shown: the answer is "post" at once', (WidgetTester tester) async {
      await pumpApp(tester, signedIn: true);
      final BuildContext context = tester.element(find.byType(Navigator).first);
      final SuggestionChoice? choice = await showSuggestionsSheet(context, suggestions: const <KindedSuggestion>[]);
      await tester.pumpAndSettle();
      expect(choice?.postAnyway, isTrue);
      expect(find.byType(SuggestionsSheet), findsNothing);
    });
  });
}
