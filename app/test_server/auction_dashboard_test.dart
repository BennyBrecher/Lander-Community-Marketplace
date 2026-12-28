// The dashboard's side of an auction, in the server build against the dashboards' in-memory stand-in: "Cancel
// auction…" on the developer's Listings page (on the phone's card and in the laptop's table, which draws its own
// actions), and what Close account says now that it cancels a seller's open auctions. Run with the command in
// README.md; a plain `flutter test` does not compile these as the server build.
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/backend.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/data/serverpod_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/server_session.dart';
import 'package:lcm/features/listings/data/server_listings.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/messages/data/server_chat.dart';
import 'package:lcm/features/notifications/data/server_notifications.dart';
import 'package:lcm_client/lcm_client.dart' as api;

import '../test/support/dashboard_driver.dart';
import '../test/support/pump_app.dart';
import '../test/support/real_font.dart';
import 'connected_fakes.dart';
import 'fakes.dart';

/// The stand-in's one auction (Noise-cancelling headphones, sold by s6), and a listing with a price.
const String auctionRow = 'item-7';
const String auctionTitle = 'Noise-cancelling headphones';
const String plainRow = 'item-1';
const String cancelKey = 'dash-listing-cancel-auction-$auctionRow';

/// The dashboards' server, noting each reason it was sent, and refusing a cancel while [refusal] is set.
class AuctionDesk extends DemoAdminApi {
  AuctionDesk()
      : super(
          clock: () => noon,
          caller: () => const DemoCaller(role: AccountRole.developer, id: '12', username: 'sara_k'),
        );

  AdminProblem? refusal;
  final List<(String, String)> canceled = <(String, String)>[];

  /// Whether each cancel said that its seller reads the reason (addendum A5.2).
  final List<bool> sellerReads = <bool>[];

  @override
  Future<AdminProblem?> cancelAuction(String listingId, String reason, {required bool sellerReadsReason}) async {
    canceled.add((listingId, reason));
    sellerReads.add(sellerReadsReason);
    return refusal ?? await super.cancelAuction(listingId, reason, sellerReadsReason: sellerReadsReason);
  }
}

/// Opens the developer dashboard on the phone, or in a laptop's window of [laptop].
Future<AuctionDesk> openDashboard(WidgetTester tester, {Size? laptop}) async {
  final AuctionDesk admin = AuctionDesk();
  await pumpApp(
    tester,
    overrides: <Override>[
      signInGatewayProvider.overrideWithValue(FakeGateway(remembered: sara)),
      profileServiceProvider.overrideWithValue(FakeProfiles()),
      listingsApiProvider.overrideWithValue(FakeListings()),
      chatApiProvider.overrideWithValue(FakeChat()),
      mealsApiProvider.overrideWithValue(NoMeals()),
      notificationsApiProvider.overrideWithValue(NoNotifications()),
      adminApiProvider.overrideWithValue(admin),
    ],
  );
  if (laptop != null) await useWindow(tester, laptop);
  containerOf(tester).read(appRouterProvider).go(RoutePaths.dev);
  await tester.pumpAndSettle();
  return admin;
}

Future<void> openListings(WidgetTester tester, {required bool laptop}) => laptop
    ? tapKey(tester, 'dash-nav-${DeskSection.listings.name}')
    : openSection(tester, DashSection.listings);

/// Opens the sheet (on the laptop, the dialog) from the auction's row.
Future<void> openCancel(WidgetTester tester, {required bool laptop}) =>
    laptop ? click(tester, cancelKey) : scrollAndTap(tester, cancelKey);

bool confirmIsOn(WidgetTester tester, {required bool laptop}) => laptop
    ? tester.widget<DeskButton>(find.byKey(const Key('dash-cancel-auction-confirm'))).onTap != null
    : mainButtonIsOn(tester, 'dash-cancel-auction-confirm');

/// Fails when any words under [part] are cut off.
void expectNoWordCut(WidgetTester tester, Finder part) {
  final Finder words = find.descendant(of: part, matching: find.byType(RichText));
  expect(words, findsWidgets);
  for (final Element e in words.evaluate()) {
    final RenderParagraph drawn = e.renderObject! as RenderParagraph;
    expect(
      drawn.size.width + 0.5 >= drawn.getMaxIntrinsicWidth(double.infinity),
      isTrue,
      reason: '"${drawn.text.toPlainText()}" is cut off',
    );
  }
}

