// The students' laptop frame after the last review (2026-12-15). Each test here reproduces one of the reviewer's
// findings, by its number, with the real font at 1024, 1280 and 1440 wide, and failed before the fix:
//
//   1  each page always has its own rail colours, whatever was open before it;
//   2  a request's row keeps its buttons where they are when a claim arrives: Settle is in its place, greyed;
//   5  the new-message card rests above a page's bar pinned at its foot, not on its words;
//   6  the listing form's preview shows the sale format: an auction's tag and its starting bid, as it changes;
//   7  the owner's side sheet of their own request: Edit and Take down, and a way to each claimer's chat;
//   8  a chip or a segment is as wide chosen as not;
//   9  small: the board's masthead says Click, a toast stands out on the board and keeps clear of a side sheet, the
//      Claim dialog's box has the keyboard, an unlisted service's notice is smaller than its name;
//   3  search results: at most three services, whole, with Show all, the listings in view; one card width;
//   4  one left edge for the bar's title and the content under it, on every page; the actions end where it ends;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/router/student_frame.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lcm/core/demo/demo_simulation.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/corkboard/board_desk.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/student_desk.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/businesses/presentation/business_flyer.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/listings/presentation/listing_card.dart';
import 'package:lcm/core/widgets/fade_mask.dart';
import 'package:lcm/features/bounties/presentation/bounty_board_screen.dart';
import 'package:lcm/features/listings/data/listing_filters.dart';
import 'package:lcm/features/auth/data/demo_sales.dart';
import 'package:lcm/features/settings/data/notification_settings.dart';
import 'package:lcm/features/messages/presentation/conversation_screen.dart';
import 'package:lcm/features/notifications/data/notifications_repository.dart';
import 'package:lcm/core/widgets/toast.dart';
import 'package:lcm/features/bounties/data/bounties_providers.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/features/bounties/data/simulated_claims.dart';

import '../support/dashboard_driver.dart';
import '../support/pump_app.dart';
import '../support/real_font.dart';

/// The laptop widths every test runs at.
const List<double> widths = <double>[1024, 1280, 1440];

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The rail of the page in front.
Finder rail() => find.byKey(const Key('student-rail'));

GoRouter routerOf(WidgetTester tester) => containerOf(tester).read(appRouterProvider);

/// Whether the rail in front is in the board's colours (1) or white (0).
double railBoard(WidgetTester tester) => tester.widget<StudentRail>(rail().last).boardAmount;

/// Signs in as the demo student (or [accountId]) in a window [width] by [height] and lands on Home.
Future<void> openStudent(WidgetTester tester, double width, {double height = 900, String? accountId}) async {
  await pumpApp(tester, signedIn: true, sessionId: accountId);
  await useWindow(tester, Size(width, height));
}

/// Goes to [address] as a pasted link or a reload would: that page alone.
Future<void> landOn(WidgetTester tester, String address) async {
  routerOf(tester).go(address);
  await tester.pumpAndSettle();
}

/// Taps [key] on the page in front (a page that lies over another leaves that one's rail drawn under it).
Future<void> tapKeyed(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)).last);
  await tester.pumpAndSettle();
}

/// The part after [prefix] of the first key on screen that starts with it ("account-service-open-b03" gives "b03").
String firstIdWith(String prefix) {
  for (final Element e in find.byWidgetPredicate((Widget w) {
    final Key? k = w.key;
    return k is ValueKey<String> && k.value.startsWith(prefix);
  }, skipOffstage: false).evaluate()) {
    return (e.widget.key! as ValueKey<String>).value.substring(prefix.length);
  }
  throw StateError('nothing keyed $prefix…');
}

/// The left and right edges of what the page in front DRAWS in its scrolling area, on screen (words, pictures,
/// filled boxes), not of the boxes that merely hold them.
({double left, double right}) drawnEdges(WidgetTester tester) {
  final Finder scroll =
      find.descendant(of: find.byType(StudentDeskPage).last, matching: find.byType(CustomScrollView)).first;
  final RenderBox view = tester.renderObject(scroll) as RenderBox;
  final Rect seen = MatrixUtils.transformRect(view.getTransformTo(null), Offset.zero & view.size);
  double left = double.infinity;
  double right = double.negativeInfinity;
  void visit(RenderObject o) {
    if (o is RenderBox && o.hasSize && o.attached && o.size.width > 0 && o.size.height > 0) {
      final String kind = o.runtimeType.toString();
      final bool drawn = o is RenderParagraph ||
          o is RenderDecoratedBox ||
          o is RenderImage ||
          o is RenderEditable ||
          kind.contains('ColoredBox') ||
          kind.contains('PhysicalShape');
      if (drawn) {
        final Rect r = MatrixUtils.transformRect(o.getTransformTo(null), Offset.zero & o.size);
        if (r.bottom > seen.top && r.top < seen.bottom && r.left < seen.right && r.right > seen.left) {
          if (r.left < left) left = r.left;
          if (r.right > right) right = r.right;
        }
      }
    }
    o.visitChildren(visit);
  }

  visit(view);
  return (left: left, right: right);
}

