// The app in the SERVER build with one auction on the "server": covy's oak desk (listing 40, auction 7), and sara
// signed in. For the tests of an auction's page and its bid sheet (auction_bid_test, auction_live_test). Not tests.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/features/auth/data/ratings.dart';
import 'package:lcm/features/auth/data/seller_ratings.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/listings/data/auction_api.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';

import '../test/support/dashboard_driver.dart' show laptopWindow, useWindow;
import '../test/support/pump_app.dart';
import 'auction_fakes.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// When the desk's auction ends: ten minutes after the tests' noon.
final DateTime deskEnd = noon.add(const Duration(minutes: 10));

/// Auction 7 as a full copy has it: a $20 top bid after one bid, steps of $10, unless a test says otherwise.
Auction deskAuction({int bid = 20, int count = 1, DateTime? endsAt, int increase = 10}) => Auction(
      id: '7',
      currentBid: bid,
      bidCount: count,
      endsAt: endsAt ?? deskEnd,
      minIncrease: increase,
      floor: count == 0 ? bid : bid + increase,
    );

/// The same auction as a card's short row has it: no id, no minimum increase, no lowest bid.
Auction cardOf(Auction full) =>
    Auction(currentBid: full.currentBid, bidCount: full.bidCount, endsAt: full.endsAt, state: full.state);

/// Listing 40, the oak desk covy (student 31) posted, with [auction].
Listing oakDesk(Auction? auction, {String sellerId = '31', ListingStatus status = ListingStatus.available}) => Listing(
      id: '40',
      title: 'Oak desk',
      price: 20,
      categorySlug: 'other',
      condition: ListingCondition.good,
      description: 'Oak.',
      seller: Seller(id: sellerId, name: 'covy', major: '', verified: true),
      pickupSpot: '',
      postedAt: noon,
      photoCount: 0,
      tenantId: collegeId,
      auction: auction,
      status: status,
    );

/// The server's word on whether sara may rate a seller, for a test that is not about ratings: she is nobody's buyer.
class NoSellerRatings implements SellerRatingsApi {
  @override
  Future<SellerRatingAnswer> status(String listingId) async =>
      const SellerRatingNotLoaded(RatingsProblem('Not loaded.'));

  @override
  Future<Outcome> rate(String listingId, {required int stars, String? body}) async => const NotAllowed('No.');
}

/// The running app and its stand-ins, with a clock that moves as the test's pretend time does.
class AuctionApp {
  AuctionApp(this.tester, this.listings, this.auctions, {required this.laptop});

  final WidgetTester tester;
  final VeiledListings listings;
  final FakeAuctionApi auctions;

  /// True in a laptop window, false on the phone.
  final bool laptop;
  DateTime now = noon;

  ProviderContainer get c => containerOf(tester);

  /// The desk as the app holds it now.
  Listing? get desk => c.read(listingByIdProvider('40'));

  Auction get auction => desk!.auction!;

  /// Lets [time] pass, on the clock and on every timer.
  Future<void> pass(Duration time) async {
    now = now.add(time);
    await tester.pump(time);
    await tester.pump();
  }

  /// Opens the desk's page over Home, the way a tapped card does, and waits for what follows at once: the full read,
  /// and then the live link.
  Future<void> openDesk() async {
    unawaited(c.read(appRouterProvider).push(RoutePaths.listing('40')));
    await tester.pumpAndSettle();
  }

  /// Presses the page's bid button: the bid sheet opens.
  Future<void> openBidSheet() async {
    await tester.tap(find.byKey(const Key('detail-bid')));
    await tester.pumpAndSettle();
  }

  /// Presses the thing with [key] and waits for what it starts.
  Future<void> press(String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  /// The words of the Text with [key].
  String? words(String key) => tester.widget<Text>(find.byKey(Key(key))).data;

  /// The words on the button with [key] and whether it can be pressed: the phone's blue button, or the laptop's.
  ({String label, bool pressable}) button(String key) {
    final Widget found = tester.widget(find.byKey(Key(key)));
    return switch (found) {
      MainButton(:final String label, :final VoidCallback? onPressed) => (label: label, pressable: onPressed != null),
      DeskButton(:final String label, :final VoidCallback? onTap) => (label: label, pressable: onTap != null),
      _ => throw StateError('$key is not a button: $found'),
    };
  }
}

/// The app signed in as sara, on Home. [up] is the desk's auction in full on the "server"; Home's list holds a
/// card's short row of it. [onDetail] replaces what reading the desk in full answers (left out: the desk with [up]).
Future<AuctionApp> startAuctionApp(
  WidgetTester tester,
  Auction up, {
  bool laptop = false,
  String sellerId = '31',
  FutureOr<ListingAnswer> Function(String id)? onDetail,
}) async {
  final VeiledListings listings = VeiledListings(<Listing>[oakDesk(cardOf(up), sellerId: sellerId)])
    ..onDetail = onDetail ?? (String _) => ListingAnswer.found(oakDesk(up, sellerId: sellerId));
  final FakeAuctionApi auctions = FakeAuctionApi();
  final AuctionApp app = AuctionApp(tester, listings, auctions, laptop: laptop);
  await pumpApp(
    tester,
    clock: () => app.now,
    overrides: <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(listings),
      auctionApiProvider.overrideWithValue(auctions),
      sellerRatingsApiProvider.overrideWithValue(NoSellerRatings()),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
      servicesApiProvider.overrideWithValue(NoServices()),
      myBusinessApiProvider.overrideWithValue(NoBusiness()),
      bookmarksApiProvider.overrideWithValue(NoBookmarks()),
      lookingForApiProvider.overrideWithValue(NoLookingFor()),
    ],
  );
  if (laptop) await useWindow(tester, laptopWindow);
  return app;
}
