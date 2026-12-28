// The SERVER build's Bounty Board pages, driven end to end against stand-ins for the generated client's LookingFor and
// Listings endpoints (looking_for_fakes.dart), on a phone and in a laptop's window: the board loads and filters by
// chip, and says so with "Try again" when it did not load; a pasted request address opens once the student is signed
// in; a request's page says "Loading…" while it waits, and "did not load" with "Try again"; posting asks for a
// category and runs the "Already on LCM?" check, recording what the student did (kept editing, opened one, posted
// anyway); editing waits for the request; a claim hands off to the chat the server answered with; the requester sees
// who claimed it and opens a chat with one; settling with stars, and when staff removed the earlier rating; take down
// and renew on Account; the line that says until when a request stays up; and Account's section while it loads and
// when it did not load. Each new part is checked at 1024, 1280 and 1440 wide and on a 390-wide phone.
// Run with the command in README.md.
import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/toast.dart';
import 'package:lcm/features/account/presentation/account_screen.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/serverpod_bounties.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/bounties/presentation/post_bounty_screen.dart';
import 'package:lcm/features/bounties/presentation/settle_bounty_screen.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/presentation/listing_detail_screen.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/messages/presentation/conversation_screen.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart' show useWindow;
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import 'connected_fakes.dart';
import 'fakes.dart';
import 'looking_for_fakes.dart';

final DateTime _now = serverNow.toLocal();

List<Override> _fakes(FakeLookingFor lf, {api.EndpointListings? categories}) => <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(FakeListings()),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
      servicesApiProvider.overrideWithValue(NoServices()),
      myBusinessApiProvider.overrideWithValue(NoBusiness()),
      bookmarksApiProvider.overrideWithValue(NoBookmarks()),
      lookingForApiProvider.overrideWithValue(ServerpodLookingForApi(lf, categories ?? FakeBountyCategories())),
      // Account asks what dashboards this person may open: a plain student, so none.
      adminApiProvider.overrideWithValue(
        DemoAdminApi.as(const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'), clock: () => _now),
      ),
    ];

/// The screens the pages are checked on: three laptop windows and a small phone.
enum _Screen {
  phone390(Size(390, 844)),
  laptop1024(Size(1024, 768)),
  laptop1280(Size(1280, 800)),
  laptop1440(Size(1440, 900));

  const _Screen(this.size);

  final Size size;

  bool get laptop => this != _Screen.phone390;
}

/// Starts the app signed in as sara_k (id 12), on the reference phone, or on [screen].
Future<void> _start(WidgetTester tester, FakeLookingFor lf, {_Screen? screen, api.EndpointListings? categories}) async {
  await pumpApp(tester, now: _now, overrides: _fakes(lf, categories: categories));
  if (screen == null) return;
  if (screen.laptop) {
    await useWindow(tester, screen.size);
  } else {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = screen.size * 3;
    tester.view.padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
    tester.view.viewPadding = tester.view.padding;
    await tester.pumpAndSettle();
  }
}

/// Runs [body] on each of the four screens, laptops as a Mac, the phone as an iPhone.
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

/// The address the app is on.
String _at(WidgetTester tester) =>
    containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.toString();

/// Opens the page at [address] over the app, the way a tap would.
Future<void> _open(WidgetTester tester, String address) async {
  unawaited(containerOf(tester).read(appRouterProvider).push(address));
  await tester.pumpAndSettle();
}

