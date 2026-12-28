// The phone sheets of the developer dashboard that have a box to type in (export F's look): with the keyboard up the
// two buttons stay in view above it and everything over them scrolls; on a big phone, where all of it fits, nothing
// moves. And the sheets around them: "Merge into…" as tall as what is on it, a refusal's sentence set to the left, no
// box to confirm a delete the server has already said no to, and the gaps in the Majors list.
//
// The words are drawn in Roboto (support/real_font.dart), so what is measured is what a reader would see. The app
// MOVES here as it does for a reader: the other tests turn motion off, and the fault seen on an iPhone SE (a text box's
// own jump to its caret stopping the sheet's scroll) only shows with motion on.
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_words.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/auth/data/people.dart';

import '../../support/dashboard_driver.dart';
import '../../support/developer_entry.dart';
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// One sheet with a box: where it is opened from, and the keys of its title, its box, the count under the box (null for
/// a name, which has none), and its two buttons.
typedef BoxSheet = ({
  String name,
  DashSection at,
  String? list,
  String search,
  String open,
  String title,
  String box,
  String? count,
  String confirm,
  String cancel,
});

/// A sheet with a Reason box, whose keys all start with [prefix].
BoxSheet reasonSheet(
  String name, {
  required DashSection at,
  required String open,
  required String prefix,
  String? list,
  String search = '',
  String count = 'reason-count',
}) => (
  name: name,
  at: at,
  list: list,
  search: search,
  open: open,
  title: '$prefix-title',
  box: '$prefix-reason',
  count: '$prefix-$count',
  confirm: '$prefix-confirm',
  cancel: '$prefix-cancel',
);

BoxSheet majorSheet(String name, String open) => (
  name: name,
  at: DashSection.majors,
  list: null,
  search: '',
  open: open,
  title: 'dash-major-form-title',
  box: 'dash-major-name',
  count: null,
  confirm: 'dash-major-submit',
  cancel: 'dash-major-cancel',
);

final BoxSheet unlist = reasonSheet(
  'unlist a listing',
  at: DashSection.listings,
  list: 'dash-listings',
  search: 'desk lamp',
  open: 'dash-listing-unlist-item-2',
  prefix: 'dash-unlist',
);
final BoxSheet deleteListing = reasonSheet(
  'delete a listing',
  at: DashSection.listings,
  list: 'dash-listings',
  search: 'desk lamp',
  open: 'dash-listing-delete-item-2',
  prefix: 'dash-delete-listing',
);
final BoxSheet closePost = reasonSheet(
  'close a Looking For post',
  at: DashSection.requests,
  list: 'dash-requests',
  search: 'monsey',
  open: 'dash-request-close-req-1',
  prefix: 'dash-close-request',
);
final BoxSheet cancelAuction = reasonSheet(
  'cancel an auction',
  at: DashSection.listings,
  list: 'dash-listings',
  search: 'headphones',
  open: 'dash-listing-cancel-auction-item-7',
  prefix: 'dash-cancel-auction',
  count: 'count',
);
final BoxSheet addMajor = majorSheet('add a major', 'dash-majors-add');

final List<BoxSheet> everySheet = <BoxSheet>[
  unlist,
  deleteListing,
  reasonSheet(
    'take a service down',
    at: DashSection.services,
    list: 'dash-services',
    search: 'phone screen',
    open: 'dash-service-unlist-svc-5',
    prefix: 'dash-unlist-service',
  ),
  reasonSheet(
    'delete a service',
    at: DashSection.services,
    list: 'dash-services',
    search: 'phone screen',
    open: 'dash-service-delete-svc-5',
    prefix: 'dash-delete-service',
  ),
  closePost,
  reasonSheet(
    'delete a Looking For post',
    at: DashSection.requests,
    list: 'dash-requests',
    search: 'monsey',
    open: 'dash-request-delete-req-1',
    prefix: 'dash-delete-request',
  ),
  cancelAuction,
  reasonSheet(
    'remove a rating',
    at: DashSection.ratings,
    open: 'dash-rating-remove-rating-29',
    prefix: 'dash-remove-rating',
    count: 'count',
  ),
  reasonSheet(
    'turn a service down',
    at: DashSection.review,
    open: 'dash-review-reject-svc-1',
    prefix: 'dash-turn-down',
    count: 'count',
  ),
  addMajor,
  majorSheet('rename a major', 'dash-major-edit:6'),
];

