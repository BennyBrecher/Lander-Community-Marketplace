// The dashboard's side of an auction, in the practice copy: what an auction's row offers and how it is laid out in a
// laptop's window, and the "Cancel auction…" sheet on a short phone with the keyboard up. (The same dashboard in the
// server build is in test_server/auction_dashboard_test.dart.)
//
// The words are drawn in Roboto (support/real_font.dart), so "cut" means what a reader would see.
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/people.dart';

import '../../support/dashboard_driver.dart';
import '../../support/developer_entry.dart';
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

/// The stand-in's one auction (Noise-cancelling headphones), and its unlisted listing with a price.
const String auctionRow = 'item-7';
const String unlistedRow = 'item-9';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The words drawn under [part] that end cut ("…").
List<String> cutIn(Finder part) => <String>[
      for (final Element e in find.descendant(of: part, matching: find.byType(RichText)).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines) (e.widget as RichText).text.toPlainText(),
    ];

/// The dashboards' stand-in, with the live site's longer name for the college.
class _LongCollege extends DemoAdminApi {
  _LongCollege()
      : super(
          clock: () => dashNow,
          caller: () => const DemoCaller(role: AccountRole.developer, id: demoDeveloperId, username: 'dev'),
        );

  static const String name = 'Lander College for Men';

  @override
  Future<AdminAnswer<AdminList<ListingRow>>> findListings({String? query, String? collegeId, bool? listed}) async =>
      AdminGot<AdminList<ListingRow>>(
        AdminList<ListingRow>(<ListingRow>[
          ListingRow(
            id: auctionRow,
            title: 'Noise-cancelling headphones',
            collegeId: '1',
            collegeName: name,
            sellerId: 's6',
            sellerUsername: 'naftali.stern',
            listed: true,
            sale: AdminSaleKind.auction,
            conversations: 4,
            createdAt: dashNow,
            auctionOpen: true,
            bidCount: 3,
          ),
        ], matching: 1),
      );
}

/// An unlisted auction offers no "Put back"; an unlisted listing with a price still does.
void expectNoWayBack(WidgetTester tester) {
  expect(chipWords(tester, 'dash-listing-status-$auctionRow'), 'Unlisted');
  expect(keyed('dash-listing-restore-$auctionRow'), findsNothing);
  expect(keyed('dash-listing-unlist-$auctionRow'), findsNothing);
  expect(keyed('dash-listing-cancel-auction-$auctionRow'), findsNothing);
  expect(keyed('dash-listing-delete-$auctionRow'), findsOneWidget);
  expect(keyed('dash-listing-restore-$unlistedRow'), findsOneWidget);
  expect(find.text('Put back', skipOffstage: false), findsOneWidget);
}