/// Taps the thing with [key], brought to the middle of whatever scrolls first, clear of the glass header and bar.
Future<void> _tap(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(_keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(_keyed(key));
  await tester.pumpAndSettle();
}

/// Lets a toast's time run out, so no timer is left when the test ends.
Future<void> _toastGone(WidgetTester tester) async {
  await tester.pump(toastMinimum);
  await tester.pumpAndSettle();
}

/// Scrolls the Account page until [key] is built and in view.
Future<void> _showOnAccount(WidgetTester tester, String key) async {
  await tester.scrollUntilVisible(
    find.byKey(Key(key)),
    240,
    scrollable: find.descendant(of: find.byType(AccountScreen), matching: find.byType(Scrollable)).first,
  );
  await tester.pumpAndSettle();
}

/// Checks a laptop's quiet action: a desk button, as wide as its words.
void _expectDeskButton(WidgetTester tester, String key) {
  final Finder button = find.descendant(of: _keyed(key), matching: find.byType(DeskButton), matchRoot: true);
  expect(button, findsOneWidget, reason: key);
  expect(tester.getSize(button).width, lessThan(220), reason: '$key is as wide as its words');
}

/// The conversation page open on top, for the conversation [id].
Finder _chat(String id) =>
    find.byWidgetPredicate((Widget w) => w is ConversationScreen && w.conversationId == id);

/// Checks [key] keeps clear of the window's edges and, on a laptop, does not run the window's width.
void _expectInWindow(WidgetTester tester, String key, _Screen screen) {
  final Rect r = tester.getRect(_keyed(key));
  expect(r.left, greaterThanOrEqualTo(0), reason: key);
  expect(r.right, lessThanOrEqualTo(screen.size.width), reason: key);
  if (screen.laptop) expect(r.width, lessThan(screen.size.width * 0.8), reason: '$key runs the window\'s width');
}

void main() {
  // The words are drawn in Roboto, close to the phone's and the browser's own font, so "cut" means what a reader sees.
  setUpAll(loadRealFontOnPhone);

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  group('the board', () {
    testOnPhone('loads the server\'s requests, and each chip asks for its kind', (WidgetTester tester) async {
      final FakeLookingFor lf = FakeLookingFor()
        ..board = <api.RequestCard>[
          requestCard(7, 'Mini fridge'),
          requestCard(6, 'Ride to Newark', categoryId: 40, kind: api.CategoryKind.request, budgetCents: 0),
        ];
      await _start(tester, lf);
      await tester.tap(tab('Looking For'));
      await tester.pumpAndSettle();
      expect(_keyed('bounty-note-7'), findsOneWidget);
      expect(_keyed('bounty-note-6'), findsOneWidget);
      expect(find.text('Hoping for free'), findsOneWidget);

      await tester.tap(_keyed('bounty-chip-items'));
      await tester.pumpAndSettle();
      expect(_keyed('bounty-note-7'), findsOneWidget);
      expect(_keyed('bounty-note-6'), findsNothing);
      await tester.tap(_keyed('bounty-chip-services'));
      await tester.pumpAndSettle();
      expect(_keyed('bounty-note-6'), findsOneWidget, reason: 'a ride is help, under Services');
      expect(_keyed('bounty-note-7'), findsNothing);
      expect(lf.asked.where((String a) => a.startsWith('search')), containsAll(<String>['search item', 'search service']));
      expect(containerOf(tester).exists(bountyStoreProvider), isFalse, reason: 'the practice requests were read');
    });

    _onEachScreen('a board that did not load says so with "Try again", which asks again',
        (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = FakeLookingFor()..boardDown = true;
      await _start(tester, lf, screen: screen);
      containerOf(tester).read(appRouterProvider).go(RoutePaths.bounties);
      await tester.pumpAndSettle();
      expect(_keyed('bounties-not-loaded'), findsOneWidget);
      expect(find.text('The Bounty Board did not load'), findsOneWidget);
      expect(find.text('LCM did not answer. Try again in a moment.'), findsOneWidget);
      _expectInWindow(tester, 'bounties-not-loaded', screen);
      if (screen.laptop) _expectDeskButton(tester, 'bounties-retry');
      lf
        ..boardDown = false
        ..board = <api.RequestCard>[requestCard(7, 'Mini fridge')];
      await _tap(tester, 'bounties-retry');
      expect(_keyed('bounties-not-loaded'), findsNothing);
      expect(_keyed('bounty-note-7'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testOnPhone('a pasted request address opens that request once the student is signed in', (WidgetTester tester) async {
    tester.platformDispatcher.defaultRouteNameTestValue = RoutePaths.bounty('7');
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final FakeLookingFor lf = FakeLookingFor()..pages = <int, api.RequestDetail>{7: requestDetail(requestCard(7, 'Mini fridge'))};
    await _start(tester, lf);
    await tester.pumpAndSettle();
    expect(containerOf(tester).read(serverSessionProvider).step, SignInStep.ready);
    expect(_at(tester), RoutePaths.bounty('7'));
    expect(find.text('Mini fridge'), findsWidgets);
    expect(lf.asked, contains('get 7'));
  });

  group('a request\'s page', () {
    _onEachScreen('"Loading this request…" while the server is asked, then the request with until when it stays up',
        (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = FakeLookingFor()
        ..pages = <int, api.RequestDetail>{7: requestDetail(requestCard(7, 'Mini fridge'))}
        ..holdGet = Completer<void>();
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.bounty('7'));
      expect(_keyed('bounty-loading'), findsOneWidget);
      expect(find.text('Loading this request…'), findsOneWidget);
      expect(_keyed('bounty-gone'), findsNothing, reason: 'never "off the board" about one that has not come yet');
      _expectInWindow(tester, 'bounty-loading', screen);
      lf.holdGet!.complete();
      await tester.pumpAndSettle();
      expect(_keyed('bounty-loading'), findsNothing);
      expect(_keyed('bounty-detail-until'), findsOneWidget);
      expect(find.text('On the Bounty Board until 14 Jan 2027.'), findsOneWidget);
      _expectInWindow(tester, 'bounty-detail-until', screen);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('a request that did not load says so, and "Try again" asks again',
        (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = FakeLookingFor();
      await _start(tester, lf, screen: screen);
      // The answer to this one ask never comes back.
      lf.holdGet = Completer<void>();
      await _open(tester, RoutePaths.bounty('7'));
      lf.holdGet!.completeError(StateError('cut'));
      await tester.pumpAndSettle();
      expect(_keyed('bounty-not-loaded'), findsOneWidget);
      expect(find.text('This request did not load'), findsOneWidget);
      _expectInWindow(tester, 'bounty-not-loaded', screen);
      if (screen.laptop) _expectDeskButton(tester, 'bounty-retry');
      lf
        ..holdGet = null
        ..pages = <int, api.RequestDetail>{7: requestDetail(requestCard(7, 'Mini fridge'))};
      await _tap(tester, 'bounty-retry');
      expect(_keyed('bounty-not-loaded'), findsNothing);
      expect(find.text('Mini fridge'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('claiming: the claim is the message, and "Open chat" opens the conversation the server answered with',
        (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = FakeLookingFor()
        ..pages = <int, api.RequestDetail>{7: requestDetail(requestCard(7, 'Mini fridge'))};
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.bounty('7'));
      await _tap(tester, 'bounty-claim');
      expect(find.text('Claim Bounty'), findsWidgets);
      await tester.enterText(find.descendant(of: _keyed('message-box'), matching: find.byType(EditableText)), 'I have one.');
      await tester.pumpAndSettle();
      await _tap(tester, 'message-send');
      expect(lf.asked, contains('claim 7 I have one.'));
      expect(find.text('Claim sent'), findsOneWidget);
      await _tap(tester, 'sheet-open-chat');
      expect(_chat('501'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('the requester sees who claimed it and opens the chat with one',
        (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = FakeLookingFor()
        ..pages = <int, api.RequestDetail>{
          8: requestDetail(
            requestCard(8, 'Calc notes', requester: 12, claims: 2),
            claims: <api.RequestClaimView>[claimView(31, 501), claimView(32, 502)],
          ),
        };
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.bounty('8'));
      expect(find.text('2 students claimed it.'), findsOneWidget);
      expect(_keyed('bounty-claimer-31'), findsOneWidget);
      expect(_keyed('bounty-claimer-32'), findsOneWidget);
      // Export F: the owner's until line no longer sends them to Account, because Renew is on this page.
      expect(
        find.text('On the Bounty Board until 14 Jan 2027. Renew it to keep it up longer.'),
        findsOneWidget,
        reason: 'the owner\'s until line',
      );
      expect(find.textContaining('from your Account page'), findsNothing);
      if (screen.laptop) _expectDeskButton(tester, 'bounty-claimer-chat-32');
      _expectInWindow(tester, 'bounty-claimer-32', screen);
      await _tap(tester, 'bounty-claimer-chat-32');
      expect(_chat('502'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('closed without settling: "taken down or ran out", and its owner renews it for 30 days',
        (WidgetTester tester, _Screen screen) async {
      final DateTime closed = DateTime.utc(2026, 12, 10, 12);
      final FakeLookingFor lf = FakeLookingFor()
        ..pages = <int, api.RequestDetail>{
          8: requestDetail(
            requestCard(8, 'Calc notes', requester: 12, status: api.LookingForStatus.expired, expiresAt: closed),
          ),
        };
      lf.onRenew = (int id) {
        lf.pages[id] = requestDetail(requestCard(id, 'Calc notes', requester: 12));
        return api.RequestResult(outcome: ok(), request: lf.pages[id]);
      };
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.bounty('8'));
      expect(find.text('Closed'), findsWidgets);
      expect(
        find.text('It was taken down or ran out on 10 Dec 2026, and it is off the Bounty Board. Renew puts it '
            'back for 30 days.'),
        findsOneWidget,
      );
      if (screen.laptop) expect(tester.getSize(_keyed('bounty-renew')).width, lessThan(260));
      await _tap(tester, 'bounty-renew');
      expect(lf.asked, contains('renew 8'));
      expect(find.text('Renewed. It is back on the Bounty Board for 30 days.'), findsOneWidget);
      expect(_keyed('bounty-detail-until'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _toastGone(tester);
    });
  });

  // FA (5.4): LCM warns the owner three days before a request runs out, and the notice opens this page.
  group('Renew for an open request', () {
    /// sara's own open request 8, which ends on [ends]; renewed, it ends 30 days after the server's now.
    FakeLookingFor ownOpen({int claims = 0}) {
      final DateTime ends = serverNow.add(const Duration(days: 3));
      final FakeLookingFor lf = FakeLookingFor()
        ..pages = <int, api.RequestDetail>{
          8: requestDetail(
            requestCard(8, 'Calc notes', requester: 12, claims: claims, expiresAt: ends),
            claims: <api.RequestClaimView>[for (int i = 0; i < claims; i++) claimView(31 + i, 501 + i)],
          ),
        };
      lf.onRenew = (int id) {
        lf.pages[id] = requestDetail(requestCard(id, 'Calc notes', requester: 12, claims: claims));
        return api.RequestResult(outcome: ok(), request: lf.pages[id]);
      };
      return lf;
    }

    _onEachScreen('M2, on its page: the owner renews it, is told it stays up, and the line says the new day',
        (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = ownOpen();
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.bounty('8'));
      expect(find.text('On the Bounty Board until 18 Dec 2026. Renew it to keep it up longer.'), findsOneWidget);
      expect(find.descendant(of: _keyed('bounty-renew'), matching: find.text('Renew for 30 days')), findsOneWidget);
      _expectInWindow(tester, 'bounty-renew', screen);
      if (screen.laptop) {
        // The laptop: a quiet button as wide as its words, on the sheet with the owner's other controls.
        expect(find.ancestor(of: _keyed('bounty-renew'), matching: _keyed('bounty-side')), findsOneWidget);
        _expectDeskButton(tester, 'bounty-renew');
        final Rect renew = tester.getRect(_keyed('bounty-renew'));
        expect(renew.top, greaterThan(tester.getRect(_keyed('bounty-settle')).bottom));
        expect(renew.bottom, lessThan(tester.getRect(_keyed('bounty-edit')).top));
      } else {
        // A phone: under the line that speaks of it, a finger's height tall.
        expect(find.ancestor(of: _keyed('bounty-renew'), matching: _keyed('bounty-detail')), findsOneWidget);
        expect(tester.getSize(_keyed('bounty-renew')).height, greaterThanOrEqualTo(44));
        expect(tester.getRect(_keyed('bounty-renew')).top,
            greaterThanOrEqualTo(tester.getRect(_keyed('bounty-detail-until')).bottom));
      }
      await _tap(tester, 'bounty-renew');
      expect(lf.asked, contains('renew 8'));
      expect(find.text('Renewed. It stays on the Bounty Board for 30 days.'), findsOneWidget);
      expect(find.text('On the Bounty Board until 14 Jan 2027. Renew it to keep it up longer.'), findsOneWidget);
      expect(_keyed('bounty-renew'), findsOneWidget, reason: 'it can be renewed again');
      expect(tester.takeException(), isNull);
      await _toastGone(tester);
    });

    _onEachScreen('on its page, with claims: Renew beside Settle Bounty, which stays the main button',
        (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = ownOpen(claims: 2);
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.bounty('8'));
      expect(_keyed('bounty-settle'), findsOneWidget);
      expect(_keyed('bounty-renew'), findsOneWidget);
      _expectInWindow(tester, 'bounty-renew', screen);
      await _tap(tester, 'bounty-renew');
      expect(lf.asked, contains('renew 8'));
      expect(tester.takeException(), isNull);
      await _toastGone(tester);
    });

    _onEachScreen('refused: the toast says why, and nothing changes', (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = ownOpen();
      lf.onRenew = (int id) => api.RequestResult(outcome: no(api.OutcomeCode.temporary_failure, 'Down'));
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.bounty('8'));
      await _tap(tester, 'bounty-renew');
      expect(find.text('Not renewed: LCM did not answer. Your entries are kept. Try again.'), findsOneWidget);
      expect(find.text('On the Bounty Board until 18 Dec 2026. Renew it to keep it up longer.'), findsOneWidget);
      await _toastGone(tester);
    });

    _onEachScreen('another student\'s open request has no Renew', (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = FakeLookingFor()
        ..pages = <int, api.RequestDetail>{7: requestDetail(requestCard(7, 'Mini fridge'))};
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.bounty('7'));
      expect(_keyed('bounty-claim'), findsOneWidget);
      expect(_keyed('bounty-renew'), findsNothing);
      expect(find.text('On the Bounty Board until 14 Jan 2027.'), findsOneWidget);
    });

    _onEachScreen('on its row in Account: Renew between Edit and Take down, and the row says the new day',
        (WidgetTester tester, _Screen screen) async {
      final DateTime ends = serverNow.add(const Duration(days: 3));
      final FakeLookingFor lf = FakeLookingFor()
        ..mine = <api.RequestCard>[requestCard(8, 'Calc notes', requester: 12, expiresAt: ends)];
      lf.onRenew = (int id) {
        lf.mine = <api.RequestCard>[requestCard(8, 'Calc notes', requester: 12)];
        return api.RequestResult(outcome: ok(), request: requestDetail(lf.mine.single));
      };
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.account);
      await _showOnAccount(tester, 'account-request-8');
      expect(find.textContaining('On the Bounty Board until 18 Dec 2026.'), findsOneWidget);
      expect(find.descendant(of: _keyed('account-request-renew-8'), matching: find.text('Renew')), findsOneWidget);
      if (screen.laptop) _expectDeskButton(tester, 'account-request-renew-8');
      const List<String> controls = <String>[
        'account-request-edit-8',
        'account-request-renew-8',
        'account-request-take-down-8',
      ];
      for (final String key in controls) {
        _expectInWindow(tester, key, screen);
        expect(find.descendant(of: _keyed('account-request-8'), matching: _keyed(key)), findsOneWidget, reason: key);
      }
      // No word of a button is cut: each is as wide as its words need.
      for (final String label in <String>['Edit', 'Renew', 'Take down']) {
        final Finder words = find.descendant(of: _keyed('account-request-8'), matching: find.text(label));
        expect(words, findsOneWidget, reason: label);
        final RenderParagraph drawn = tester.renderObject<RenderParagraph>(
          find.descendant(of: words, matching: find.byType(RichText), matchRoot: true).first,
        );
        expect(drawn.didExceedMaxLines, isFalse, reason: '"$label" is cut');
      }
      await _tap(tester, 'account-request-renew-8');
      expect(lf.asked, contains('renew 8'));
      expect(find.text('Renewed. It stays on the Bounty Board for 30 days.'), findsOneWidget);
      await _toastGone(tester);
      expect(find.textContaining('On the Bounty Board until 14 Jan 2027.'), findsOneWidget);
      expect(_keyed('account-request-renew-8'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('posting', () {
    testOnPhone('opened from Home\'s meals line the form starts with Meal chosen (an ask, not a request: 2026-12-20); '
        'opened any other way it starts empty', (WidgetTester tester) async {
      await _start(tester, FakeLookingFor(), categories: _CategoriesWithMeals());
      await _open(tester, RoutePaths.newMealRequest);
      expect(_keyed('meal-mode-ask'), findsOneWidget);
      expect(_keyed('bounty-category'), findsNothing);
      expect(find.text('Meals · Items'), findsNothing);
      // Untouched, leaving asks nothing.
      await _tap(tester, 'bounty-cancel');
      expect(find.byType(PostBountyScreen), findsNothing);
      expect(find.text('Discard changes?'), findsNothing);

      await _open(tester, RoutePaths.newBounty);
      expect(find.text('Choose a category'), findsOneWidget);
      expect(find.text('Mini fridge for my dorm room'), findsOneWidget);
      expect(find.text('Meals · Items'), findsNothing);
    });

    _onEachScreen('a category from the list, then "Already on LCM?": kept editing, opened one, posted anyway',
        (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = FakeLookingFor()..answers = <api.AnswerEntry>[listingAnswer(40, 'Old iPhone')];
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.newBounty);
      expect(find.byType(PostBountyScreen), findsOneWidget);
      // Item, Service or Meal first (2026-12-20); then, for a request, a category of that kind.
      expect(_keyed('bounty-kind-meal'), findsOneWidget);
      expect(find.textContaining('What kind of thing?', findRichText: true), findsOneWidget);
      _expectInWindow(tester, 'bounty-category', screen);

      // Confirm with nothing: the category box says what it needs.
      await _tap(tester, 'bounty-submit');
      expect(find.text('Choose what kind of thing you are looking for.'), findsOneWidget);

      await _tap(tester, 'bounty-category');
      expect(_keyed('bounty-category-list'), findsOneWidget);
      final Rect list = tester.getRect(_keyed('bounty-category-list'));
      if (screen.laptop) {
        expect(list.width, lessThan(screen.size.width * 0.6), reason: 'a dialog in the middle, not a sheet');
        expect(list.center.dx, closeTo(screen.size.width / 2, screen.size.width * 0.1));
      } else {
        expect(list.width, greaterThan(screen.size.width * 0.8), reason: 'a sheet across the phone');
      }
      expect(find.text('OTHER HELP'), findsOneWidget);
      await _tap(tester, 'bounty-category-3');
      expect(_keyed('bounty-category-list'), findsNothing);
      expect(find.text('Phones · Items'), findsOneWidget);

      await tester.enterText(find.descendant(of: _keyed('bounty-title'), matching: find.byType(EditableText)), 'A phone');
      await tester.enterText(
        find.descendant(of: _keyed('bounty-details'), matching: find.byType(EditableText)),
        'Any working phone.',
      );
      await tester.enterText(find.descendant(of: _keyed('bounty-budget'), matching: find.byType(EditableText)), '0');
      await tester.pumpAndSettle();

      // Keep editing.
      await _tap(tester, 'bounty-submit');
      expect(lf.asked.where((String a) => a.startsWith('find')), <String>['find item']);
      expect(_keyed('suggestion-item-40'), findsOneWidget);
      await _tap(tester, 'bounty-keep-editing');
      expect(lf.asked.last, 'record 55 kept_editing - -');
      expect(find.byType(PostBountyScreen), findsOneWidget);

      // Open one.
      await _tap(tester, 'bounty-submit');
      await _tap(tester, 'suggestion-item-40');
      expect(lf.asked.last, 'record 55 opened listing 40');
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      containerOf(tester).read(appRouterProvider).pop();
      await tester.pumpAndSettle();

      // Post anyway: recorded, and posted with the check and the budget in cents.
      await _tap(tester, 'bounty-submit');
      await _tap(tester, 'bounty-post-anyway');
      expect(lf.asked, contains('record 55 posted_anyway - -'));
      expect(lf.asked, contains('get 90'), reason: 'the new request is fetched once posted');
      expect(lf.drafts.single.categoryId, 3);
      expect(lf.drafts.single.budgetCents, 0);
      expect(lf.checkIds.single, 55);
      expect(find.byType(PostBountyScreen), findsNothing);
      expect(tester.takeException(), isNull);
      await _toastGone(tester);
    });

    testOnPhone('editing waits for the request, then saves the change', (WidgetTester tester) async {
      final FakeLookingFor lf = FakeLookingFor()
        ..pages = <int, api.RequestDetail>{8: requestDetail(requestCard(8, 'Calc notes', requester: 12))}
        ..holdGet = Completer<void>();
      await _start(tester, lf);
      await _open(tester, RoutePaths.editBounty('8'));
      expect(_keyed('bounty-form-loading'), findsOneWidget);
      expect(find.text('Loading your request…'), findsOneWidget);
      expect(_keyed('bounty-not-yours'), findsNothing);
      lf.holdGet!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Electronics · Items'), findsOneWidget);
      await tester.enterText(find.descendant(of: _keyed('bounty-budget'), matching: find.byType(EditableText)), '70');
      await tester.pumpAndSettle();
      await _tap(tester, 'bounty-submit');
      expect(lf.asked, contains('update 8'));
      expect(lf.drafts.single.budgetCents, 7000);
      expect(find.byType(PostBountyScreen), findsNothing);
      await _toastGone(tester);
    });
  });

  group('settling', () {
    api.RequestDetail claimed() => requestDetail(
          requestCard(8, 'Calc notes', requester: 12, claims: 1),
          claims: <api.RequestClaimView>[claimView(31, 501)],
        );

    _onEachScreen('with stars: the server is asked once, and the page is left', (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = FakeLookingFor()..pages = <int, api.RequestDetail>{8: claimed()};
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.settleBounty('8'));
      await _tap(tester, 'settle-claimant-31');
      await _tap(tester, 'settle-star-4');
      await _tap(tester, 'settle-submit');
      expect(lf.asked, contains('settle 8 31 4'));
      expect(find.byType(SettleBountyScreen), findsNothing);
      expect(tester.takeException(), isNull);
      await _toastGone(tester);
    });

    testOnPhone('when staff removed the earlier rating, it settles and the toast says no rating was added',
        (WidgetTester tester) async {
      const String note = 'Staff removed your earlier rating of student_31, so settling adds no rating.';
      final FakeLookingFor lf = FakeLookingFor()..pages = <int, api.RequestDetail>{8: claimed()};
      lf.onSettle = (int id, int claimant, int? stars) =>
          api.SettleRequestResult(outcome: ok(), ratingWritten: false, ratingNote: note);
      await _start(tester, lf);
      await _open(tester, RoutePaths.settleBounty('8'));
      await _tap(tester, 'settle-claimant-31');
      await _tap(tester, 'settle-star-5');
      await _tap(tester, 'settle-submit');
      expect(find.text('Settled with student_31. $note'), findsOneWidget);
      await _toastGone(tester);
    });

    testOnPhone('"Loading this request…" until the request with its claims has come', (WidgetTester tester) async {
      final FakeLookingFor lf = FakeLookingFor()
        ..pages = <int, api.RequestDetail>{8: claimed()}
        ..holdGet = Completer<void>();
      await _start(tester, lf);
      await _open(tester, RoutePaths.settleBounty('8'));
      expect(_keyed('settle-loading'), findsOneWidget);
      expect(_keyed('settle-unavailable'), findsNothing);
      lf.holdGet!.complete();
      await tester.pumpAndSettle();
      expect(_keyed('settle-claimant-31'), findsOneWidget);
    });
  });

  group('my requests, on Account', () {
    _onEachScreen('take down, then renew; the open one says until when it stays up',
        (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = FakeLookingFor()..mine = <api.RequestCard>[requestCard(8, 'Calc notes', requester: 12)];
      lf.onClose = (int id) {
        lf.mine = <api.RequestCard>[
          requestCard(8, 'Calc notes', requester: 12, status: api.LookingForStatus.expired, expiresAt: serverNow),
        ];
        return api.RequestResult(outcome: ok(), request: requestDetail(lf.mine.single));
      };
      lf.onRenew = (int id) {
        lf.mine = <api.RequestCard>[requestCard(8, 'Calc notes', requester: 12)];
        return api.RequestResult(outcome: ok(), request: requestDetail(lf.mine.single));
      };
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.account);
      await _showOnAccount(tester, 'account-request-8');
      expect(find.textContaining('On the Bounty Board until 14 Jan 2027.'), findsOneWidget);
      await _tap(tester, 'account-request-take-down-8');
      await _tap(tester, 'bounty-take-down-confirm');
      expect(lf.asked, contains('close 8'));
      await _toastGone(tester);
      expect(find.descendant(of: _keyed('account-request-status-8'), matching: find.text('Closed')), findsOneWidget);
      expect(find.textContaining('taken down or ran out'), findsOneWidget);
      if (screen.laptop) _expectDeskButton(tester, 'account-request-renew-8');
      _expectInWindow(tester, 'account-request-renew-8', screen);
      await _tap(tester, 'account-request-renew-8');
      expect(lf.asked, contains('renew 8'));
      expect(find.text('Renewed. It is back on the Bounty Board for 30 days.'), findsOneWidget);
      await _toastGone(tester);
      expect(find.descendant(of: _keyed('account-request-status-8'), matching: find.text('Open')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    _onEachScreen('"Loading your requests…", and when they did not load, "Try again"',
        (WidgetTester tester, _Screen screen) async {
      final FakeLookingFor lf = FakeLookingFor()..holdMine = Completer<void>();
      await _start(tester, lf, screen: screen);
      await _open(tester, RoutePaths.account);
      await _showOnAccount(tester, 'account-requests-loading');
      expect(find.text('Loading your requests…'), findsOneWidget);
      lf.mineDown = true;
      lf.holdMine!.complete();
      await tester.pumpAndSettle();
      expect(_keyed('account-requests-not-loaded'), findsOneWidget);
      expect(find.text('Your requests did not load'), findsOneWidget);
      _expectInWindow(tester, 'account-requests-not-loaded', screen);
      if (screen.laptop) _expectDeskButton(tester, 'account-requests-retry');
      lf
        ..holdMine = null
        ..mineDown = false
        ..mine = <api.RequestCard>[requestCard(8, 'Calc notes', requester: 12)];
      await _tap(tester, 'account-requests-retry');
      expect(_keyed('account-requests-not-loaded'), findsNothing);
      expect(_keyed('account-request-8'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

/// The category list with Food and Meals under it, as LCM's server has them.
class _CategoriesWithMeals extends FakeBountyCategories {
  @override
  Future<api.CategoriesResult> listCategories() async {
    final api.CategoriesResult base = await super.listCategories();
    api.CategoryView category(int id, String slug, String name, int order, {int? parentId}) => api.CategoryView(
          id: id,
          parentId: parentId,
          kind: api.CategoryKind.item,
          slug: slug,
          name: name,
          sortOrder: order,
          freeOnly: slug == 'meals',
        );
    return api.CategoriesResult(
      outcome: base.outcome,
      categories: <api.CategoryView>[
        ...base.categories,
        category(90, 'food', 'Food', 900),
        category(92, 'meals', 'Meals', 902, parentId: 90),
      ],
    );
  }
}