/// A request of the demo student's, claimed by a simulated student (as the made-up claim does eight seconds after
/// posting). Its id.
String postClaimedRequest(WidgetTester tester) {
  final ProviderContainer c = containerOf(tester);
  c.read(simulatedStudentsProvider.notifier).set(on: false);
  final Outcome posted = c.read(bountyWritesProvider).post(
        const BountyDraft(
          title: 'Someone to hem a suit',
          kind: BountyKind.service, categoryId: 'other-service',
          details: 'Two inches.',
          budget: '15',
        ),
      );
  final String id = (posted as Succeeded).id!;
  final Bounty request = c.read(bountyByIdProvider(id))!;
  expect(c.read(bountyWritesProvider).claimAsSimulated(id, SimulatedClaims.helperFor(request)!), isTrue);
  return id;
}

void main() {
  setUpAll(loadRealFont);

  group('1 each page has its own rail colours, whatever was open before it', () {
    for (final double width in widths) {
      testOnDesktop('at $width', (WidgetTester tester) async {
        // The demo student who runs services, so My services has rows.
        await openStudent(tester, width, accountId: demoOwnerId);
        // From either board, the rail's own pages are white pages: Account, Settings, Notifications.
        for (final String board in <String>['tab-bounties', 'tab-services']) {
          for (final String foot in <String>['shell-account', 'shell-settings', 'shell-notifications']) {
            await tapKeyed(tester, board);
            expect(railBoard(tester), 1, reason: board);
            await tapKeyed(tester, foot);
            expect(railBoard(tester), 0, reason: '$foot over $board');
          }
        }
        // Account over the Service Hub, then a service of My services: the service lies over Account, so white.
        await tapKeyed(tester, 'tab-services');
        await tapKeyed(tester, 'shell-account');
        final String service = firstIdWith('account-service-open-');
        await click(tester, 'account-service-open-$service');
        expect(find.byKey(const Key('student-rail')), findsWidgets);
        expect(railBoard(tester), 0, reason: 'a service opened over Account');
        // A service from the Service Hub is on the board, and the form opened from it is a white page.
        await tapKeyed(tester, 'tab-services');
        await openAddress(tester, RoutePaths.service(service));
        expect(railBoard(tester), 1);
        await openAddress(tester, RoutePaths.editService(service));
        expect(railBoard(tester), 0);
        // A Looking For post from the board is the board's; from Account it is white.
        await tapKeyed(tester, 'tab-bounties');
        await openAddress(tester, RoutePaths.bounty('lf-1'));
        expect(railBoard(tester), 1);
        await tapKeyed(tester, 'shell-account');
        await openAddress(tester, RoutePaths.bounty('lf-1'));
        expect(railBoard(tester), 0);
        // By its address alone a service's page is the board's.
        await landOn(tester, RoutePaths.service(service));
        expect(railBoard(tester), 1);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('4 one left edge for the title and the content on every page', () {
    for (final double width in widths) {
      testOnDesktop('at $width', (WidgetTester tester) async {
        await openStudent(tester, width);
        final String claimed = postClaimedRequest(tester);
        final double edge = tester.getRect(rail()).right + (width >= AppDesk.gutterRoomyFrom ? 32 : 24);
        final Map<String, String> pages = <String, String>{
          'Home': RoutePaths.home,
          'Settings': RoutePaths.settings,
          'Account': RoutePaths.account,
          'Notifications': RoutePaths.notifications,
          'a listing': RoutePaths.listing('t1'),
          'the post form': RoutePaths.postListing,
          'the request form': RoutePaths.newBounty,
          'the settle page': RoutePaths.settleBounty(claimed),
        };
        for (final MapEntry<String, String> page in pages.entries) {
          await landOn(tester, page.value);
          final Rect title = tester.getRect(find.byKey(const Key('title-pill')).last);
          final ({double left, double right}) drawn = drawnEdges(tester);
          expect(title.left, closeTo(edge, 0.5), reason: '${page.key}: the title');
          expect(drawn.left, closeTo(edge, 0.5), reason: '${page.key}: the content');
          // The bar's last action ends where the content ends (never past it).
          final Finder bar = find.byType(DeskPageBar).last;
          expect(tester.getRect(bar).right, closeTo(drawn.right, 0.5), reason: '${page.key}: the bar\'s end');
        }
        // A listing's Bookmark button ends where its content ends.
        await landOn(tester, RoutePaths.listing('t1'));
        final Finder bar = find.byType(DeskPageBar).last;
        final Rect last = tester.getRect(find.descendant(of: bar, matching: find.byType(DeskPressable)).last);
        expect(last.right, closeTo(drawnEdges(tester).right, 0.5));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('2 a request\'s buttons stay put when the claim arrives', () {
    for (final double width in widths) {
      testOnDesktop('at $width', (WidgetTester tester) async {
        await openStudent(tester, width);
        final ProviderContainer c = containerOf(tester);
        c.read(simulatedStudentsProvider.notifier).set(on: false);
        final String id = (c.read(bountyWritesProvider).post(
              const BountyDraft(title: 'A desk lamp', kind: BountyKind.item, categoryId: 'other', details: 'Any lamp.', budget: '10'),
            ) as Succeeded)
            .id!;
        await openAddress(tester, RoutePaths.account);
        await click(tester, 'account-request-edit-$id');
        await tapKeyed(tester, 'bounty-cancel');
        Rect at(String what) => tester.getRect(keyed('account-request-$what-$id'));
        final Map<String, Rect> before = <String, Rect>{
          for (final String what in <String>['settle', 'edit', 'take-down']) what: at(what),
        };
        final Rect rowBefore = tester.getRect(keyed('account-request-$id'));
        // Before anyone claims it, Settle Bounty is in its place, greyed.
        expect(tester.widget<DeskButton>(keyed('account-request-settle-$id')).onTap, isNull);
        // One line: Settle Bounty, Edit, Take down, left to right, level.
        expect(before['settle']!.right, lessThan(before['edit']!.left));
        expect(before['edit']!.right, lessThan(before['take-down']!.left));
        expect(before['settle']!.center.dy, closeTo(before['take-down']!.center.dy, 0.5));
        expect(before['edit']!.center.dy, closeTo(before['take-down']!.center.dy, 0.5));
        for (final String what in before.keys) {
          final RenderParagraph words = tester.renderObject<RenderParagraph>(
            find.descendant(of: keyed('account-request-$what-$id'), matching: find.byType(RichText)).last,
          );
          expect(words.didExceedMaxLines, isFalse, reason: what);
        }
        // The claim arrives: nothing moves, and Settle Bounty now works.
        final Bounty request = c.read(bountyByIdProvider(id))!;
        expect(c.read(bountyWritesProvider).claimAsSimulated(id, SimulatedClaims.helperFor(request)!), isTrue);
        await tester.pumpAndSettle();
        for (final String what in before.keys) {
          expect(at(what), before[what], reason: what);
        }
        expect(tester.getRect(keyed('account-request-$id')).height, rowBefore.height);
        expect(tester.widget<DeskButton>(keyed('account-request-settle-$id')).onTap, isNotNull);
        await tester.tapAt(before['take-down']!.center);
        await tester.pumpAndSettle();
        expect(find.text('Take down “A desk lamp”?'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('5 the new-message card rests above a page\'s foot bar', () {
    for (final double width in widths) {
      testOnDesktop('at $width', (WidgetTester tester) async {
        await openStudent(tester, width, height: 800);
        final String claimed = postClaimedRequest(tester);
        for (final String address in <String>[RoutePaths.settleBounty(claimed), RoutePaths.postListing]) {
          await landOn(tester, address);
          containerOf(tester).read(notificationsStoreProvider.notifier).raise(
                recipientId: demoStudentId,
                kind: NotificationKind.bookmarks,
                title: 'dov.brenner bookmarked your listing',
                body: 'Is it still for sale? I can come by tonight.',
                route: RoutePaths.listing(demoShelfListingId),
              );
          await tester.pumpAndSettle();
          final Rect card = tester.getRect(find.byKey(const Key('notification-banner')));
          final Rect still = tester.getRect(find.textContaining('Still needed').last);
          final Rect line = tester.getRect(find.byType(StudentDeskPage).last);
          expect(card.bottom, lessThan(still.top), reason: address);
          expect(card.bottom, lessThanOrEqualTo(line.bottom - 60), reason: address);
          await tapKeyed(tester, 'notification-banner-dismiss');
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('7 the owner\'s side sheet: Edit, Take down, and the way to each claimer\'s chat', () {
    for (final double width in widths) {
      testOnDesktop('at $width', (WidgetTester tester) async {
        await openStudent(tester, width);
        final ProviderContainer c = containerOf(tester);
        // Posted as a student does: the simulated claim and its message arrive about eight seconds later.
        final String id = (c.read(bountyWritesProvider).post(
              const BountyDraft(title: 'A desk lamp', kind: BountyKind.item, categoryId: 'other', details: 'Any lamp.', budget: '10'),
            ) as Succeeded)
            .id!;
        await tester.pump(simulatedClaimDelay + const Duration(seconds: 1));
        await tester.pumpAndSettle();
        final BountyClaim claim = c.read(bountyByIdProvider(id))!.claims.single;
        await openAddress(tester, RoutePaths.account);
        await openAddress(tester, RoutePaths.bounty(id));
        final Finder side = keyed('bounty-side');
        Finder on(String key) => find.descendant(of: side, matching: keyed(key));
        expect(on('bounty-settle'), findsOneWidget);
        expect(on('bounty-edit'), findsOneWidget);
        expect(on('bounty-take-down'), findsOneWidget);
        expect(on('bounty-claimer-chat-${claim.claimantId}'), findsOneWidget);
        // Settle Bounty, then Edit and Take down on one line under it, each as wide as its words, above the claims.
        final Rect settle = tester.getRect(on('bounty-settle'));
        final Rect edit = tester.getRect(on('bounty-edit'));
        final Rect down = tester.getRect(on('bounty-take-down'));
        expect(edit.top, greaterThan(settle.bottom));
        expect(down.center.dy, closeTo(edit.center.dy, 0.5));
        expect(edit.left, closeTo(settle.left, 0.5));
        expect(edit.right, lessThan(down.left));
        expect(down.width, lessThan(140));
        expect(down.bottom, lessThan(tester.getRect(on('bounty-detail-claimants')).top));
        // The chat opens.
        await tapKeyed(tester, 'bounty-claimer-chat-${claim.claimantId}');
        expect(find.byType(ConversationScreen), findsOneWidget);
        routerOf(tester).pop();
        await tester.pumpAndSettle();
        // Edit opens the form; Take down asks first, as Account does.
        await tapKeyed(tester, 'bounty-edit');
        expect(find.byKey(const Key('title-pill')).last, findsOneWidget);
        expect(find.descendant(of: find.byKey(const Key('title-pill')).last, matching: find.text('Edit request')),
            findsOneWidget);
        await tapKeyed(tester, 'bounty-cancel');
        await tapKeyed(tester, 'bounty-take-down');
        expect(find.text('Take down “A desk lamp”?'), findsOneWidget);
        await tapKeyed(tester, 'bounty-take-down-confirm');
        expect(c.read(bountyByIdProvider(id))!.status, BountyStatus.takenDown);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        // A claim with no chat to open shows no way to one.
        final String quiet = postClaimedRequest(tester);
        final String helper = c.read(bountyByIdProvider(quiet))!.claims.single.claimantId;
        // Before anyone claims a request, the controls are in the same places, Settle Bounty greyed.
        final String fresh = (c.read(bountyWritesProvider).post(
              const BountyDraft(title: 'A kettle', kind: BountyKind.item, categoryId: 'other', details: 'Any kettle.', budget: '5'),
            ) as Succeeded)
            .id!;
        await landOn(tester, RoutePaths.bounty(fresh));
        expect(tester.widget<BoardPaperButton>(on('bounty-settle')).onTap, isNull);
        final Rect editBefore = tester.getRect(on('bounty-edit'));
        final Account helperOfFresh = SimulatedClaims.helperFor(c.read(bountyByIdProvider(fresh))!)!;
        expect(c.read(bountyWritesProvider).claimAsSimulated(fresh, helperOfFresh), isTrue);
        await tester.pumpAndSettle();
        expect(tester.getRect(on('bounty-edit')), editBefore);
        expect(tester.widget<BoardPaperButton>(on('bounty-settle')).onTap, isNotNull);
        await landOn(tester, RoutePaths.bounty(quiet));
        expect(keyed('bounty-claimer-$helper'), findsOneWidget);
        expect(keyed('bounty-claimer-chat-$helper'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('8 a chip or a segment is as wide chosen as not', () {
    for (final double width in widths) {
      testOnDesktop('at $width', (WidgetTester tester) async {
        await openStudent(tester, width);
        Future<void> same(String key, {String? choose}) async {
          final Finder f = find.byKey(Key(key)).last;
          final double before = tester.getSize(f).width;
          final Rect next = tester.getRect(f);
          await tester.tap(find.byKey(Key(choose ?? key)).last);
          await tester.pumpAndSettle();
          expect(tester.getSize(find.byKey(Key(key)).last).width, closeTo(before, 0.01), reason: key);
          expect(tester.getRect(find.byKey(Key(key)).last).left, closeTo(next.left, 0.01), reason: '$key moved');
        }

        // The Filters dialog: the price chips and the sort.
        await tapKeyed(tester, 'home-filters');
        await same('filter-price-50');
        await same('filter-price-100', choose: 'filter-price-20');
        await same('sort-${ListingSort.values.last.name}');
        await same('sort-${ListingSort.values.first.name}', choose: 'sort-${ListingSort.values[1].name}');
        await tapKeyed(tester, 'filters-cancel');
        // The request form: Item and Service.
        await landOn(tester, RoutePaths.newBounty);
        await same('bounty-kind-service', choose: 'bounty-kind-item');
        await same('bounty-kind-service');
        // Bookmarks: Items and Services. (The request form was changed: leaving it asks first.)
        await landOn(tester, RoutePaths.bookmarks);
        await tapKeyed(tester, 'discard-confirm');
        await same('bookmarks-tab-services');
        await same('bookmarks-tab-services', choose: 'bookmarks-tab-items');
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('9 the small ones', () {
    for (final double width in widths) {
      testOnDesktop('at $width', (WidgetTester tester) async {
        await openStudent(tester, width, height: 800);
        // The board's masthead says Click.
        await tapKeyed(tester, 'tab-bounties');
        expect(find.textContaining('Click one you can help with.'), findsOneWidget);
        expect(find.textContaining('Tap one you can help with.'), findsNothing);
        // A toast on the board: a light pill, not the dark one that melts into the navy.
        showLcmToast(tester.element(find.byType(BountyBoardScreen)), message: 'Taken down');
        await tester.pumpAndSettle();
        final Container pill = tester.widget<Container>(keyed('toast').last);
        expect((pill.decoration! as ShapeDecoration).color, AppColors.white);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        // The Claim dialog's box has the keyboard when it opens.
        await openAddress(tester, RoutePaths.bounty('lf-1'));
        await tapKeyed(tester, 'bounty-claim');
        final FocusNode? focus = FocusManager.instance.primaryFocus;
        expect(focus?.context, isNotNull);
        bool inBox = false;
        (focus!.context! as Element).visitAncestorElements((Element e) {
          if (e.widget.key == const Key('message-box')) inBox = true;
          return !inBox;
        });
        expect(inBox || focus.context!.widget.key == const Key('message-box'), isTrue, reason: 'the box has the keys');
        await tapKeyed(tester, 'message-cancel');
        // A toast on a service's page keeps clear of the side sheet.
        await landOn(tester, RoutePaths.services);
        await openAddress(tester, RoutePaths.service('b01'));
        showLcmToast(
          tester.element(find.byType(BusinessFlyer)),
          message: 'Saved to Bookmarks. Find it on the Bookmarks tab.',
          bottomGap: toastGapWithoutTabBar,
        );
        await tester.pumpAndSettle();
        final Rect toast = tester.getRect(keyed('toast').last);
        final Rect sheet = tester.getRect(keyed('flyer-side'));
        expect(toast.overlaps(sheet), isFalse, reason: 'toast $toast, sheet $sheet');
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testOnDesktop('at $width an unlisted service\'s name leads its notice in Bookmarks', (WidgetTester tester) async {
        await openStudent(tester, width, height: 800, accountId: demoOwnerId);
        final BookmarkedBusinessIds ids = containerOf(tester).read(bookmarkedBusinessIdsProvider.notifier);
        if (!ids.isBookmarked('p04')) ids.toggle('p04');
        await tapKeyed(tester, 'tab-bookmarks');
        await tapKeyed(tester, 'bookmarks-tab-services');
        final Text name = tester.widget<Text>(
          find.descendant(of: keyed('bookmarked-service-name-p04'), matching: find.byType(Text)).first,
        );
        final Text notice = tester.widget<Text>(find.text('Service No Longer Available'));
        expect(notice.style!.fontSize!, lessThan(name.style!.fontSize!));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('6 the listing form\'s preview follows the sale format', () {
    for (final double width in widths) {
      testOnDesktop('at $width', (WidgetTester tester) async {
        await openStudent(tester, width);
        await landOn(tester, RoutePaths.editListing(demoShelfListingId));
        final Finder preview = keyed('post-preview');
        expect(find.descendant(of: preview, matching: find.textContaining('Auction')), findsNothing);
        await tester.tap(find.descendant(of: keyed('post-sale-kind'), matching: find.text('Auction')));
        await tester.pumpAndSettle();
        // The card's auction tag on the picture, and the starting bid in place of the price.
        expect(find.descendant(of: preview, matching: keyed('post-preview-auction-tag')), findsOneWidget);
        expect(find.descendant(of: preview, matching: find.textContaining('Auction · ')), findsOneWidget);
        await tester.enterText(keyed('post-price'), '30');
        await tester.pumpAndSettle();
        expect(find.descendant(of: preview, matching: find.text(r'Starts at $30')), findsOneWidget);
        // The tag is whole on the picture.
        final Rect tile = tester.getRect(find.descendant(of: preview, matching: find.byType(Stack)).first);
        final Rect tag = tester.getRect(keyed('post-preview-auction-tag'));
        expect(tile.contains(tag.topLeft) && tile.contains(tag.bottomRight), isTrue);
        // Back to a price: the plain price again.
        await tester.tap(find.descendant(of: keyed('post-sale-kind'), matching: find.text('Price')));
        await tester.pumpAndSettle();
        expect(keyed('post-preview-auction-tag'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('3 search results: three whole services, the listings in view, one card width', () {
    for (final double width in widths) {
      testOnDesktop('at $width', (WidgetTester tester) async {
        final double height = width == 1440 ? 900 : (width == 1280 ? 800 : 768);
        await openStudent(tester, width, height: height);
        // The width of a card in Home's sections.
        final double homeCard = tester.getSize(find.byType(ListingCard).first).width;
        await tester.enterText(find.byKey(const Key('home-search-field')), 'es');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final Finder services = keyed('results-services');
        // At most three services show, each whole inside what holds them, and Show all is there for the rest.
        final Finder rows = find.descendant(
          of: services,
          matching: find.byWidgetPredicate((Widget w) {
            final Key? k = w.key;
            return k is ValueKey<String> && k.value.startsWith('result-service-');
          }),
        );
        expect(rows.evaluate().length, inInclusiveRange(1, 3));
        final Rect box = tester.getRect(services);
        for (final Element row in rows.evaluate()) {
          final Rect r = tester.getRect(find.byWidget(row.widget));
          expect(box.contains(r.topLeft) && box.contains(r.bottomRight - const Offset(0.1, 0.1)), isTrue);
          for (final RenderParagraph p in <RenderParagraph>[
            for (final Element t in find.descendant(of: find.byWidget(row.widget), matching: find.byType(RichText))
                .evaluate())
              t.renderObject! as RenderParagraph,
          ]) {
            expect(p.didExceedMaxLines, isFalse);
          }
        }
        expect(find.byType(FadeMask), findsNothing, reason: 'nothing faded out');
        expect(keyed('results-services-all'), findsOneWidget);
        // The listings start in the first window, and every card is the width of Home's cards.
        final List<Rect> cards = <Rect>[
          for (final Element e in find.byType(ListingCard).evaluate()) tester.getRect(find.byWidget(e.widget)),
        ];
        expect(cards, isNotEmpty);
        final double firstTop = cards.map((Rect c) => c.top).reduce((double a, double b) => a < b ? a : b);
        expect(firstTop, lessThan(height - 200), reason: 'the first line of listings is in view');
        for (final Rect c in cards) {
          expect(c.width, closeTo(homeCard, 0.5));
        }
        // At 1024 and 1280 the services are a short strip over the listings: one line of up to three.
        if (width < 1440) {
          expect(keyed('results-services-strip'), findsOneWidget);
          final List<double> tops = <double>[
            for (final Element row in rows.evaluate()) tester.getRect(find.byWidget(row.widget)).top,
          ];
          expect(tops.toSet().length, 1, reason: 'one line');
        }
        // Show all opens the rest; Show fewer folds them again.
        await tester.tap(keyed('results-services-all'));
        await tester.pumpAndSettle();
        expect(rows.evaluate().length, greaterThan(3));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