void main() {
  setUpAll(loadRealFontOnPhone);

  group('an auction off the board is not offered "Put back"', () {
    for (final (String who, bool staff) in <(String, bool)>[('canceled by staff', true), ('unlisted', false)]) {
      Future<void> takeOff(WidgetTester tester) async {
        final AdminProblem? problem = staff
            ? await demoApi(tester).cancelAuction(auctionRow, 'The seller asked for it')
            : await demoApi(tester).setListingListed(auctionRow, listed: false);
        expect(problem, isNull);
      }

      testOnPhone('$who, on the phone\'s card', (WidgetTester tester) async {
        await openDeveloperPhone(tester);
        await takeOff(tester);
        await openSection(tester, DashSection.listings);
        final Finder more = find.textContaining(RegExp(r'^Show \d+ more$'), skipOffstage: false);
        await scrollTo(tester, more);
        await tester.tap(more);
        await tester.pumpAndSettle();
        expectNoWayBack(tester);
      });

      testOnDesktop('$who, in the laptop\'s table', (WidgetTester tester) async {
        await openDeveloperDesktop(tester);
        await takeOff(tester);
        await go(tester, DeskSection.listings);
        expectNoWayBack(tester);
      });
    }
  });

  group('what the sheets promise', () {
    const String noWayBack =
        'An unlisted auction cannot be put back: its auction is over. The seller can post it again.';

    // Phone and laptop run the same sheets (ListingsCore), so one window covers both.
    testOnDesktop('an auction is never said to come back; a listing with a price keeps its 30 days', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.listings);

      // "Delete for good" names the gentler choice, and of an auction says that it is for good too.
      await click(tester, 'dash-listing-delete-$auctionRow');
      expect(find.textContaining('unlist it instead. $noWayBack'), findsOneWidget);
      expect(find.textContaining('can be put back'), findsNothing);
      await click(tester, 'dash-delete-listing-cancel');

      await click(tester, 'dash-listing-unlist-$auctionRow');
      expect(find.textContaining(noWayBack), findsOneWidget);
      expect(find.textContaining('can be put back'), findsNothing);
      await click(tester, 'dash-unlist-confirm');
      expect(find.textContaining('Its auction is over and cannot be put back.'), findsOneWidget);
      expect(find.textContaining('can be put back'), findsNothing);
      await toastGone(tester);

      await click(tester, 'dash-listing-unlist-item-1');
      expect(find.textContaining('It can be put back from here for 30 days.'), findsOneWidget);
      expect(find.textContaining(noWayBack), findsNothing);
      await click(tester, 'dash-unlist-cancel');
    });
  });

  group('the Listings table', () {
    Finder inTable(Finder what) => find.descendant(of: keyed('dash-listings'), matching: what);

    for (final Size window in const <Size>[Size(1024, 768), Size(1280, 800), laptopWindow]) {
      testOnDesktop('at ${window.width.round()} wide every college and every button is whole', (
        WidgetTester tester,
      ) async {
        await openDeveloperDesktop(tester, size: window);
        await go(tester, DeskSection.listings);
        expect(tester.takeException(), isNull);
        // Every college is read to its last letter ("Sample College (demo)" may take two lines), Lander's on one line.
        final Finder colleges = inTable(find.textContaining(RegExp(r'^(Lander College|Sample College \(demo\))$')));
        expect(colleges, findsNWidgets(13));
        for (final Element e in find.descendant(of: colleges, matching: find.byType(RichText)).evaluate()) {
          final RenderParagraph drawn = e.renderObject! as RenderParagraph;
          expect(drawn.didExceedMaxLines, isFalse);
          if (drawn.text.toPlainText() != 'Lander College') continue;
          expect(drawn.size.width + 0.5, greaterThanOrEqualTo(drawn.getMaxIntrinsicWidth(double.infinity)));
        }
        expect(cutIn(inTable(find.byType(DeskButton))), isEmpty);
        // Only the open auction's row grows for its third action, and by one button.
        final double plain = tester.getSize(keyed('dash-listing-item-1')).height;
        final double auction = tester.getSize(keyed('dash-listing-$auctionRow')).height;
        if (window == laptopWindow) {
          expect(auction, plain);
        } else {
          expect(auction, inInclusiveRange(plain, plain + AppDesk.rowControl + AppSpace.s8));
        }
      });
    }

    testOnDesktop('at 1024 wide a longer college name is read whole too, on two lines', (WidgetTester tester) async {
      await openDeveloperDesktop(
        tester,
        size: const Size(1024, 768),
        overrides: <Override>[adminApiProvider.overrideWithValue(_LongCollege())],
      );
      await go(tester, DeskSection.listings);
      final Finder college = find.text(_LongCollege.name);
      expect(college, findsOneWidget);
      expect(cutIn(college), isEmpty);
    });
  });

  group('the "Cancel auction" sheet on an iPhone SE with the keyboard up', () {
    // 375 by 667. The second is what Safari leaves: its address and the bar over the keyboard take room too.
    for (final (String name, double keyboard, GlassMode mode) in <(String, double, GlassMode)>[
      ('a keyboard of 300', 300, GlassMode.solid),
      ('Safari\'s bars over the keyboard', 361, GlassMode.solid),
      ('a keyboard of 300, on glass', 300, GlassMode.frosted),
    ]) {
      testOnPhone('$name: the box, its count and both buttons are whole, and can be pressed', (
        WidgetTester tester,
      ) async {
        await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow, mode: mode);
        tester.view.physicalSize = const Size(375, 667) * phonePixelRatio;
        tester.view.padding = const FakeViewPadding(top: 20 * phonePixelRatio);
        tester.view.viewPadding = tester.view.padding;
        await tester.pumpAndSettle();
        await openDeveloperEntry(tester);
        await openSection(tester, DashSection.listings);
        await tester.enterText(keyed('dash-listings-search'), 'headphones');
        await scrollAndTap(tester, 'dash-listings-search-go');
        await scrollAndTap(tester, 'dash-listing-cancel-auction-$auctionRow');

        Future<void> keyboardUp() async {
          tester.view.viewInsets = FakeViewPadding(bottom: keyboard * phonePixelRatio);
          await tester.pumpAndSettle();
        }

        await tester.tap(keyed('dash-cancel-auction-reason'));
        await keyboardUp();
        await tester.enterText(keyed('dash-cancel-auction-reason'), 'Seller asked us to cancel');
        await tester.pumpAndSettle();

        // What shows: the sheet's scrolling part under the 16 points its words fade out over, down to the keyboard.
        final Rect whole = tester.getRect(keyed('dash-sheet-fade'));
        final Rect area = Rect.fromLTRB(whole.left, whole.top + AppSpace.s16, whole.right, whole.bottom);
        final double floor = area.bottom < 667 - keyboard ? area.bottom : 667 - keyboard;
        for (final String key in <String>[
          'dash-cancel-auction-reason',
          'dash-cancel-auction-count',
          'dash-cancel-auction-confirm',
          'dash-cancel-auction-cancel',
        ]) {
          final Rect it = tester.getRect(keyed(key));
          expect(it.top, greaterThanOrEqualTo(area.top - 0.5), reason: key);
          expect(it.bottom, lessThanOrEqualTo(floor + 0.5), reason: key);
        }

        // "Keep it" closes the sheet and changes nothing; opened again, "Cancel auction" cancels.
        await tester.tap(keyed('dash-cancel-auction-cancel'));
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        expect(keyed('dash-cancel-auction-title'), findsNothing);
        await scrollAndTap(tester, 'dash-listing-cancel-auction-$auctionRow');
        await tester.tap(keyed('dash-cancel-auction-reason'));
        await keyboardUp();
        await tester.enterText(keyed('dash-cancel-auction-reason'), 'Seller asked us to cancel');
        await tester.pumpAndSettle();
        // The title is a scroll away.
        await tester.drag(keyed('dash-cancel-auction-count'), const Offset(0, 400));
        await tester.pumpAndSettle();
        expect(tester.getRect(keyed('dash-cancel-auction-title')).top, greaterThanOrEqualTo(area.top - 0.5));
        await tester.ensureVisible(keyed('dash-cancel-auction-confirm'));
        await tester.pumpAndSettle();
        await tester.tap(keyed('dash-cancel-auction-confirm'));
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        expect(find.textContaining('Canceled the auction'), findsOneWidget);
        await toastGone(tester);
      });
    }
  });
}