/// A sheet whose refusal stands over its buttons: where it is opened from, and the keys of its title, that refusal, its
/// box (null for "Merge into…", which has none) and its main button.
typedef RefusedSheet = ({
  String name,
  DashSection at,
  DeskSection desk,
  String open,
  String title,
  String problem,
  String? box,
  String confirm,
});

/// An iPhone SE's page in Safari, and the reference phone's whole screen.
const Size smallPhone = Size(375, 553);
const Size bigPhone = Size(440, 956);

/// Half a second of frames, with everything that is moving.
Future<void> settle(WidgetTester tester) => pumpFor(tester, const Duration(milliseconds: 500));

/// Opens the developer dashboard on [phone] at [section], and searches [list] for [search] there. Motion is off until
/// a sheet is opened ([openSheet]).
Future<void> openAt(WidgetTester tester, Size phone, DashSection section, {String? list, String search = ''}) async {
  await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow);
  await openDeveloperEntry(tester);
  await openSection(tester, section);
  if (list != null) {
    await typeIn(tester, '$list-search', search);
    await scrollAndTap(tester, '$list-search-go');
  }
  tester.view.physicalSize = phone * phonePixelRatio;
  final double top = phone == bigPhone ? phoneSafeTop : 0;
  final double bottom = phone == bigPhone ? phoneSafeBottom : 0;
  tester.view.padding = FakeViewPadding(top: top * phonePixelRatio, bottom: bottom * phonePixelRatio);
  tester.view.viewPadding = tester.view.padding;
  await tester.pumpAndSettle();
}

