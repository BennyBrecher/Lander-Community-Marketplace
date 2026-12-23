// The SERVER build's two halves of matching a Looking For request with what is on LCM (2026-12-17), driven end to
// end against stand-ins for the generated client's endpoints (looking_for_fakes.dart), in a real font, on a phone 393
// wide and in laptop windows 1024 and 1280 wide:
//
//   A. "N students are looking for this" (lookingFor.findRequestsFor). Posting a NEW listing opens its page, and then
//      the list of requests the server says it may answer, by itself and once; the seller's own listing page keeps a
//      quiet line that opens the same list; a row's message goes through claimRequest and the row then says "Message
//      sent" with "Open chat"; a request the server says was already answered says so; and when the fetch fails
//      (LCM answers "temporary failure", or the call never gets through) nothing is shown at all.
//   B. "Is it already on LCM?" (lookingFor.findAnswers): the category picked on the form reaches the check; the rows
//      are shown in the order the server gave them, never taking turns by kind; "Message seller" opens a message with
//      the request's own words and is recorded as `messaged`; "Post anyway" stays in view with five rows on a phone;
//      and when the server returned nothing the sheet never shows.
// Run with the command in README.md.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_layout.dart';
import 'package:lcm/core/widgets/toast.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/bounties/data/serverpod_bounties.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/bounties/presentation/looking_for_this.dart';
import 'package:lcm/features/bounties/presentation/post_bounty_screen.dart';
import 'package:lcm/features/bounties/presentation/suggestions_sheet.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/listings/data/category_catalog.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/presentation/listing_detail_screen.dart';
import 'package:lcm/features/listings/presentation/post_listing_screen.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/messages/presentation/conversation_screen.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart' show useWindow;
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import 'connected_fakes.dart';
import 'fakes.dart';
import 'looking_for_fakes.dart';

final DateTime _now = serverNow.toLocal();

/// A listing sara_k (id 12, the student signed in) posted.
Listing _myListing({String id = '50', String title = 'Desk lamp'}) => Listing(
      id: id,
      title: title,
      price: 15,
      categorySlug: otherCategorySlug,
      condition: ListingCondition.good,
      description: 'Works well.',
      seller: const Seller(id: '12', name: 'sara_k', major: '', verified: true),
      pickupSpot: '',
      postedAt: noon,
      photoCount: 0,
      tenantId: collegeId,
    );

/// The stand-ins one test drives.
class _Fakes {
  _Fakes({List<Listing>? listings})
      : listings = FakeListings(listings),
        lookingFor = FakeLookingFor(),
        chat = FakeChat();

  final FakeListings listings;
  final FakeLookingFor lookingFor;
  final FakeChat chat;

  List<Override> get overrides => <Override>[
        signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
        profileServiceProvider.overrideWithValue(FakeProfiles()),
        listingsApiProvider.overrideWithValue(listings),
        chatApiProvider.overrideWithValue(chat),
        notificationsApiProvider.overrideWithValue(NoNotifications()),
        servicesApiProvider.overrideWithValue(NoServices()),
        myBusinessApiProvider.overrideWithValue(NoBusiness()),
        bookmarksApiProvider.overrideWithValue(NoBookmarks()),
        lookingForApiProvider.overrideWithValue(ServerpodLookingForApi(lookingFor, FakeBountyCategories())),
        adminApiProvider.overrideWithValue(
          DemoAdminApi.as(const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'), clock: () => _now),
        ),
      ];
}

/// The screens every part is checked on: an iPhone 393 wide, and laptop windows 1024 and 1280 wide.
enum _Screen {
  phone393(Size(393, 852)),
  laptop1024(Size(1024, 768)),
  laptop1280(Size(1280, 800));

  const _Screen(this.size);

  final Size size;