/// V20, on the phone or in a laptop's window.
Future<void> cancelsAnAuction(WidgetTester tester, {required bool laptop}) async {
  final AuctionDesk admin = await openDashboard(tester, laptop: laptop ? laptopWindow : null);
  await openListings(tester, laptop: laptop);
  // Only the row of an open auction offers it.
  final Finder offered = find.textContaining('Cancel auction', skipOffstage: false);
  expect(find.byKey(const Key('dash-listing-$plainRow'), skipOffstage: false), findsOneWidget);
  expect(find.byKey(const Key('dash-listing-cancel-auction-$plainRow'), skipOffstage: false), findsNothing);
  expect(find.byKey(const Key(cancelKey), skipOffstage: false), findsOneWidget);
  expect(offered, findsOneWidget, reason: 'one open auction, one button');

  await openCancel(tester, laptop: laptop);
  expect(find.text('Cancel the auction "$auctionTitle"?'), findsOneWidget);
  expect(
    find.text('Every student who bid is told it was canceled, and so is the seller. It cannot be opened again.'),
    findsOneWidget,
  );
  expect(find.text('The seller reads this reason. Bidders are not shown it.'), findsOneWidget);

  // The button waits for a reason of 3 to 300 characters, measured with its spaces tidied.
  const String box = 'dash-cancel-auction-reason';
  expect(textOf(tester, 'dash-cancel-auction-count'), '0 of 300');
  expect(confirmIsOn(tester, laptop: laptop), isFalse);
  await typeIn(tester, box, '  ab   ');
  expect(textOf(tester, 'dash-cancel-auction-count'), '2 of 300');
  expect(confirmIsOn(tester, laptop: laptop), isFalse);
  await typeIn(tester, box, 'a' * 301);
  expect(textOf(tester, 'dash-cancel-auction-count'), '301 of 300');
  expect(confirmIsOn(tester, laptop: laptop), isFalse);
  await typeIn(tester, box, 'a' * 300);
  expect(confirmIsOn(tester, laptop: laptop), isTrue);
  await typeIn(tester, box, 'abc');
  expect(confirmIsOn(tester, laptop: laptop), isTrue);
  expect(admin.canceled, isEmpty);

  // A refusal lands under the box, and the sheet stays.
  const String didNotGoThrough = 'This auction has just ended. Try again in a moment.';
  admin.refusal = const AdminProblem(AdminProblemKind.failed, didNotGoThrough);
  await typeIn(tester, box, 'The seller  asked for it');
  await tapInSheet(tester, 'dash-cancel-auction-confirm');
  expect(admin.canceled, <(String, String)>[(auctionRow, 'The seller asked for it')]);
  expect(admin.sellerReads, <bool>[true], reason: 'the sheet said the seller reads it, so the server is told so');
  expect(find.text(didNotGoThrough), findsOneWidget);
  expect(
    tester.getTopLeft(find.text(didNotGoThrough)).dy,
    greaterThanOrEqualTo(tester.getBottomLeft(find.byKey(const Key(box))).dy),
    reason: 'under the box',
  );
  expect(typedIn(tester, box), 'The seller  asked for it', reason: 'what was typed is kept');
  expect(confirmIsOn(tester, laptop: laptop), isTrue, reason: 'it can be tried again');

  // Accepted: the toast, and the row no longer offers it.
  admin.refusal = null;
  await tapInSheet(tester, 'dash-cancel-auction-confirm');
  expect(find.text('Cancel the auction "$auctionTitle"?'), findsNothing);
  expect(find.text('Canceled the auction "$auctionTitle". Its bidders were told.'), findsOneWidget);
  expect(admin.canceled, hasLength(2));
  await toastGone(tester);
  expect(find.byKey(const Key('dash-listing-$auctionRow'), skipOffstage: false), findsOneWidget);
  expect(find.byKey(const Key(cancelKey), skipOffstage: false), findsNothing);
  // It is off the board for good: its state says so, and "Put back", which LCM would refuse, is not offered.
  expect(chipWords(tester, 'dash-listing-status-$auctionRow'), 'Unlisted');
  expect(find.byKey(const Key('dash-listing-restore-$auctionRow'), skipOffstage: false), findsNothing);
  expect(find.byKey(const Key('dash-listing-delete-$auctionRow'), skipOffstage: false), findsOneWidget);
}

