// The SERVER build's screens, driven end to end against fakes (fakes.dart): the sign-in card, the four-screen
// wizard, Home on fetched listings, the tabs that are not connected yet, posting, Message seller, and the
// conversation page when its live stream drops. Run with the command in README.md; a plain `flutter test` does not
// compile these as the server build, so they would not be testing it.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/corkboard/cork_pieces.dart';
import 'package:lcm/core/widgets/corkboard/empty_corkboard.dart';
import 'package:lcm/core/widgets/corkboard/paper_sheet.dart';
import 'package:lcm/core/widgets/empty_state.dart';
import 'package:lcm/core/widgets/not_connected.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/auth/presentation/onboarding/onboarding_draft.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_draft.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/messages/data/chat_message.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';
import 'package:lcm/features/messages/data/server_chat.dart';

import '../test/support/pump_app.dart';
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

  testOnPhone('an onboarded student opens on Home; the tabs that are not connected say so', (WidgetTester tester) async {
    await pumpApp(
      tester,
      overrides: _fakes(gateway: FakeGateway(remembered: sara), profiles: FakeProfiles()),
    );
    expect(containerOf(tester).read(currentAccountProvider)!.displayName, 'Sara Klein');
    expect(find.byKey(const Key('home-empty')), findsOneWidget, reason: 'nobody has posted yet, and Home says so');

    await tester.tap(tab('Services'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('services-not-connected')), findsOneWidget);
    await tester.tap(tab('Bounties'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bounties-not-connected')), findsOneWidget);
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bookmarks-not-connected')), findsOneWidget);

    await _open(tester, RoutePaths.notifications);
    expect(find.byKey(const Key('notifications-not-connected')), findsOneWidget);
  });

  testOnPhone('Services and Bounties keep their corkboard: bare cork and one honest note, nothing made up', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      overrides: _fakes(gateway: FakeGateway(remembered: sara), profiles: FakeProfiles()),
    );
    final ProviderContainer c = containerOf(tester);

    // What each of the two tabs must show: its own board, in its place between the header and the tab bar, with
    // ONE piece of paper on it, the note that names the board and says what is not connected.
    Future<void> expectBareBoard({
      required String tabName,
      required String pageTitle,
      required Key tabKey,
      required String board,
      required String what,
    }) async {
      await tester.tap(tab(tabName));
      await tester.pumpAndSettle();
      final Finder page = find.byKey(tabKey);
      expect(page, findsOneWidget);
      expect(tester.widget(page), isA<NotConnectedBoard>());
      expect(titlePill(pageTitle), findsOneWidget);
      Finder onPage(Finder what) => find.descendant(of: page, matching: what);

      expect(onPage(find.byType(EmptyState)), findsNothing, reason: 'the plain page is gone from $tabName');
      expect(onPage(find.byType(PaperSheet)), findsOneWidget, reason: 'one note, and nothing else pinned up');
      expect(onPage(find.text(board)), findsOneWidget);
      expect(onPage(find.text('Not connected yet')), findsOneWidget);
      expect(
        onPage(find.text('The server part for $what is still being built. Nothing here would be real yet, so nothing '
            'is pinned up.')),
        findsOneWidget,
      );

      // The board sits under the header and above the tab bar, and the note is wholly on its cork.
      final Rect boardRect = tester.getRect(onPage(find.byKey(const Key('corkboard-empty'))));
      final Rect note = tester.getRect(onPage(find.byKey(const Key('corkboard-empty-note'))));
      expect(boardRect.top, greaterThan(tester.getRect(find.byKey(const Key('title-pill'))).bottom));
      expect(boardRect.bottom, lessThan(tester.getRect(find.byKey(const Key('shell-tab-bar'))).top));
      expect(boardRect.left, CorkMetrics.boardSideInset);
      final Rect cork = boardRect.deflate(CorkMetrics.frame + CorkMetrics.corkPadding);
      expect(note.left >= cork.left && note.right <= cork.right, isTrue, reason: 'note $note, cork $cork');
      expect(note.top >= cork.top && note.bottom <= cork.bottom, isTrue, reason: 'note $note, cork $cork');
    }

    await expectBareBoard(
      tabName: 'Services',
      pageTitle: 'Service Hub',
      tabKey: const Key('services-not-connected'),
      board: 'THE SERVICES BOARD',
      what: 'student services',
    );
    // None of the demo Service Hub: no chips, no demo board, no card.
    expect(find.byKey(const Key('board-filter-strip')), findsNothing);
    expect(find.byKey(const Key('corkboard')), findsNothing);
    expect(find.byKey(const Key('business-featured')), findsNothing);

    await expectBareBoard(
      tabName: 'Bounties',
      pageTitle: 'Bounty Board',
      tabKey: const Key('bounties-not-connected'),
      board: 'THE BOUNTY BOARD',
      what: 'Looking For requests',
    );
    // None of the demo Bounty Board: no chips, no demo board, no button that posts a request.
    expect(find.byKey(const Key('bounty-chip-all')), findsNothing);
    expect(find.byKey(const Key('bounty-board')), findsNothing);
    expect(find.byKey(const Key('bounty-post')), findsNothing);

    // And the demo's made-up services and requests were never even read.
    expect(c.exists(serviceStoreProvider), isFalse, reason: 'the demo services were read');
    expect(c.exists(boardBusinessesProvider), isFalse);
    expect(c.exists(bountyStoreProvider), isFalse, reason: 'the demo requests were read');
    expect(c.exists(boardBountiesProvider), isFalse);
  });

  testOnPhone('the cork is only on those two tabs: Bookmarks and Notifications keep the plain page', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      overrides: _fakes(gateway: FakeGateway(remembered: sara), profiles: FakeProfiles()),
    );
    await tester.tap(tab('Bookmarks'));
    await tester.pumpAndSettle();
    final Finder bookmarks = find.byKey(const Key('bookmarks-not-connected'));
    expect(tester.widget(bookmarks), isA<NotConnectedTab>());
    expect(find.descendant(of: bookmarks, matching: find.byType(EmptyState)), findsOneWidget);
    expect(find.descendant(of: bookmarks, matching: find.text('Bookmarks are not connected yet')), findsOneWidget);
    expect(find.descendant(of: bookmarks, matching: find.byIcon(AppIcons.savedOff)), findsOneWidget);
    expect(find.byType(EmptyCorkboard), findsNothing);
    expect(find.byType(PaperSheet), findsNothing);

    await _open(tester, RoutePaths.notifications);
    final Finder notifications = find.byKey(const Key('notifications-not-connected'));
    expect(tester.widget(notifications), isA<NotConnectedPage>());
    expect(find.descendant(of: notifications, matching: find.byType(EmptyState)), findsOneWidget);
    expect(find.descendant(of: notifications, matching: find.byType(EmptyCorkboard)), findsNothing);
    expect(find.descendant(of: notifications, matching: find.byType(PaperSheet)), findsNothing);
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
    expect(await c.read(listingWritesProvider).bid('50', 25, seenTopBid: 20), isA<NotAllowed>());
    expect(offeredSaleFormats, isNot(contains(SaleFormat.auction)));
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
    expect(find.byKey(const Key('detail-save')), findsNothing, reason: 'bookmarks are not connected');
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