  bool get laptop => this != _Screen.phone393;
}

/// Starts the app signed in as sara_k (id 12) on [screen].
Future<void> _start(WidgetTester tester, _Fakes fakes, _Screen screen) async {
  await pumpApp(tester, now: _now, overrides: fakes.overrides);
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

Finder _keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// Opens the page at [address] over the app, the way a tap would.
Future<void> _open(WidgetTester tester, String address) async {
  unawaited(containerOf(tester).read(appRouterProvider).push(address));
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

/// Checks [sheet] is a sheet across the phone, or a dialog in the middle of a laptop's window.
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

/// The conversation page open on top, for the conversation [id].
Finder _chat(String id) =>
    find.byWidgetPredicate((Widget w) => w is ConversationScreen && w.conversationId == id);

/// Lets a toast's time run out, so no timer is left when the test ends.
Future<void> _toastGone(WidgetTester tester) async {
  await tester.pump(toastMinimum);
  await tester.pumpAndSettle();
}

/// How many times the server was asked which requests listing [id] may answer.
int _asksFor(FakeLookingFor lf, int id) => lf.asked.where((String a) => a == 'requests listing $id').length;

void main() {
  // The words are drawn in Roboto, close to the phone's and the browser's own font, so "cut" means what a reader sees.
  setUpAll(loadRealFontOnPhone);

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  group('A. students are looking for this', () {
    _onEachScreen('a new listing: its page opens, the server is asked once, and the list opens by itself', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      final _Fakes fakes = _Fakes()
        ..lookingFor.matches = <api.RequestMatch>[requestMatch(requestCard(7, 'Graphing calculator for finals'))];
      await _start(tester, fakes, screen);
      await _open(tester, RoutePaths.postListing);
      await _type(tester, 'post-title', 'TI-84 graphing calculator');
      await _tap(tester, 'post-category-electronics');
      await _type(tester, 'post-price', '45');
      await _tap(tester, 'post-submit');

      // Posted: the listing's own page, as always; the server was asked about that listing only afterwards.
      expect(find.byType(PostListingScreen), findsNothing);
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      expect(find.text('This is your listing'), findsOneWidget);
      expect(_asksFor(fakes.lookingFor, 50), 1);
      final Finder list = _keyed('requests-for-this');
      expect(list, findsOneWidget);
      _expectSheetOrDialog(tester, list, screen);
      expect(find.text('One student is looking for this'), findsOneWidget);
      expect(find.textContaining('Your listing is posted.'), findsOneWidget);
      expect(find.text('Graphing calculator for finals'), findsOneWidget);
      expect(find.text(r'Up to $40 · Asked by student_31'), findsOneWidget);
      expect(find.text('Details of Graphing calculator for finals.'), findsOneWidget);
      expect(_cutIn(list), isEmpty);

      // Not now: the line stays on the page, and the list does not come back by itself.
      await _tap(tester, 'requests-not-now');
      expect(list, findsNothing);
      expect(find.descendant(of: _keyed('requests-line'), matching: find.text('One student may be looking for this')),
          findsOneWidget);
      expect(_asksFor(fakes.lookingFor, 50), 1, reason: 'nothing was sent, so nothing is asked again');
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('the seller\'s own listing page: the line, the list, a message through claimRequest, and the row '
        'afterwards', (WidgetTester tester, _Screen screen) async {
      final _Fakes fakes = _Fakes(listings: <Listing>[_myListing()])
        ..lookingFor.matches = <api.RequestMatch>[
          requestMatch(requestCard(7, 'Desk lamp for my room'), score: 41),
          requestMatch(requestCard(9, 'A reading lamp', requester: 33, budgetCents: 0), score: 30),
        ];
      await _start(tester, fakes, screen);
      await _open(tester, RoutePaths.listing('50'));
      expect(_asksFor(fakes.lookingFor, 50), 1, reason: 'asked when the page opens');
      // Opened the ordinary way: only the line.
      expect(_keyed('requests-for-this'), findsNothing);
      final Finder line = _keyed('requests-line');
      expect(find.descendant(of: line, matching: find.text('2 students may be looking for this')), findsOneWidget);
      expect(_cutIn(line), isEmpty);
      if (screen.laptop) {
        expect(tester.widget(line), isA<DeskButton>());
        expect(tester.getRect(line).top, greaterThan(tester.getRect(_keyed('detail-edit')).bottom));
      } else {
        expect(tester.getRect(line).top, greaterThan(tester.getRect(_keyed('detail-price')).bottom));
        expect(tester.getRect(line).bottom, lessThan(tester.getRect(_keyed('detail-seller')).top));
      }

      await _tap(tester, 'requests-line');
      final Finder list = _keyed('requests-for-this');
      expect(list, findsOneWidget);
      _expectSheetOrDialog(tester, list, screen);
      expect(find.text('2 students are looking for this'), findsOneWidget);
      expect(find.textContaining('is posted'), findsNothing, reason: 'it was not posted a moment ago');
      // The server's order, best first.
      expect(
        tester.getTopLeft(_keyed('request-match-7')).dy,
        lessThan(tester.getTopLeft(_keyed('request-match-9')).dy),
      );
      expect(find.text('Hoping for free · Asked by student_33'), findsOneWidget);
      _expectAction(tester, 'request-match-message-7', screen);

      // Message the first: the first line names the listing, and Send is claimRequest with those words.
      await _tap(tester, 'request-match-message-7');
      expect(find.text('Message student_31'), findsOneWidget);
      expect(find.text('Looking For · Desk lamp for my room'), findsOneWidget);
      const String words = 'Hi, I have “Desk lamp” listed on LCM. Is it what you are looking for?';
      expect(_boxWords(tester), words);
      await _tap(tester, 'message-send');
      expect(fakes.lookingFor.asked, contains('claim 7 $words'));
      expect(find.text('Message sent'), findsOneWidget);

      // Done: the list is back, the row says it was sent and offers the chat; the other row is as it was.
      await _tap(tester, 'sheet-done');
      expect(list, findsOneWidget);
      expect(find.descendant(of: _keyed('request-match-sent-7'), matching: find.text('Message sent')), findsOneWidget);
      expect(_keyed('request-match-message-7'), findsNothing);
      expect(_keyed('request-match-message-9'), findsOneWidget);
      expect(find.textContaining('Message any of them to offer it.'), findsOneWidget, reason: 'one is left to message');
      expect(find.descendant(of: _keyed('requests-not-now'), matching: find.text('Done')), findsOneWidget);
      _expectAction(tester, 'request-match-chat-7', screen);
      _expectSheetOrDialog(tester, list, screen);

      // Open chat: the conversation claimRequest answered with.
      await _tap(tester, 'request-match-chat-7');
      expect(_chat('501'), findsOneWidget);
      expect(_asksFor(fakes.lookingFor, 50), 2, reason: 'asked again after a message, for the next opening');
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('a request the server says was already answered says so', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      final _Fakes fakes = _Fakes(listings: <Listing>[_myListing()])
        ..lookingFor.matches = <api.RequestMatch>[
          requestMatch(requestCard(7, 'Desk lamp for my room'), claimedByMe: true),
        ]
        // Her chat about that request, as Chat Archives lists it.
        ..chat.list = <ChatSummary>[
          ChatSummary(
            id: '501',
            peerId: '31',
            peerName: 'student_31',
            subject: const ChatSubject(
              kind: ChatSubjectKind.lookingFor,
              id: '7',
              title: 'Desk lamp for my room',
              route: '/bounty/7',
            ),
            lastAt: _now,
            unread: 0,
            pinned: false,
            lastText: 'I have a desk lamp, if you still need one.',
            lastSenderId: '12',
          ),
        ];
      await _start(tester, fakes, screen);
      await _open(tester, RoutePaths.listing('50'));
      await _tap(tester, 'requests-line');
      expect(
        find.descendant(of: _keyed('request-match-sent-7'), matching: find.text('You already messaged them')),
        findsOneWidget,
      );
      expect(_keyed('request-match-message-7'), findsNothing);
      await _tap(tester, 'request-match-chat-7');
      expect(_chat('501'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('a fetch that fails shows nothing at all: LCM answering "temporary failure", or no answer', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      final _Fakes fakes = _Fakes(listings: <Listing>[_myListing(), _myListing(id: '51', title: 'Desk fan')])
        ..lookingFor.matches = <api.RequestMatch>[requestMatch(requestCard(7, 'Desk lamp for my room'))]
        ..lookingFor.matchesDown = true;
      await _start(tester, fakes, screen);
      await _open(tester, RoutePaths.listing('50'));
      expect(_asksFor(fakes.lookingFor, 50), 1);
      expect(find.text('This is your listing'), findsOneWidget);
      expect(_keyed('requests-line'), findsNothing);
      expect(_keyed('requests-for-this'), findsNothing);
      expect(tester.getSize(find.byType(LookingForThisLine)).height, 0);
      expect(find.byType(ErrorWidget), findsNothing);

      // The call itself breaking is the same to the page: nothing.
      fakes.lookingFor
        ..matchesDown = false
        ..matchesCut = true;
      containerOf(tester).read(appRouterProvider).pop();
      await tester.pumpAndSettle();
      await _open(tester, RoutePaths.listing('51'));
      expect(_asksFor(fakes.lookingFor, 51), 1);
      expect(find.text('This is your listing'), findsOneWidget);
      expect(_keyed('requests-line'), findsNothing);
      expect(_keyed('requests-for-this'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('no request: no line; and another student\'s listing is never asked about', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      final _Fakes fakes = _Fakes(listings: <Listing>[_myListing(), lamp()]);
      await _start(tester, fakes, screen);
      await _open(tester, RoutePaths.listing('50'));
      expect(_asksFor(fakes.lookingFor, 50), 1);
      expect(_keyed('requests-line'), findsNothing);
      containerOf(tester).read(appRouterProvider).pop();
      await tester.pumpAndSettle();
      // covy's lamp, id 40.
      await _open(tester, RoutePaths.listing('40'));
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      expect(find.byType(LookingForThisLine), findsNothing);
      expect(_asksFor(fakes.lookingFor, 40), 0);
      expect(tester.takeException(), isNull);
    });
  });

  group('B. is it already on LCM?', () {
    /// Fills the request form for "A phone", filed under Phones (category 3), and presses Confirm.
    Future<void> askForAPhone(WidgetTester tester) async {
      await _open(tester, RoutePaths.newBounty);
      expect(find.byType(PostBountyScreen), findsOneWidget);
      await _tap(tester, 'bounty-category');
      await _tap(tester, 'bounty-category-3');
      await _type(tester, 'bounty-title', 'A phone');
      await _type(tester, 'bounty-details', 'Any working phone.');
      await _type(tester, 'bounty-budget', '40');
      await _tap(tester, 'bounty-submit');
    }

    _onEachScreen('the category picked reaches the check, and the rows are in the server\'s order, never taking '
        'turns; "Post anyway" stays in view under five rows', (WidgetTester tester, _Screen screen) async {
      final _Fakes fakes = _Fakes()
        // Best first as the server lists them: two services, then three listings.
        ..lookingFor.answers = <api.AnswerEntry>[
          serviceAnswer(5, 'Phone Fix', score: 61),
          serviceAnswer(6, 'Screen Help', score: 55),
          listingAnswer(40, 'Old iPhone'),
          listingAnswer(41, 'Spare phone'),
          listingAnswer(42, 'Flip phone'),
        ];
      await _start(tester, fakes, screen);
      await askForAPhone(tester);

      expect(fakes.lookingFor.asked.where((String a) => a.startsWith('find')), <String>['find item']);
      expect(fakes.lookingFor.findCategories, <int?>[3], reason: 'the category picked on the form');

      final Finder sheet = find.byType(SuggestionsSheet);
      expect(sheet, findsOneWidget);
      _expectSheetOrDialog(tester, sheet, screen);
      expect(
        find.text('These 5 look close to what you need. Open one, or message who posted it. You can always post your '
            'request anyway.'),
        findsOneWidget,
      );
      // Top to bottom as received: an item was asked for, and the two services still come first.
      final List<String> order = <String>[
        'suggestion-service-5',
        'suggestion-service-6',
        'suggestion-item-40',
        'suggestion-item-41',
        'suggestion-item-42',
      ];
      for (final String key in order) {
        expect(_keyed(key), findsOneWidget, reason: key);
      }
      final List<double> tops = <double>[for (final String key in order) tester.getTopLeft(_keyed(key)).dy];
      expect(tops, <double>[...tops]..sort(), reason: 'the rows are in the order the server gave them');
      expect(find.descendant(of: _keyed('message-suggestion-service-5'), matching: find.text('Message owner')),
          findsOneWidget);
      expect(find.descendant(of: _keyed('message-suggestion-item-40'), matching: find.text('Message seller')),
          findsOneWidget);
      // Posting anyway is always in reach: the button is on the screen, below where the rows scroll.
      final Rect anyway = tester.getRect(_keyed('bounty-post-anyway'));
      expect(anyway.bottom, lessThanOrEqualTo(screen.size.height));
      expect(anyway.top, greaterThan(0));
      expect(find.byKey(const Key('bounty-post-anyway')).hitTestable(), findsOneWidget);
      expect(find.byKey(const Key('bounty-keep-editing')).hitTestable(), findsOneWidget);

      await tester.tap(_keyed('bounty-post-anyway'));
      await tester.pumpAndSettle();
      expect(fakes.lookingFor.asked, contains('record 55 posted_anyway - -'));
      expect(fakes.lookingFor.checkIds.single, 55);
      expect(find.byType(PostBountyScreen), findsNothing);
      expect(tester.takeException(), isNull);
      await _toastGone(tester);
    });

    _onEachScreen('"Message seller": recorded as messaged, and the message sheet opens with the request\'s own words', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      final _Fakes fakes = _Fakes()
        ..lookingFor.answers = <api.AnswerEntry>[listingAnswer(40, 'Old iPhone'), serviceAnswer(5, 'Phone Fix')];
      await _start(tester, fakes, screen);
      await askForAPhone(tester);
      _expectAction(tester, 'message-suggestion-item-40', screen);
      expect(_cutIn(find.byType(SuggestionsSheet)), isEmpty);

      // A listing: the server's answer names no seller, so the sheet says who they are to the listing.
      await _tap(tester, 'message-suggestion-item-40');
      expect(fakes.lookingFor.asked.last, 'record 55 messaged listing 40');
      expect(find.byType(SuggestionsSheet), findsNothing);
      expect(find.text('Message the seller'), findsOneWidget);
      expect(find.text('Item · Old iPhone'), findsOneWidget);
      expect(_boxWords(tester), 'Hi, I am looking for: A phone. Any working phone.');
      await _tap(tester, 'message-send');
      expect(find.text('Message sent'), findsOneWidget);
      expect(find.text('It is in your Chat Archives, and the seller has been told.'), findsOneWidget);
      final ChatSubject about = fakes.chat.started.single;
      expect(about.kind, ChatSubjectKind.item);
      expect(about.id, '40');
      expect(fakes.chat.saved['7']!.single.text, 'Hi, I am looking for: A phone. Any working phone.');
      await _tap(tester, 'sheet-done');

      // The form kept everything; nothing was posted. Confirm again is a new check, and a service is messaged the
      // same way, by its owner's name.
      expect(find.byType(PostBountyScreen), findsOneWidget);
      expect(fakes.lookingFor.asked, isNot(contains('create')));
      await _tap(tester, 'bounty-submit');
      await _tap(tester, 'message-suggestion-service-5');
      expect(fakes.lookingFor.asked.last, 'record 55 messaged service 5');
      expect(find.text('Message student_32'), findsOneWidget);
      expect(find.text('Service · Phone Fix'), findsOneWidget);
      await _tap(tester, 'message-send');
      expect(fakes.chat.started.last.kind, ChatSubjectKind.service);
      expect(fakes.chat.started.last.id, '5');
      await _tap(tester, 'sheet-done');
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('the server returned nothing: the sheet never shows, and the request is posted at once', (
      WidgetTester tester,
      _Screen screen,
    ) async {
      final _Fakes fakes = _Fakes();
      await _start(tester, fakes, screen);
      await askForAPhone(tester);
      expect(fakes.lookingFor.asked.where((String a) => a.startsWith('find')), hasLength(1));
      expect(find.byType(SuggestionsSheet), findsNothing);
      expect(fakes.lookingFor.asked, contains('create'));
      expect(fakes.lookingFor.asked.where((String a) => a.startsWith('record')), isEmpty);
      expect(fakes.lookingFor.checkIds.single, isNull);
      expect(find.byType(PostBountyScreen), findsNothing);
      expect(tester.takeException(), isNull);
      await _toastGone(tester);
    });
  });
}