/// V21, on the phone or in a laptop's window.
Future<void> closesAnAccount(WidgetTester tester, {required bool laptop}) async {
  final AuctionDesk admin = await openDashboard(tester, laptop: laptop ? laptopWindow : null);
  await (laptop
      ? tapKey(tester, 'dash-nav-${DeskSection.students.name}')
      : openSection(tester, DashSection.students));
  // The seller of the open auction.
  await tester.enterText(find.byKey(const Key('dash-students-search')), 'naftali');
  await (laptop ? tapKey(tester, 'dash-students-search-go') : scrollAndTap(tester, 'dash-students-search-go'));
  await (laptop ? click(tester, 'dash-student-close-s6') : scrollAndTap(tester, 'dash-student-close-s6'));
  for (final String line in <String>[
    'They can no longer use LCM, and they are signed out everywhere.',
    'Their open auctions are canceled and the bidders are told. A canceled auction does not come back when the '
        'account is reopened.',
    'Nothing else of theirs is removed: their other listings and their chats are kept, and the account can be '
        'reopened from here at any time.',
  ]) {
    expect(find.text(line), findsOneWidget);
  }
  await tapInSheet(tester, 'dash-close-confirm');
  expect(find.text('Closed the account of naftali.stern.'), findsOneWidget);
  expect(find.textContaining('Nothing was removed'), findsNothing);
  await toastGone(tester);

  // And it is so: the auction is off the board, with the server's reason in the log. Reopening does not undo it.
  Future<ListingRow> row() async =>
      (await admin.findListings(query: auctionTitle)).valueOrNull!.rows.single;
  expect((await row()).auctionOpen, isFalse);
  expect((await row()).listed, isFalse);
  expect(await admin.setStudentClosed('s6', closed: false), isNull);
  expect((await row()).listed, isFalse);
  expect((await admin.setListingListed(auctionRow, listed: true))?.kind, AdminProblemKind.notAllowed);

  // The Delete sheet no longer promises that closing removes nothing at all.
  await (laptop ? click(tester, 'dash-student-delete-s6') : scrollAndTap(tester, 'dash-student-delete-s6'));
  expect(
    find.text('To only stop them using LCM, close the account instead: that removes nothing, but it cancels their '
        'open auctions.'),
    findsOneWidget,
  );
}

void main() {
  setUpAll(loadRealFontOnPhone);

  test('these tests are compiled as the server build (see README.md for the command)', () {
    expect(usesServer, isTrue, reason: 'run with --dart-define=LCM_BACKEND=server');
  });

  group('V20: Cancel auction', () {
    test('a row is an open auction when the server says its status is open', () {
      ListingRow row(api.AuctionStatus? status, {int? bids}) => listingFromApi(
            api.AdminListingRow(
              id: 9,
              title: 'Oak desk',
              collegeId: 1,
              collegeName: collegeName,
              sellerId: 42,
              sellerUsername: 'covy',
              status: api.ListingStatus.available,
              saleFormat: status == null ? api.SaleFormat.fixed : api.SaleFormat.auction,
              conversations: 0,
              createdAt: noon,
              auctionStatus: status,
              bidCount: bids,
            ),
          );
      expect(row(api.AuctionStatus.open, bids: 4).auctionOpen, isTrue);
      expect(row(api.AuctionStatus.open, bids: 4).bidCount, 4);
      expect(row(api.AuctionStatus.closed).auctionOpen, isFalse);
      expect(row(api.AuctionStatus.canceled).auctionOpen, isFalse);
      expect(row(null).auctionOpen, isFalse);
    });

    testOnPhone('on the phone: only an open auction offers it, the reason has 3 to 300 characters, and a refusal '
        'shows under the box', (WidgetTester tester) => cancelsAnAuction(tester, laptop: false));

    testOnDesktop("in a laptop's window, whose table draws its own actions: the same", (
      WidgetTester tester,
    ) => cancelsAnAuction(tester, laptop: true));

    for (final double width in <double>[AppDesk.from, laptopWindow.width]) {
      testOnDesktop('in a window $width wide both buttons and the delete icon fit in the Actions column, no word cut '
          'off', (WidgetTester tester) async {
        await openDashboard(tester, laptop: Size(width, laptopWindow.height));
        await openListings(tester, laptop: true);
        final Finder button = find.byKey(const Key(cancelKey));
        expectNoWordCut(tester, button);
        expectNoWordCut(tester, find.byKey(const Key('dash-listing-unlist-$auctionRow')));
        final Rect unlist = tester.getRect(find.byKey(const Key('dash-listing-unlist-$auctionRow')));
        final Rect cancel = tester.getRect(button);
        final Rect delete = tester.getRect(find.byKey(const Key('dash-listing-delete-$auctionRow')));
        final Rect row = tester.getRect(find.byKey(const Key('dash-listing-$auctionRow')));
        expect(unlist.right, lessThan(delete.left));
        expect(delete.right, lessThanOrEqualTo(row.right));
        if (width == AppDesk.from) {
          // No room for the three side by side: "Cancel auction…" is under the other two, inside its row.
          expect(cancel.top, greaterThanOrEqualTo(unlist.bottom));
          expect(cancel.top, greaterThanOrEqualTo(delete.bottom));
          expect(cancel.right, closeTo(delete.right, 0.5));
          expect(cancel.bottom, lessThan(row.bottom));
        } else {
          expect(unlist.right, lessThanOrEqualTo(cancel.left));
          expect(cancel.right, lessThan(delete.left));
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('V21: Close account says what it does to open auctions', () {
    testOnPhone('on the phone', (WidgetTester tester) => closesAnAccount(tester, laptop: false));
    testOnDesktop("in a laptop's window", (WidgetTester tester) => closesAnAccount(tester, laptop: true));
  });
}
