// The SERVER build's screens, driven end to end against fakes (fakes.dart): the sign-in card, the four-screen
// wizard, Home on fetched listings, the bell's list on the server's notifications (none here; its own tests are in
// notifications_test.dart), the Bounty Board on the server's requests, posting, Message seller, and the conversation
// page when its live stream drops. Services and bookmarks are connected; their pages are tested in
// connected_pages_test.dart, the Bounty Board's in bounty_pages_test.dart. Run with the command in README.md; a plain
// `flutter test` does not compile these as the server build, so they would not be testing it.
import 'dart:async';

import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/corkboard/empty_corkboard.dart';
import 'package:lcm/core/widgets/corkboard/paper_sheet.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart' show DeskFocusRing;
import 'package:lcm/core/widgets/empty_state.dart';
import 'package:lcm/core/widgets/not_connected.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/presentation/onboarding/onboarding_draft.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounties_repository.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';

import '../test/support/pump_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

List<Override> _fakes({
  required FakeGateway gateway,
  required FakeProfiles profiles,
  FakeListings? listings,
  FakeChat? chat,
}) =>
    <Override>[
      signInGatewayProvider.overrideWithValue(gateway),
      profileServiceProvider.overrideWithValue(profiles),
      listingsApiProvider.overrideWithValue(listings ?? FakeListings()),
      chatApiProvider.overrideWithValue(chat ?? FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
      // Services, bookmarks and Looking For are connected: an empty hub, no bookmarks, no services of her own, an
      // empty Bounty Board.
      servicesApiProvider.overrideWithValue(NoServices()),
      myBusinessApiProvider.overrideWithValue(NoBusiness()),
      bookmarksApiProvider.overrideWithValue(NoBookmarks()),
      lookingForApiProvider.overrideWithValue(NoLookingFor()),
    ];

/// Opens the page at [address] over the app, the way a tap would.
Future<void> _open(WidgetTester tester, String address) async {
  unawaited(containerOf(tester).read(appRouterProvider).push(address));
  await tester.pumpAndSettle();
}

void main() {
  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
    expect(backendSetupProblem, isNull, reason: 'run with LCM_API_URL and LCM_AUTH_ISSUER set');
  });

  testOnPhone('signed out: the card has no password field; both buttons open the sign-in page', (WidgetTester tester) async {
    final FakeGateway gateway = FakeGateway();
    await pumpApp(tester, overrides: _fakes(gateway: gateway, profiles: FakeProfiles()));
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    expect(find.byKey(const Key('login-create')), findsOneWidget);
    expect(find.byKey(const Key('login-username')), findsNothing);
    expect(find.byKey(const Key('login-password')), findsNothing);
    expect(find.byKey(const Key('login-demo')), findsNothing, reason: 'no demo accounts in the server build');

    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.tap(find.byKey(const Key('login-create')));
    await tester.pumpAndSettle();
    expect(gateway.calls, <String>['sign-in', 'sign-up']);
  });

  // An iPhone SE in Safari leaves the page about 548 points of height, and the card then stands just where the foot of
  // "LCM" is: the card cut the cycle mark (seen 2026-12-27). The name and its kicker now move up together, 32 at most,
  // to leave 12 clear under the mark. Every height a browser's bars can leave is walked, so the rule holds wherever
  // the card happens to stand.
  testOnPhone('signed out on a short screen: "LCM" moves up to stay, and the card never cuts its mark', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, overrides: _fakes(gateway: FakeGateway(), profiles: FakeProfiles()));
    // A page in a browser: the browser keeps the clock and the home bar out of it.
    tester.view.padding = FakeViewPadding.zero;
    tester.view.viewPadding = FakeViewPadding.zero;
    final Finder name = find.byKey(const Key('sign-in-wordmark'));
    final Finder mark = find.byKey(const Key('sign-in-mark'));
    final Finder kicker = find.text('LANDER COMMUNITY MARKETPLACE');
    int moved = 0;
    int leftOut = 0;
    int untouched = 0;
    for (double height = 440; height <= 760; height += 4) {
      tester.view.physicalSize = Size(375, height) * phonePixelRatio;
      await tester.pumpAndSettle();
      final String at = 'a screen $height tall';
      final double card = tester.getRect(find.byKey(const Key('sign-in-card'))).top;
      final double top = tester.getRect(name).top;
      // Left out: placed under the room above the card, where the clip around the words hides it.
      if (top >= card) {
        leftOut += 1;
        continue;
      }
      // The arrows end 22 of the picture's 192 rows above its foot.
      final Rect picture = tester.getRect(mark);
      final double foot = picture.bottom - picture.height * 22 / 192;
      expect(foot, lessThanOrEqualTo(card + 0.6), reason: 'the mark is whole on $at');
      expect(top, inInclusiveRange(118 - 32, 118), reason: at);
      expect(tester.getRect(kicker).top, closeTo(top - 22, 0.01), reason: 'the kicker goes with it on $at');
      if (top == 118) {
        untouched += 1;
        expect(card - foot, greaterThanOrEqualTo(12 - 0.6), reason: 'where nothing moves there is air on $at');
      } else {
        moved += 1;
        // Short of the full 32 it has moved just far enough.
        if (top > 118 - 32) expect(card - foot, closeTo(12, 0.6), reason: at);
      }
    }
    expect(moved, greaterThan(0), reason: 'some short screen keeps "LCM" by moving it up');
    expect(leftOut, greaterThan(0), reason: 'a screen too short for it leaves it out');
    expect(untouched, greaterThan(0), reason: 'a tall screen is as it was');
  });

  testWidgets(
    'signed out, at 1280 by 800, by keyboard alone: Tab reaches "Sign in", "Create an account" and "Is LCM up?", each '
    'with the focus ring; Enter and Space press them',
    (WidgetTester tester) async {
      final FakeGateway gateway = FakeGateway();
      await pumpApp(
        tester,
        overrides: <Override>[
          ..._fakes(gateway: gateway, profiles: FakeProfiles()),
          // The status page "Is LCM up?" opens asks this (its public call): a stand-in that answers at once.
          adminApiProvider.overrideWithValue(
            DemoAdminApi.as(DemoCaller.nobody, clock: () => DateTime(2026, 12, 17, 12)),
          ),
        ],
      );
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.padding = FakeViewPadding.zero;
      tester.view.viewPadding = FakeViewPadding.zero;
      await tester.pumpAndSettle();

      bool keyboardOn(String key) {
        final BuildContext? at = FocusManager.instance.primaryFocus?.context;
        if (at is! Element) return false;
        final Element target = tester.element(find.byKey(Key(key)));
        bool inside = identical(at, target);
        at.visitAncestorElements((Element e) {
          if (identical(e, target)) inside = true;
          return !inside;
        });
        return inside;
      }

      bool ringShows(String key) => find
          .descendant(of: find.byKey(Key(key)), matching: find.byType(CustomPaint), matchRoot: true)
          .evaluate()
          .map((Element e) => (e.widget as CustomPaint).foregroundPainter)
          .whereType<DeskFocusRing>()
          .any((DeskFocusRing ring) => ring.show);

      Future<void> tabTo(String key) async {
        for (int i = 0; i < 8 && !keyboardOn(key); i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
        }
        expect(keyboardOn(key), isTrue, reason: 'Tab reaches $key');
        expect(ringShows(key), isTrue, reason: 'the focus ring shows on $key');
      }

      await tabTo('login-submit');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tabTo('login-create');
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(gateway.calls, <String>['sign-in', 'sign-up']);
      await tabTo('login-status');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.matches.last.matchedLocation,
        RoutePaths.status,
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testOnPhone('an email LCM does not serve: the reason, who they are signed in as, and Sign out', (WidgetTester tester) async {
    final FakeGateway gateway = FakeGateway(remembered: sara);
    await pumpApp(
      tester,
      overrides: _fakes(
        gateway: gateway,
        profiles: FakeProfiles(refusal: 'LCM is not at your college yet. Right now it serves: Lander College for Men.'),
      ),
    );
    expect(find.text('LCM is not at your college yet. Right now it serves: Lander College for Men.'), findsOneWidget);
    expect(find.text('Signed in as sara@student.touro.edu'), findsOneWidget);
    await tester.tap(find.byKey(const Key('login-sign-out')));
    await tester.pumpAndSettle();
    expect(gateway.calls, <String>['sign-out']);
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
  });

  testOnPhone('a new student passes the four wizard screens once, then Home shows what others posted', (WidgetTester tester) async {
    final FakeProfiles profiles = FakeProfiles(onboarded: false);
    await pumpApp(
      tester,
      overrides: _fakes(
        gateway: FakeGateway(remembered: sara),
        profiles: profiles,
        listings: FakeListings(<Listing>[lamp()]),
      ),
    );
    // 1 of 4: the college matched from the school email.
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('college-matched')), matching: find.text(collegeName)), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-continue')));
    await tester.pumpAndSettle();

    // 2 of 4: the major. Continue without one says so.
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-continue')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('major-error')), findsOneWidget);
    await tester.tap(find.byKey(const Key('major-Biology')));
    await tester.tap(find.byKey(const Key('onboarding-continue')));
    await tester.pumpAndSettle();

    // 3 of 4: initials, and the honest line about photos.
    expect(find.text('STEP 3 OF 4'), findsOneWidget);
    expect(find.byKey(const Key('onboarding-photo-unavailable')), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-continue')));
    await tester.pumpAndSettle();

    // 4 of 4: alerts (the test is not a browser, so it cannot show any), the honest line, then Done.
    expect(find.text('STEP 4 OF 4'), findsOneWidget);
    expect(find.byKey(const Key('alerts-not-yet')), findsOneWidget);
    expect(profiles.onboarded, isFalse, reason: 'nothing is saved before Done');
    await tester.tap(find.byKey(const Key('onboarding-continue')));
    await tester.pumpAndSettle();

    expect(profiles.major, 'Biology');
    expect(containerOf(tester).read(serverSessionProvider).step, SignInStep.ready);
    expect(titlePill('Home'), findsOneWidget);
    expect(find.text('Desk lamp'), findsWidgets);
  });

  testOnPhone('a student who left the wizard at Major comes back to Major, not to the first screen', (WidgetTester tester) async {
    await pumpApp(
      tester,
      stored: <String, Object>{onboardingProgress: '{"tenant":"college-1","step":"major"}'},
      overrides: _fakes(gateway: FakeGateway(remembered: sara), profiles: FakeProfiles(onboarded: false)),
    );
    // And the answer kept from before is still there after landing on it.
    expect(containerOf(tester).read(onboardingDraftProvider).tenantId, collegeId);
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
  });

  testOnPhone('an onboarded student opens on Home; Services, Bookmarks and the bell\'s list are connected', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      overrides: _fakes(gateway: FakeGateway(remembered: sara), profiles: FakeProfiles()),
    );
    expect(containerOf(tester).read(currentAccountProvider)!.displayName, 'Sara Klein');
    expect(find.byKey(const Key('home-empty')), findsOneWidget, reason: 'nobody has posted yet, and Home says so');

    await tester.tap(tab('Services'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('services-not-connected')), findsNothing);
    expect(find.byKey(const Key('corkboard')), findsOneWidget, reason: 'the Service Hub, on the server\'s services');
    await tester.tap(tab('Looking For'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bounties-not-connected')), findsNothing);
    expect(find.byKey(const Key('bounty-board')), findsOneWidget, reason: 'the Bounty Board, on the server\'s requests');
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bookmarks-not-connected')), findsNothing);
    expect(find.byKey(const Key('saved-empty')), findsOneWidget, reason: 'the Items tab, with nothing bookmarked yet');

    await _open(tester, RoutePaths.notifications);
    expect(find.byKey(const Key('notifications-not-connected')), findsNothing);
    expect(find.byKey(const Key('notifications-empty')), findsOneWidget, reason: 'the server sent no notifications');
  });

  testOnPhone('both corkboard tabs are the server\'s: no "not connected" note on either, and nothing made up', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      overrides: _fakes(gateway: FakeGateway(remembered: sara), profiles: FakeProfiles()),
    );
    final ProviderContainer c = containerOf(tester);

    // Services: the Service Hub's own board, with no note, and no demo service on it (the server's hub is empty
    // here, so no card but the one that creates a service).
    await tester.tap(tab('Services'));
    await tester.pumpAndSettle();
    expect(titlePill('Service Hub'), findsOneWidget);
    expect(find.byKey(const Key('services-not-connected')), findsNothing);
    expect(find.byKey(const Key('corkboard')), findsOneWidget);
    expect(find.byKey(const Key('service-post-card')), findsOneWidget);
    expect(find.text('Not connected yet'), findsNothing);

    // Bounties: the Bounty Board's own board, with its chips and the card that posts a request, and the server's
    // board empty, so the one card on the cork says nothing is up yet. No note says it is not connected.
    await tester.tap(tab('Looking For'));
    await tester.pumpAndSettle();
    expect(titlePill('Bounty Board'), findsOneWidget);
    expect(find.byKey(const Key('bounties-not-connected')), findsNothing);
    expect(find.byType(EmptyCorkboard), findsNothing);
    expect(find.text('Not connected yet'), findsNothing);
    expect(find.byKey(const Key('bounty-chip-all')), findsOneWidget);
    expect(find.byKey(const Key('bounty-board')), findsOneWidget);
    expect(find.byKey(const Key('bounty-post')), findsOneWidget);
    expect(find.byKey(const Key('bounties-empty')), findsOneWidget);
    expect(find.text('Nothing on the board yet'), findsOneWidget);

    // And the demo's made-up services and requests were never even read: both boards are the server's.
    expect(c.exists(serviceStoreProvider), isFalse, reason: 'the demo services were read');
    expect(c.read(businessesRepositoryProvider), isA<FetchedBusinessesRepository>());
    expect(c.read(boardBusinessesProvider), isEmpty);
    expect(c.exists(bountyStoreProvider), isFalse, reason: 'the demo requests were read');
    expect(c.read(bountiesRepositoryProvider), isA<FetchedBountiesRepository>());
    expect(c.read(boardBountiesProvider), isEmpty);
  });

  testOnPhone('no page shows the empty cork: Notifications and Bookmarks are the real ones', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      overrides: _fakes(gateway: FakeGateway(remembered: sara), profiles: FakeProfiles()),
    );
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bookmarks-not-connected')), findsNothing);
    expect(find.byType(NotConnectedTab), findsNothing);
    expect(find.byKey(const Key('bookmarks-switch')), findsOneWidget, reason: 'the Items | Services switch');
    expect(find.byKey(const Key('saved-empty')), findsOneWidget);
    expect(find.text('Bookmarks are not connected yet'), findsNothing);
    expect(find.byType(EmptyCorkboard), findsNothing);
    expect(find.byType(PaperSheet), findsNothing);

    await _open(tester, RoutePaths.notifications);
    final Finder notifications = find.byKey(const Key('notifications-empty'));
    expect(tester.widget(notifications), isA<EmptyState>());
    expect(find.byType(EmptyCorkboard), findsNothing);
    expect(find.byType(PaperSheet), findsNothing);
  });

  testOnPhone('posting goes to the server once, even when the first try did not get through', (WidgetTester tester) async {
    final FakeListings listings = FakeListings();
    await pumpApp(
      tester,
      overrides: _fakes(gateway: FakeGateway(remembered: sara), profiles: FakeProfiles(), listings: listings),
    );
    final ProviderContainer c = containerOf(tester);
    const ListingDraft draft = ListingDraft(title: 'Calculus textbook', categorySlug: 'textbooks', priceText: '20');

    listings.nextCreate = const Failed(FailureReason.noConnection);
    expect(await c.read(listingWritesProvider).post(draft), isA<Failed>());
    final Outcome posted = await c.read(listingWritesProvider).post(draft);
    await tester.pumpAndSettle();

    expect((posted as Succeeded).id, '50');
    expect(listings.requestIds, hasLength(2));
    expect(listings.requestIds[1], listings.requestIds[0], reason: 'the retry carried the same request id');
    expect(c.read(listingByIdProvider('50'))!.title, 'Calculus textbook');
    expect(c.read(listingWritesProvider), isA<ServerListingWrites>());
    expect(offeredSaleFormats, contains(SaleFormat.auction));
  });

  testOnPhone('Message seller on a listing starts a real conversation about it', (WidgetTester tester) async {
    final FakeChat chat = FakeChat();
    await pumpApp(
      tester,
      overrides: _fakes(
        gateway: FakeGateway(remembered: sara),
        profiles: FakeProfiles(),
        listings: FakeListings(<Listing>[lamp()]),
        chat: chat,
      ),
    );
    await _open(tester, RoutePaths.listing('40'));
    expect(find.byKey(const Key('detail-save')), findsOneWidget, reason: 'bookmarks are connected');
    expect(find.byKey(const Key('detail-pickup')), findsNothing, reason: 'the server keeps no pickup spot');

    await tester.tap(find.byKey(const Key('detail-message')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Demo:'), findsNothing);
    await tester.enterText(find.byKey(const Key('message-box')), 'Is it still there?');
    await tester.pump(); // Send wakes up once there are words in the box
    await tester.tap(find.byKey(const Key('message-send')));
    await tester.pumpAndSettle();

    expect(chat.started.single.id, '40');
    expect(chat.started.single.kind, ChatSubjectKind.item);
    final Conversation mine = containerOf(tester).read(messagesStoreProvider).single;
    expect(mine.id, '7');
    expect(mine.peerName, 'covy');
    expect(mine.messages.single.status, MessageStatus.sent);
  });

  // Found 2026-12-17: "Message seller" with the connection off ("Not sent"), then again with the same words once it
  // was back: the chat held two bubbles, and Try again on the first sent the words a second time.
  testOnPhone('the same words sent again while a not-sent copy waits: that copy is sent, with its request id', (
    WidgetTester tester,
  ) async {
    final _FlakyChat chat = _FlakyChat();
    await pumpApp(
      tester,
      overrides: _fakes(
        gateway: FakeGateway(remembered: sara),
        profiles: FakeProfiles(),
        listings: FakeListings(<Listing>[lamp()]),
        chat: chat,
      ),
    );
    final ProviderContainer c = containerOf(tester);
    const ChatSubject subject =
        ChatSubject(kind: ChatSubjectKind.item, id: '40', title: 'Desk lamp', route: '/listing/40');
    MessagesWrites writes() => c.read(messagesWritesProvider);

    chat.failNext = true;
    SendAttempt sendIt() => writes().send(peerId: '31', peerName: 'covy', subject: subject, text: 'Is it still there?');
    final SendAttempt first = sendIt();
    expect(await first.outcome, isA<Failed>());
    await tester.pumpAndSettle();
    final SendAttempt again = sendIt();
    expect(again.messageId, first.messageId, reason: 'the waiting copy is the one sent');
    expect(await again.outcome, isA<Succeeded>());
    await tester.pumpAndSettle();

    expect(chat.requestIds, hasLength(2));
    expect(chat.requestIds[1], chat.requestIds[0], reason: 'the same request id: the server keeps one message');
    final List<Conversation> all = c.read(messagesStoreProvider);
    expect(all, hasLength(1));
    expect(all.single.messages.map((ChatMessage m) => m.text), <String>['Is it still there?']);
    expect(all.single.messages.single.status, MessageStatus.sent);
  });

  testOnPhone('an open conversation says Reconnecting when its stream drops, waits, and catches up', (WidgetTester tester) async {
    final FakeChat chat = FakeChat()
      ..saved['7'] = <ChatMessage>[ChatMessage(id: '1', senderId: '31', text: 'Is it still there?', at: noon)]
      ..list = <ChatSummary>[
        ChatSummary(
          id: '7',
          peerId: '31',
          peerName: 'covy',
          subject: const ChatSubject(kind: ChatSubjectKind.item, id: '40', title: 'Desk lamp', route: '/listing/40'),
          lastAt: noon,
          lastText: 'Is it still there?',
          lastSenderId: '31',
          unread: 1,
          pinned: false,
        ),
      ];
    await pumpApp(
      tester,
      overrides: _fakes(gateway: FakeGateway(remembered: sara), profiles: FakeProfiles(), chat: chat),
    );
    await _open(tester, RoutePaths.chat('7'));
    expect(find.text('Is it still there?'), findsOneWidget);
    expect(find.byKey(const Key('chat-reconnecting')), findsNothing);
    expect(chat.streams['7'], hasLength(1));

    // The connection drops, and covy writes while it is down.
    chat.streams['7']!.last.addError(StateError('socket closed'));
    chat.saved['7']!.add(ChatMessage(id: '2', senderId: '31', text: 'Hello?', at: noon));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('chat-reconnecting')), findsOneWidget);
    expect(chat.streams['7'], hasLength(1), reason: 'it waits before trying again, it does not hammer the server');
    expect(find.text('Hello?'), findsNothing);

    await tester.pump(reconnectWaits.first);
    await tester.pumpAndSettle();
    expect(chat.streams['7'], hasLength(2));
    expect(find.byKey(const Key('chat-reconnecting')), findsNothing);
    expect(find.text('Hello?'), findsOneWidget, reason: 'the message sent in the gap was fetched');

    // Sending from the page: the words appear, and are marked sent once the server took them.
    await tester.enterText(find.byKey(const Key('chat-box')), 'Yes, still here');
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pumpAndSettle();
    expect(find.text('Yes, still here'), findsOneWidget);
    expect(containerOf(tester).read(conversationProvider('7'))!.messages.last.status, MessageStatus.sent);
  });
}

/// The key the server build keeps sara's unfinished wizard under (her LCM id is 12).
const String onboardingProgress = 'lcm.auth.onboarding.12';

/// The server's chat, whose next first message fails to get through when [failNext] is set. It notes each request id.
class _FlakyChat extends FakeChat {
  bool failNext = false;
  final List<String> requestIds = <String>[];

  @override
  Future<SentAnswer> start({required ChatSubject subject, required String text, required String requestId}) async {
    requestIds.add(requestId);
    if (failNext) {
      failNext = false;
      return const SentAnswer(Failed(FailureReason.noConnection));
    }
    return super.start(subject: subject, text: text, requestId: requestId);
  }
}
