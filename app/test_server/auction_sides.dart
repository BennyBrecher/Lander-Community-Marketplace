// The app in the SERVER build for the tests of an auction's notices and of its seller's side (auction_notices_test,
// auction_seller_test): sara signed in, with a bell, a seller's sales and her own listings on the "server" as a test
// sets them. It builds on auction_app.dart (the desk, AuctionApp) and auction_fakes.dart. Not tests.
import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/backend/server_bookmarks.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/seller_ratings.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/bounties/data/server_bounties.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/server_services.dart';
import 'package:lcm/features/listings/data/auction_api.dart';
import 'package:lcm/features/listings/data/listing.dart';
import 'package:lcm/features/listings/data/listing_sales.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart' show laptopWindow, useWindow;
import '../test/support/pump_app.dart';
import 'auction_app.dart';
import 'auction_fakes.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// The bell on the "server": [rows] is every notification of sara's, newest first. A test adds to it and asks the
/// app to read the bell again.
class FakeBell implements NotificationsApi {
  FakeBell([List<api.NotificationView>? rows]) : rows = rows ?? <api.NotificationView>[];

  List<api.NotificationView> rows;

  /// The ids marked read, in order.
  final List<int> marked = <int>[];

  @override
  Future<NotificationsPage> page({String? cursor}) async => NotificationsPage.page(
        cursor == null ? List<api.NotificationView>.of(rows) : const <api.NotificationView>[],
        unread: rows.where((api.NotificationView v) => v.readAt == null).length,
      );

  @override
  Future<Outcome> markRead(int id) async {
    marked.add(id);
    rows = <api.NotificationView>[
      for (final api.NotificationView v in rows) v.id == id ? v.copyWith(readAt: noon.toUtc()) : v,
    ];
    return const Succeeded();
  }

  @override
  Future<Outcome> markAllRead() async => const Succeeded();

  @override
  Future<List<api.NotificationKind>?> kindsOff() async => const <api.NotificationKind>[];

  @override
  Future<Outcome> setSwitch(api.NotificationKind kind, {required bool on}) async => const Succeeded();
}

/// One notification about auction 7 (the oak desk's) as the server sends it: [kind], with the auction as sara may
/// see it now ([auction]; null: the server sent none).
api.NotificationView auctionRow(
  int id,
  api.NotificationKind kind, {
  api.AuctionView? auction,
  String? title = 'Oak desk',
  api.NotificationSubjectKind about = api.NotificationSubjectKind.auction,
}) =>
    api.NotificationView(
      id: id,
      kind: kind,
      subjectKind: about,
      subjectId: 7,
      subjectTitle: title,
      createdAt: noon.toUtc().subtract(Duration(minutes: 1000 - id)),
      auction: auction,
    );

/// Auction 7 as the bell carries it for its reader: of listing 40, $20 to start in steps of $10, at $45 after three
/// bids. Left alone it is closed with the result stored, and nothing of it is the reader's.
api.AuctionView bellView({
  api.AuctionStatus status = api.AuctionStatus.closed,
  int? bidCents = 4500,
  int bidCount = 3,
  bool mine = false,
  bool iBid = false,
  bool iWon = false,
  String? winner,
  int? chat,
}) =>
    api.AuctionView(
      id: 7,
      startingPriceCents: 2000,
      minIncrementCents: 1000,
      endsAt: deskEnd.toUtc(),
      status: status,
      currentBidCents: bidCents,
      minimumNextBidCents: (bidCents ?? 2000) + 1000,
      bidCount: bidCount,
      iAmLeading: false,
      listingId: 40,
      isMine: mine,
      iBid: iBid,
      iWon: iWon,
      closedAt: status == api.AuctionStatus.open ? null : deskEnd.toUtc(),
      winnerUsername: winner,
      conversationId: chat,
    );

/// The seller's side of a sale on the "server": a test sets who may be named and whether "It did not sell" is
/// allowed, and reads what was saved.
class FakeSales implements ListingSalesApi {
  /// What "who may I name" answers.
  SaleCandidatesAnswer candidatesAnswer = const SaleCandidatesAnswer(<SaleCandidate>[]);

  /// What the next save answers.
  Outcome saveAnswer = const Succeeded();