/// Presses the thing with [key] on the page, wherever it is.
Future<void> pressOnPage(WidgetTester tester, String key) async {
  await Scrollable.ensureVisible(tester.element(keyed(key)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(keyed(key));
  await tester.pumpAndSettle();
}

Future<void> openSheet(WidgetTester tester, Size phone, BoxSheet s) async {
  await openAt(tester, phone, s.at, list: s.list, search: s.search);
  await pressOnPage(tester, s.open);
  expect(keyed(s.title), findsOneWidget);
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
  await settle(tester);
}

/// Taps [s]'s box, as a finger would (scrolling to it first only when it is out of sight), and brings up a keyboard
/// [height] tall.
Future<void> keyboardUp(WidgetTester tester, Size phone, BoxSheet s, double height) async {
  if (tester.getRect(keyed(s.box)).bottom > phone.height - AppSpace.s32) {
    await tester.ensureVisible(keyed(s.box));
    await settle(tester);
  }
  await tester.tap(keyed(s.box));
  await tester.pump();
  tester.view.padding = FakeViewPadding(top: tester.view.padding.top);
  tester.view.viewInsets = FakeViewPadding(bottom: height * phonePixelRatio);
  await settle(tester);
}

/// What shows of the sheet's scrolling part.
Rect shown(WidgetTester tester) => tester.getRect(keyed('dash-sheet-fade'));

void expectWithin(WidgetTester tester, String key, Rect room, {required String reason}) {
  final Rect it = tester.getRect(keyed(key));
  expect(it.top, greaterThanOrEqualTo(room.top - 0.5), reason: '$key: $reason');
  expect(it.bottom, lessThanOrEqualTo(room.bottom + 0.5), reason: '$key: $reason');
}

const String aReason = 'Rides for pay are not allowed on LCM this term.';

void main() {
  setUpAll(loadRealFontOnPhone);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('a small phone with the keyboard up (P1)', () {
    for (final double keyboard in <double>[303, 253, 203]) {
      for (final BoxSheet s in everySheet) {
        final double left = smallPhone.height - keyboard;
        testOnPhone('${left.round()} points left, ${s.name}: both buttons stay in view, the rest is a scroll away', (
          WidgetTester tester,
        ) async {
          await openSheet(tester, smallPhone, s);
          await keyboardUp(tester, smallPhone, s, keyboard);
          final Rect room = Rect.fromLTRB(0, 0, smallPhone.width, left);

          void buttonsInView(String when) {
            expectWithin(tester, s.confirm, room, reason: when);
            expectWithin(tester, s.cancel, room, reason: when);
            // Under the scrolling part, never over it.
            expect(tester.getRect(keyed(s.confirm)).top, greaterThanOrEqualTo(shown(tester).bottom), reason: when);
          }

          /// The box's lower edge and its count are in what shows. (A box of three lines leaves no room for both in the
          /// lowest of the three rooms: there they are a scroll away.)
          Future<void> boxInView(String when) async {
            if (keyboard == 303) {
              await Scrollable.ensureVisible(tester.element(keyed(s.count ?? s.box)), alignment: 1);
              await settle(tester);
            }
            final double floor = shown(tester).bottom;
            expect(tester.getRect(keyed(s.box)).bottom, inInclusiveRange(shown(tester).top, floor), reason: when);
            if (s.count case final String count) expectWithin(tester, count, shown(tester), reason: when);
          }

          buttonsInView('the keyboard came up');
          await boxInView('the keyboard came up');
          tester.testTextInput.enterText(aReason);
          await settle(tester);
          expect(typedIn(tester, s.box), aReason);
          buttonsInView('a reason typed');
          await boxInView('a reason typed');
          if (s.count != null) {
            tester.testTextInput.enterText(List<String>.filled(60, 'word').join(' '));
            await settle(tester);
            buttonsInView('300 characters typed');
            await boxInView('300 characters typed');
          }

          // The title is a scroll away, and the buttons stay where they are.
          final Rect before = tester.getRect(keyed(s.confirm));
          await tester.ensureVisible(keyed(s.title));
          await settle(tester);
          expectWithin(tester, s.title, shown(tester), reason: 'scrolled to');
          expect(tester.getRect(keyed(s.confirm)), before);
          buttonsInView('scrolled to the title');
          expect(tester.takeException(), isNull);
        });
      }
    }

    testOnPhone('a refusal shows itself over the buttons, though the rest of the sheet does not fit', (
      WidgetTester tester,
    ) async {
      await openAt(tester, smallPhone, DashSection.listings, list: 'dash-listings', search: 'headphones');
      await pressOnPage(tester, 'dash-listing-unlist-item-7');
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
      await settle(tester);
      await keyboardUp(tester, smallPhone, unlist, 253);
      tester.testTextInput.enterText('The item is not allowed.');
      await settle(tester);
      await tester.tap(keyed('dash-unlist-confirm'));
      await settle(tester);
      expectWithin(tester, 'dash-unlist-problem', shown(tester), reason: 'said where it is seen');
      expectWithin(tester, 'dash-unlist-cancel', const Rect.fromLTWH(0, 0, 375, 300), reason: 'still in view');
    });

    testOnPhone('on its side, where the buttons would be all that shows, they scroll with the rest', (
      WidgetTester tester,
    ) async {
      await openSheet(tester, smallPhone, closePost);
      tester.view.physicalSize = const Size(667, 375) * phonePixelRatio;
      await settle(tester);
      await keyboardUp(tester, const Size(667, 375), closePost, 200);
      tester.testTextInput.enterText(aReason);
      await settle(tester);
      expect(keyed('dash-sheet-foot'), findsNothing);
      final Rect box = tester.getRect(keyed(closePost.box));
      expect(box.overlaps(shown(tester)), isTrue, reason: 'the box shows');
      await tester.ensureVisible(keyed(closePost.cancel));
      await settle(tester);
      expectWithin(tester, closePost.cancel, shown(tester), reason: 'a scroll away');
      expect(tester.takeException(), isNull);
    });
  });

  group('a big phone, where it all fits: nothing moves', () {
    /// Where the title, the box and the two buttons start, in points from the top of the screen.
    List<double> places(WidgetTester tester, BoxSheet s) => <double>[
      for (final String key in <String>[s.title, s.box, s.confirm, s.cancel])
        double.parse(tester.getRect(keyed(key)).top.toStringAsFixed(1)),
    ];

    // Read off the sheets as they were before the buttons were set apart (commit 8cbe5bf), and unchanged by it. Two
    // moved for reasons of their own, noted beside them.
    for (final (BoxSheet s, List<double> resting, List<double> withKeyboard, List<double> with300)
        in <(BoxSheet, List<double>, List<double>, List<double>)>[
          (closePost, <double>[410, 600, 726, 790], <double>[106, 296, 422, 486], <double>[98, 288, 480, 544]),
          (cancelAuction, <double>[161.8, 303.8, 411.8, 475.8], <double>[106, 248, 356, 420], <double>[106, 248, 440, 504]),
          (addMajor, <double>[161.8, 258.8, 352.8, 416.8], <double>[106, 203, 297, 361], <double>[]),
          // Its sentence about putting back grew by two lines on 2026-12-28, so the title starts 40 points higher. At
          // rest its box and buttons are where they were (600, 726, 790).
          (unlist, <double>[415, 600, 726, 790], <double>[106, 291, 417, 481], <double>[103, 288, 480, 544]),
        ]) {
      testOnPhone(s.name, (WidgetTester tester) async {
        await openSheet(tester, bigPhone, s);
        expect(places(tester, s), resting);
        await keyboardUp(tester, bigPhone, s, 336);
        expect(places(tester, s), withKeyboard);
        if (s.count == null) return;
        tester.testTextInput.enterText(List<String>.filled(60, 'abcd').join(' '));
        await settle(tester);
        expect(places(tester, s), with300, reason: 'the box five lines tall');
        final Rect room = Rect.fromLTRB(0, 0, bigPhone.width, bigPhone.height - 336);
        for (final String key in <String>[s.box, s.count!, s.confirm, s.cancel]) {
          expectWithin(tester, key, room, reason: 'above the keyboard');
        }
      });
    }

    testOnPhone('delete a listing: all of it on one screen, and 16 points between its two boxes\' blocks (V13)', (
      WidgetTester tester,
    ) async {
      await openSheet(tester, bigPhone, deleteListing);
      // The buttons were at 714.2 and 778.2: 8 points lower since the gap over "Type the listing's title" is a whole one.
      expect(places(tester, deleteListing), <double>[161.8, 459.8, 722.2, 786.2]);
      expect(tester.getRect(keyed(deleteListing.cancel)).bottom, lessThan(bigPhone.height - AppSpace.s8 - AppSpace.s24));
      expect(gapOverConfirmLabel(tester), closeTo(AppSpace.s16, 0.5));
    });
  });

  testOnDesktop('delete a listing in a laptop\'s dialog: 16 points between its two boxes\' blocks (V13)', (
    WidgetTester tester,
  ) async {
    await openDeveloperDesktop(tester);
    await go(tester, DeskSection.listings);
    await typeIn(tester, 'dash-listings-search', 'desk lamp');
    await click(tester, 'dash-listings-search-go');
    await click(tester, 'dash-listing-delete-item-2');
    expect(gapOverConfirmLabel(tester), closeTo(AppSpace.s16, 0.5));
  });

  group('Majors, "Merge into…" (P2, P10)', () {
    Future<void> openMerge(WidgetTester tester, Size phone) async {
      await openAt(tester, phone, DashSection.majors);
      await pressOnPage(tester, 'dash-major-merge:6');
      expect(keyed('dash-merge-major-title'), findsOneWidget);
    }

    /// The rounded panel the sheet is drawn in.
    Rect panel(WidgetTester tester) => tester.getRect(
      find.ancestor(of: keyed('dash-merge-major-title'), matching: find.byType(ClipRSuperellipse)).first,
    );

    testOnPhone('on a small phone, a major picked: what it does shows, and both buttons stay, whole', (
      WidgetTester tester,
    ) async {
      await openMerge(tester, smallPhone);
      final List<String> others = rowIds(tester, 'dash-merge-major-into:');
      for (final String id in <String>[others.first, others.last]) {
        await tester.ensureVisible(keyed('dash-merge-major-into:$id'));
        await tester.pumpAndSettle();
        await tester.tap(keyed('dash-merge-major-into:$id'));
        await tester.pumpAndSettle();
        expectWithin(tester, 'dash-merge-major-words', shown(tester), reason: 'it cannot be undone');
        expectWithin(tester, 'dash-merge-major-confirm', panel(tester), reason: 'whole');
        expect(panel(tester).bottom - tester.getRect(keyed('dash-merge-major-cancel')).bottom, closeTo(24, 0.5));
        expect(panel(tester).bottom, lessThanOrEqualTo(smallPhone.height));
      }
    });

    testOnPhone('on a big phone it is as tall as what is on it: no empty half before a pick, nothing cut after', (
      WidgetTester tester,
    ) async {
      await openMerge(tester, bigPhone);
      // What stands empty under "Cancel" is the sheet's own margin and the room of the sentence a pick brings.
      final double empty = panel(tester).bottom - tester.getRect(keyed('dash-merge-major-cancel')).bottom;
      expect(empty, inInclusiveRange(24, 24 + 16 + 3 * 24));
      for (final String id in rowIds(tester, 'dash-merge-major-into:')) {
        await tester.tap(keyed('dash-merge-major-into:$id'));
        await tester.pumpAndSettle();
        expect(
          panel(tester).bottom - tester.getRect(keyed('dash-merge-major-cancel')).bottom,
          greaterThanOrEqualTo(24 - 0.5),
          reason: id,
        );
        final ScrollableState scroll = tester.state<ScrollableState>(
          find.descendant(of: keyed('dash-sheet-fade'), matching: find.byType(Scrollable)).first,
        );
        expect(scroll.position.maxScrollExtent, lessThan(1), reason: 'it all fits');
      }
    });
  });

  testOnPhone('Majors: the three words under a name stand equally far apart, and "Edit" keeps its 44 points (P9)', (
    WidgetTester tester,
  ) async {
    await openAt(tester, bigPhone, DashSection.majors);
    Rect words(String key) =>
        tester.getRect(find.descendant(of: keyed(key), matching: find.byType(RichText, skipOffstage: false)));
    final Rect edit = words('dash-major-edit:6');
    final Rect merge = words('dash-major-merge:6');
    final Rect retire = words('dash-major-retire:6');
    expect(merge.left - edit.right, closeTo(AppSpace.s20, 0.5));
    expect(retire.left - merge.right, closeTo(AppSpace.s20, 0.5));
    expect(retire.top, edit.top, reason: 'on one line');
    expect(tester.getSize(keyed('dash-major-edit:6')).width, greaterThanOrEqualTo(AppMetrics.minTapTarget));
  });

  group('refusals', () {
    void isSetToTheLeft(WidgetTester tester) {
      final ErrorLine line = tester.widget<ErrorLine>(keyed('dash-unlist-problem'));
      expect(line.message, auctionHasBidsDashboardWords.replaceFirst('its bidders', 'its\u00A0bidders'));
      expect(line.centred, isFalse);
      expect(
        tester.getRect(keyed('dash-unlist-problem')).left,
        closeTo(tester.getRect(keyed('dash-unlist-reason-reader')).left, 0.5),
      );
    }

    testOnPhone('phone: unlisting an auction with bids is refused from the left, its last two words together (P11)', (
      WidgetTester tester,
    ) async {
      await openAt(tester, bigPhone, DashSection.listings, list: 'dash-listings', search: 'headphones');
      await pressOnPage(tester, 'dash-listing-unlist-item-7');
      await typeIn(tester, 'dash-unlist-reason', 'The item is not allowed.');
      await tapInSheet(tester, 'dash-unlist-confirm');
      isSetToTheLeft(tester);
    });

    testOnDesktop('laptop: the same (P11)', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.listings);
      await typeIn(tester, 'dash-listings-search', 'headphones');
      await click(tester, 'dash-listings-search-go');
      await click(tester, 'dash-listing-unlist-item-7');
      await typeIn(tester, 'dash-unlist-reason', 'The item is not allowed.');
      await click(tester, 'dash-unlist-confirm');
      isSetToTheLeft(tester);
    });

    // The three sheets that draw their own refusal (the Majors forms are two, and share one): the same as the others.
    for (final RefusedSheet s in <RefusedSheet>[
      (
        name: 'turn down a service',
        at: DashSection.review,
        desk: DeskSection.review,
        open: 'dash-review-reject-svc-1',
        title: 'dash-turn-down-title',
        problem: 'dash-turn-down-problem',
        box: 'dash-turn-down-reason',
        confirm: 'dash-turn-down-confirm',
      ),
      (
        name: 'remove a rating',
        at: DashSection.ratings,
        desk: DeskSection.ratings,
        open: 'dash-rating-remove-rating-29',
        title: 'dash-remove-rating-title',
        problem: 'dash-remove-rating-problem',
        box: 'dash-remove-rating-reason',
        confirm: 'dash-remove-rating-confirm',
      ),
      (
        name: 'add a major',
        at: DashSection.majors,
        desk: DeskSection.majors,
        open: 'dash-majors-add',
        title: 'dash-major-form-title',
        problem: 'dash-major-problem',
        box: 'dash-major-name',
        confirm: 'dash-major-submit',
      ),
      (
        name: 'merge a major',
        at: DashSection.majors,
        desk: DeskSection.majors,
        open: 'dash-major-merge:6',
        title: 'dash-merge-major-title',
        problem: 'dash-major-problem',
        box: null,
        confirm: 'dash-merge-major-confirm',
      ),
    ]) {
      for (final bool laptop in <bool>[false, true]) {
        (laptop ? testOnDesktop : testOnPhone)(
            '${laptop ? 'laptop' : 'phone'}: ${s.name}, refused: from the left, its last two words together', (
          WidgetTester tester,
        ) async {
          if (laptop) {
            await openDeveloperDesktop(tester);
            await go(tester, s.desk);
            await click(tester, s.open);
          } else {
            await openAt(tester, bigPhone, s.at);
            await pressOnPage(tester, s.open);
          }
          if (s.box case final String box) {
            await typeIn(tester, box, 'Rides for pay');
          } else {
            await tapInSheet(tester, 'dash-merge-major-into:${rowIds(tester, 'dash-merge-major-into:').first}');
          }
          containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
          await tapInSheet(tester, s.confirm);
          final ErrorLine line = tester.widget<ErrorLine>(keyed(s.problem));
          expect(line.centred, isFalse);
          expect(line.message.lastIndexOf('\u00A0'), greaterThan(line.message.lastIndexOf(' ')));
          expect(tester.getRect(keyed(s.problem)).left, closeTo(tester.getRect(keyed(s.title)).left, 0.5));
          expect(tester.takeException(), isNull);
          containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
          await tester.pumpAndSettle();
        });
      }
    }

    /// The student whose open auction has bids.
    Future<ListingRow> auctionWithBids(WidgetTester tester) async =>
        (await demoApi(tester).findListings(query: 'headphones')).valueOrNull!.rows.single;

    void asksNothingToConfirm(WidgetTester tester, String prefix, String refusal) {
      expect(find.text(refusal), findsOneWidget);
      expect(keyed('$prefix-typed'), findsNothing);
      expect(keyed('$prefix-type-this'), findsNothing);
      expect(find.textContaining('to confirm', findRichText: true), findsNothing);
      expect(keyed('$prefix-confirm'), findsOneWidget);
      expect(keyed('$prefix-cancel'), findsOneWidget);
    }

    testOnPhone('phone: a delete the server says no to at once asks for nothing to confirm it (P17)', (
      WidgetTester tester,
    ) async {
      await openAt(tester, bigPhone, DashSection.listings, list: 'dash-listings', search: 'headphones');
      final ListingRow auction = await auctionWithBids(tester);
      await pressOnPage(tester, 'dash-listing-delete-${auction.id}');
      asksNothingToConfirm(tester, 'dash-delete-listing', openAuctionHasBidsWords);
      await tapInSheet(tester, 'dash-delete-listing-cancel');
      tester.view.physicalSize = bigPhone * phonePixelRatio;
      await openSection(tester, DashSection.students);
      await typeIn(tester, 'dash-students-search', auction.sellerUsername);
      await scrollAndTap(tester, 'dash-students-search-go');
      await pressOnPage(tester, 'dash-student-delete-${auction.sellerId}');
      asksNothingToConfirm(tester, 'dash-delete-student', studentHasOpenAuctionWords);
      expect(mainButtonIsOn(tester, 'dash-delete-student-confirm'), isFalse);
    });

    testOnDesktop('laptop: the same, and Escape still closes the dialog (P17)', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      final ListingRow auction = await auctionWithBids(tester);
      await go(tester, DeskSection.students);
      await typeIn(tester, 'dash-students-search', auction.sellerUsername);
      await click(tester, 'dash-students-search-go');
      await click(tester, 'dash-student-delete-${auction.sellerId}');
      asksNothingToConfirm(tester, 'dash-delete-student', studentHasOpenAuctionWords);
      expect(deskButtonIsOn(tester, 'dash-delete-student-confirm'), isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(keyed('dash-delete-student-title'), findsNothing);
    });
  });
}

/// The room between the line under the reason's box and "Type the listing's title to confirm".
double gapOverConfirmLabel(WidgetTester tester) {
  final Rect line = tester.getRect(
    find.ancestor(of: keyed('dash-delete-listing-reason-reader'), matching: find.byType(Row)).first,
  );
  final Finder label = find.textContaining('to confirm', findRichText: true, skipOffstage: false);
  return tester.getRect(label.first).top - line.bottom;
}
