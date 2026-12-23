// The ask to rate a seller in the SERVER build: the notice "<listing> was sold to you. How did it go?" opens the chat
// about the listing at "/chats/<id>?rateSeller=<listing>", and that address opens the rating sheet (browser run of
// 2026-12-17: for a buyer who had rated that seller before, for another sale, only the banner showed). The address
// opens the sheet once per opening of the page, as a service's "?rate=1" does.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/seller_ratings.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/auth/presentation/rate_seller_sheet.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';

import '../test/support/dashboard_driver.dart';
import '../test/support/pump_app.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// The buyer's side of the seller ratings: covy sold listing 40 to sara, and sara may rate him; [mine] is her
/// earlier rating of him, from another sale.
class _SellerRatings implements SellerRatingsApi {
  _SellerRatings({this.mine});

  final MyRatingOfSeller? mine;
  int asked = 0;

  @override
  Future<SellerRatingAnswer> status(String listingId) async {
    asked += 1;
    return SellerRatingLoaded(
      SellerRatingStatus(listingId: listingId, sellerId: '31', sellerName: 'covy', mayRate: true, mine: mine),
    );
  }

  @override
  Future<Outcome> rate(String listingId, {required int stars, String? body}) async => const Succeeded();
}

/// sara's chat with covy about listing 40; with [viaRequest], her chat with him through her Looking For request 9
/// instead, in which covy sold her listing 40 (the server names it: ChatSubject.saleListingId), or, with [sold]
/// false, in which he sold her nothing.
FakeChat _chat({bool viaRequest = false, bool sold = true}) => FakeChat()
  ..list = <ChatSummary>[
    ChatSummary(
      id: '500',
      peerId: '31',
      peerName: 'covy',
      subject: viaRequest
          ? ChatSubject(
              kind: ChatSubjectKind.lookingFor,
              id: '9',
              title: 'Desk lamp',
              route: '/bounty/9',
              ownerId: '12',
              saleListingId: sold ? '40' : null,
            )
          : const ChatSubject(
              kind: ChatSubjectKind.item,
              id: '40',
              title: 'Desk lamp',
              route: '/listing/40',
              ownerId: '31',
            ),
      lastAt: noon,
      lastText: 'Still have it?',
      lastSenderId: '12',
      unread: 0,
      pinned: false,
    ),
  ];

Future<void> _open(
  WidgetTester tester,
  _SellerRatings ratings, {
  Size? window,
  bool chatFirst = false,
  bool viaRequest = false,
}) async {
  await pumpApp(
    tester,
    now: noon,
    overrides: [
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(FakeListings()),
      chatApiProvider.overrideWithValue(_chat(viaRequest: viaRequest)),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
      sellerRatingsApiProvider.overrideWithValue(ratings),
    ],
  );
  if (window != null) await useWindow(tester, window);
  if (chatFirst) {
    // The buyer was in this very chat already (its banner said "Your rating of covy: 4 stars").
    await openAddress(tester, RoutePaths.chat('500'));
    expect(find.byKey(const Key('chat-seller-rating')), findsOneWidget);
  }
  await openAddress(tester, RoutePaths.chatRateSeller('500', '40'));
}

void main() {
  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  for (final Size? window in <Size?>[null, const Size(1280, 800)]) {
    final String where = window == null ? 'on a phone' : 'in a laptop window';

    testOnPhone('$where: with no earlier rating the address opens "Rate covy"', (WidgetTester tester) async {
      await _open(tester, _SellerRatings(), window: window);
      expect(find.byType(RateSellerSheet), findsOneWidget);
      expect(find.text('Rate covy'), findsOneWidget);
    });

    testOnPhone('$where: with an earlier rating of covy the address opens "Change your rating of covy"',
        (WidgetTester tester) async {
      await _open(tester, _SellerRatings(mine: const MyRatingOfSeller(stars: 4)), window: window);
      expect(find.byType(RateSellerSheet), findsOneWidget);
      expect(find.text('Change your rating of covy'), findsOneWidget);
    });

    testOnPhone('$where: the address opens the sheet even when the buyer was already in that chat',
        (WidgetTester tester) async {
      await _open(tester, _SellerRatings(mine: const MyRatingOfSeller(stars: 4)), window: window, chatFirst: true);
      expect(find.byType(RateSellerSheet), findsOneWidget);
      expect(find.text('Change your rating of covy'), findsOneWidget);
    });

    // Found on the real local stack, 2026-12-20: a buyer met through their own Looking For request had no way to
    // rate the seller; the notice opened the gone listing, and the request chat offered nothing.
    testOnPhone('$where: a chat through the buyer\'s request, where the seller sold them the listing, opens the sheet',
        (WidgetTester tester) async {
      await _open(tester, _SellerRatings(), window: window, viaRequest: true);
      expect(find.byType(RateSellerSheet), findsOneWidget);
      expect(find.text('Rate covy'), findsOneWidget);
    });
  }

  testOnPhone('a request chat offers the rating only when the seller sold the reader something through it',
      (WidgetTester tester) async {
    final _SellerRatings ratings = _SellerRatings();
    await pumpApp(
      tester,
      now: noon,
      overrides: [
        signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
        profileServiceProvider.overrideWithValue(FakeProfiles()),
        listingsApiProvider.overrideWithValue(FakeListings()),
        chatApiProvider.overrideWithValue(_chat(viaRequest: true, sold: false)),
        mealsApiProvider.overrideWithValue(NoMeals()),
        notificationsApiProvider.overrideWithValue(NoNotifications()),
        sellerRatingsApiProvider.overrideWithValue(ratings),
      ],
    );
    await openAddress(tester, RoutePaths.chat('500'));
    expect(find.byKey(const Key('chat-seller-rating')), findsNothing);
    expect(ratings.asked, 0);
  });

  testOnPhone('a request chat in which the seller sold the reader a listing shows the buyer\'s banner',
      (WidgetTester tester) async {
    final _SellerRatings ratings = _SellerRatings();
    await pumpApp(
      tester,
      now: noon,
      overrides: [
        signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
        profileServiceProvider.overrideWithValue(FakeProfiles()),
        listingsApiProvider.overrideWithValue(FakeListings()),
        chatApiProvider.overrideWithValue(_chat(viaRequest: true)),
        mealsApiProvider.overrideWithValue(NoMeals()),
        notificationsApiProvider.overrideWithValue(NoNotifications()),
        sellerRatingsApiProvider.overrideWithValue(ratings),
      ],
    );
    await openAddress(tester, RoutePaths.chat('500'));
    expect(find.byKey(const Key('chat-seller-rating')), findsOneWidget);
    expect(find.byType(RateSellerSheet), findsNothing);
  });
}