  /// The listing ids "who may I name" was asked for, in order.
  final List<String> asked = <String>[];

  /// Every sale said, in order.
  final List<({String listingId, SaleOutcome outcome, String? buyerId})> saved =
      <({String listingId, SaleOutcome outcome, String? buyerId})>[];

  @override
  Future<SaleCandidatesAnswer> candidates(String listingId) async {
    asked.add(listingId);
    return candidatesAnswer;
  }

  @override
  Future<ListingSaleAnswer> sale(String listingId) async =>
      ListingSaleAnswer(ListingSale(listingId: listingId, locked: false));

  @override
  Future<Outcome> setSale(String listingId, SaleOutcome outcome, {String? buyerId}) async {
    saved.add((listingId: listingId, outcome: outcome, buyerId: buyerId));
    return saveAnswer;
  }
}

/// Sara's listings on the "server", whose take-down a test can have refused.
class SellerListings extends VeiledListings {
  SellerListings([super.up]);

  /// Set to make a take-down answer this instead of taking the listing down.
  Outcome? delistAnswer;

  /// The listing ids a take-down was asked for, in order.
  final List<String> delisted = <String>[];

  @override
  Future<Outcome> delist(String id) async {
    delisted.add(id);
    final Outcome? refusal = delistAnswer;
    if (refusal != null) return refusal;
    posted.removeWhere((Listing l) => l.id == id);
    return super.delist(id);
  }
}

/// The app signed in as sara (student 12), on Home, with [listings] on the "server" and whichever other stand-ins a
/// test hands in; each one left out answers as a test that does not look at it wants. In a laptop window with
/// [laptop]. [stored] is what the browser kept from before.
Future<AuctionApp> startSidesApp(
  WidgetTester tester, {
  required VeiledListings listings,
  NotificationsApi? bell,
  ListingSalesApi? sales,
  SellerRatingsApi? ratings,
  FakeChat? chat,
  FakeProfiles? profiles,
  bool laptop = false,
  Map<String, Object> stored = const <String, Object>{},
}) async {
  final FakeAuctionApi auctions = FakeAuctionApi();
  final AuctionApp app = AuctionApp(tester, listings, auctions, laptop: laptop);
  await pumpApp(
    tester,
    clock: () => app.now,
    stored: stored,
    overrides: <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(profiles ?? FakeProfiles()),
      listingsApiProvider.overrideWithValue(listings),
      listingSalesApiProvider.overrideWithValue(sales ?? FakeSales()),
      auctionApiProvider.overrideWithValue(auctions),
      sellerRatingsApiProvider.overrideWithValue(ratings ?? NoSellerRatings()),
      chatApiProvider.overrideWithValue(chat ?? FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(bell ?? NoNotifications()),
      servicesApiProvider.overrideWithValue(NoServices()),
      myBusinessApiProvider.overrideWithValue(NoBusiness()),
      bookmarksApiProvider.overrideWithValue(NoBookmarks()),
      lookingForApiProvider.overrideWithValue(NoLookingFor()),
      // The Account page asks whether sara may open a dashboard; the demo build's stand-in says no, as the server
      // would.
      adminApiProvider.overrideWithValue(
        DemoAdminApi(
          clock: () => noon,
          caller: () => const DemoCaller(role: AccountRole.student, id: '12', username: 'sara_k'),
        ),
      ),
    ],
  );
  if (laptop) await useWindow(tester, laptopWindow);
  return app;
}

/// Opens the page at [address] over the one in front, the way a tap that leads there does.
Future<void> openPage(WidgetTester tester, String address) async {
  unawaited(containerOf(tester).read(appRouterProvider).push(address));
  await tester.pumpAndSettle();
}

/// The address of the page in front (what a browser's address bar shows).
String addressOf(WidgetTester tester) {
  final GoRouter router = containerOf(tester).read(appRouterProvider);
  return router.routeInformationParser.restoreRouteInformation(router.routerDelegate.currentConfiguration)!.uri
      .toString();
}

/// Leaves the page in front for the one under it. With no page under it (a tab), nothing happens.
Future<void> goBack(WidgetTester tester) async {
  final GoRouter router = containerOf(tester).read(appRouterProvider);
  if (router.canPop()) router.pop();
  await tester.pumpAndSettle();
}
