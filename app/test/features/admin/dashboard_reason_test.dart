// The reason staff type when they take a student's post away (export F's addendum, A5): the box on the one shared
// sheet, on all six sheets that use it, on a phone and in a laptop's window; the box above the keyboard on an iPhone
// SE; Enter in the box; and the practice stand-in's refusals, in the server's sentences.
//
// The words are drawn in Roboto (support/real_font.dart), so what is measured is what a reader would see.
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/glass/lcm_glass.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/features/admin/data/admin_api.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/admin/presentation/dashboard_sheets.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/people.dart';

import '../../support/dashboard_driver.dart';
import '../../support/developer_entry.dart';
import '../../support/pump_app.dart';
import '../../support/real_font.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// One of the six sheets: how it is reached, what starts its keys, who it says reads the reason, what must be typed to
/// confirm it (null for a take-down), and what the server says to a reason that is too short.
typedef ReasonSheet = ({
  String name,
  DashSection phone,
  DeskSection desk,
  String list,
  String search,
  String button,
  String prefix,
  String reader,
  String? confirm,
  String rule,
});

const String listingReader = 'Its seller reads this reason. Do not name anyone who reported it.';
const String serviceReader = 'Its owner reads this reason. Do not name anyone who reported it.';
const String postReader = 'Its owner reads this reason. Do not name anyone who reported it.';

const List<ReasonSheet> sixSheets = <ReasonSheet>[
  (
    name: 'unlist a listing',
    phone: DashSection.listings,
    desk: DeskSection.listings,
    list: 'dash-listings',
    search: 'desk lamp',
    button: 'dash-listing-unlist-item-2',
    prefix: 'dash-unlist',
    reader: listingReader,
    confirm: null,
    rule: 'Say in 3 to 300 characters why the listing is taken down. Its seller will read it.',
  ),
  (
    name: 'delete a listing',
    phone: DashSection.listings,
    desk: DeskSection.listings,
    list: 'dash-listings',
    search: 'desk lamp',
    button: 'dash-listing-delete-item-2',
    prefix: 'dash-delete-listing',
    reader: listingReader,
    confirm: 'Desk lamp with a USB port',
    rule: 'Say in 3 to 300 characters why the listing is deleted. Its seller will read it.',
  ),
  (
    name: 'take a service down',
    phone: DashSection.services,
    desk: DeskSection.services,
    list: 'dash-services',
    search: 'phone screen',
    button: 'dash-service-unlist-svc-5',
    prefix: 'dash-unlist-service',
    reader: serviceReader,
    confirm: null,
    rule: 'Say in 3 to 300 characters why the service is taken down. Its owner will read it.',
  ),
  (
    name: 'delete a service',
    phone: DashSection.services,
    desk: DeskSection.services,
    list: 'dash-services',
    search: 'phone screen',
    button: 'dash-service-delete-svc-5',
    prefix: 'dash-delete-service',
    reader: serviceReader,
    confirm: 'Phone Screen Repair',
    rule: 'Say in 3 to 300 characters why the service is deleted. Its owner will read it.',
  ),
  (
    name: 'close a Looking For post',
    phone: DashSection.requests,
    desk: DeskSection.requests,
    list: 'dash-requests',
    search: 'monsey',
    button: 'dash-request-close-req-1',
    prefix: 'dash-close-request',
    reader: postReader,
    confirm: null,
    rule: 'Say in 3 to 300 characters why the post is closed. The student who posted it will read it.',
  ),
  (
    name: 'delete a Looking For post',
    phone: DashSection.requests,
    desk: DeskSection.requests,
    list: 'dash-requests',
    search: 'monsey',
    button: 'dash-request-delete-req-1',
    prefix: 'dash-delete-request',
    reader: postReader,
    confirm: 'Ride to Monsey this Thursday night',
    rule: 'Say in 3 to 300 characters why the post is deleted. The student who posted it will read it.',
  ),
];

/// What the stand-in answers when [s]'s action is asked for with [reason].
Future<AdminProblem?> act(DemoAdminApi api, ReasonSheet s, String? reason) async => switch (s.prefix) {
      'dash-unlist' => await api.setListingListed('item-2', listed: false, reason: reason),
      'dash-delete-listing' => (await api.deleteListing('item-2', s.confirm!, reason: reason)).problemOrNull,
      'dash-unlist-service' => await api.setServiceListed('svc-5', listed: false, reason: reason),
      'dash-delete-service' => (await api.deleteService('svc-5', s.confirm!, reason: reason)).problemOrNull,
      'dash-close-request' => await api.closeRequest('req-1', reason: reason),
      _ => (await api.deleteRequest('req-1', s.confirm!, reason: reason)).problemOrNull,
    };

/// Everything the stand-in says about the three posts the sheets act on, as one line to compare.
Future<String> standing(DemoAdminApi api) async {
  final ListingRow l = (await api.findListings(query: 'Desk lamp with')).valueOrNull!.rows.single;
  final ServiceRow s = (await api.findServices(query: 'Phone Screen Repair')).valueOrNull!.rows.single;
  final RequestRow r = (await api.findRequests(query: 'monsey')).valueOrNull!.rows.single;
  return '${l.listed} ${s.state} ${r.state} ${(await api.auditLog()).valueOrNull!.length}';
}

/// Opens [s] from its row, on the phone or in a laptop's window.
Future<void> openSheet(WidgetTester tester, ReasonSheet s, {required bool laptop}) async {
  laptop ? await go(tester, s.desk) : await openSection(tester, s.phone);
  await typeIn(tester, '${s.list}-search', s.search);
  laptop ? await click(tester, '${s.list}-search-go') : await scrollAndTap(tester, '${s.list}-search-go');
  laptop ? await click(tester, s.button) : await scrollAndTap(tester, s.button);
  expect(keyed('${s.prefix}-title'), findsOneWidget);
}

/// One test on a phone and one in a laptop's window.
void onBoth(String name, Future<void> Function(WidgetTester tester, bool laptop) body) {
  testOnPhone('phone: $name', (WidgetTester tester) => body(tester, false));
  testOnDesktop('laptop: $name', (WidgetTester tester) => body(tester, true));
}

void main() {
  setUpAll(loadRealFontOnPhone);
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('the practice stand-in refuses in the server\'s sentences (A4.2)', () {
    DemoAdminApi developer() =>
        DemoAdminApi.as(const DemoCaller(role: AccountRole.developer), clock: () => dashNow);

    for (final ReasonSheet s in sixSheets) {
      test('R1: ${s.name}: none, one too short and one too long change nothing; a good one is tidied and logged',
          () async {
        final DemoAdminApi api = developer();
        final String before = await standing(api);
        final AdminProblem none = (await act(api, s, null))!;
        expect((none.kind, none.field), (AdminProblemKind.invalid, reasonField));
        expect(none.sentence, 'LCM now asks for a reason here. Reload the dashboard and try again.');
        for (final String bad in <String>['', '  ab  \n ', 'x' * 301]) {
          final AdminProblem p = (await act(api, s, bad))!;
          expect((p.kind, p.field, p.sentence), (AdminProblemKind.invalid, reasonField, s.rule));
        }
        expect(await standing(api), before);

        expect(await act(api, s, '  Not \n  yours  '), isNull);
        expect((await api.auditLog()).valueOrNull!.first.detail, endsWith('. Reason: Not yours'));
        expect((await act(developer(), s, 'x' * 300)), isNull, reason: '300 is not too long');
        expect((await act(developer(), s, 'abc')), isNull, reason: 'and 3 is enough');
      });
    }

    test('A4.2: what was refused before is refused the same, before the reason is asked for; putting back needs none',
        () async {
      final DemoAdminApi api = developer();
      expect((await api.deleteListing('item-2', 'wrong')).problemOrNull!.field, confirmField);
      expect((await api.deleteService('svc-5', 'wrong')).problemOrNull!.field, confirmField);
      expect((await api.deleteRequest('req-1', 'wrong')).problemOrNull!.field, confirmField);
      expect((await api.setListingListed('nothing', listed: false))!.sentence, 'No such listing.');
      expect(await api.setListingListed('item-2', listed: false, reason: 'Not yours'), isNull);
      expect(await api.setListingListed('item-2', listed: true), isNull);
      expect((await api.auditLog()).valueOrNull!.first.detail, 'Restored "Desk lamp with a USB port".');
      expect(await api.setServiceListed('svc-5', listed: false, reason: 'Not yours'), isNull);
      expect((await api.auditLog()).valueOrNull!.first.detail, 'Took down "Phone Screen Repair". Reason: Not yours');
      expect(await api.setServiceListed('svc-5', listed: true), isNull);
      expect((await api.auditLog()).valueOrNull!.first.detail, 'Restored "Phone Screen Repair".');
    });

    test('A4.3: a cancel says who reads its reason, by what the sheet said', () async {
      final DemoAdminApi api = developer();
      expect(
        (await api.cancelAuction('item-7', 'ab', sellerReadsReason: true))!.sentence,
        'Say in 3 to 300 characters why the auction is canceled. Its seller will read it; bidders are not shown it.',
      );
      expect(
        (await api.cancelAuction('item-7', 'ab', sellerReadsReason: false))!.sentence,
        'Say in 3 to 300 characters why the auction is canceled. Students are not shown it.',
      );
    });
  });

  group('the box on the six sheets (A5.1)', () {
    for (final ReasonSheet s in sixSheets) {
      onBoth('${s.name}: grey until the tidied reason has 3 to 300 characters; it says who reads it; it is sent', (
        WidgetTester tester,
        bool laptop,
      ) async {
        laptop ? await openDeveloperDesktop(tester) : await openDeveloperPhone(tester);
        await openSheet(tester, s, laptop: laptop);
        final String p = s.prefix;
        bool on() => laptop ? deskButtonIsOn(tester, '$p-confirm') : mainButtonIsOn(tester, '$p-confirm');

        expect(find.text('Reason  Required', findRichText: true), findsOneWidget);
        expect(textOf(tester, '$p-reason-reader'), s.reader);
        expect(textOf(tester, '$p-reason-count'), '0 of 300');
        if (s.confirm case final String typed) await typeIn(tester, '$p-typed', typed);
        expect(on(), isFalse, reason: 'no reason yet');
        await typeIn(tester, '$p-reason', '  ab   ');
        expect(textOf(tester, '$p-reason-count'), '2 of 300');
        expect(on(), isFalse);
        await typeIn(tester, '$p-reason', 'x' * 301);
        expect(textOf(tester, '$p-reason-count'), '301 of 300');
        expect(on(), isFalse);
        await typeIn(tester, '$p-reason', 'Not   yours');
        expect(textOf(tester, '$p-reason-count'), '9 of 300', reason: 'measured as the server measures it');
        expect(on(), isTrue);

        await (laptop ? click(tester, '$p-confirm') : tapInSheet(tester, '$p-confirm'));
        expect((await demoApi(tester).auditLog()).valueOrNull!.first.detail, endsWith('. Reason: Not yours'));
        if (s.confirm != null) {
          await (laptop ? click(tester, '$p-done') : tapInSheet(tester, '$p-done'));
        } else {
          await toastGone(tester);
        }
        expect(tester.takeException(), isNull);
      });
    }

    onBoth('an action that takes no post away asks for no reason', (WidgetTester tester, bool laptop) async {
      laptop ? await openDeveloperDesktop(tester) : await openDeveloperPhone(tester);
      laptop ? await go(tester, DeskSection.students) : await openSection(tester, DashSection.students);
      await typeIn(tester, 'dash-students-search', 'moshe');
      laptop ? await click(tester, 'dash-students-search-go') : await scrollAndTap(tester, 'dash-students-search-go');
      laptop ? await click(tester, 'dash-student-close-s1') : await scrollAndTap(tester, 'dash-student-close-s1');
      expect(keyed('dash-close-title'), findsOneWidget);
      expect(keyed('dash-close-reason'), findsNothing);
      expect(laptop ? deskButtonIsOn(tester, 'dash-close-confirm') : mainButtonIsOn(tester, 'dash-close-confirm'),
          isTrue);
    });

    onBoth('a refusal about the reason stands under the box, and goes when the reason is typed again', (
      WidgetTester tester,
      bool laptop,
    ) async {
      laptop ? await openDeveloperDesktop(tester) : await openDeveloperPhone(tester);
      String? refused;
      final BuildContext page = tester.element(keyed(laptop ? 'desk-page-title' : 'title-pill').last);
      showDashActionSheet<bool>(
        page,
        title: 'Take it down?',
        lines: const <String>['It leaves at once.'],
        confirmLabel: 'Take down',
        keyPrefix: 'dash-try',
        reasonReader: listingReasonReaderWords,
        onConfirm: (String _, String reason) async {
          refused = reason;
          return const AdminRefused<bool>(
            AdminProblem(AdminProblemKind.invalid, 'Say it another way.', field: reasonField),
          );
        },
      ).ignore();
      await tester.pumpAndSettle();
      await typeIn(tester, 'dash-try-reason', '  Not \n yours ');
      await tapInSheet(tester, 'dash-try-confirm');
      expect(refused, 'Not yours', reason: 'handed over tidied');
      expect(find.descendant(of: keyed('dash-try-reason-problem'), matching: find.text('Say it another way.')),
          findsOneWidget);
      expect(keyed('dash-try-problem'), findsNothing, reason: 'said once');
      expect(keyed('dash-try-reason-reader'), findsNothing);
      await typeIn(tester, 'dash-try-reason', 'Not his');
      expect(keyed('dash-try-reason-problem'), findsNothing);
      expect(textOf(tester, 'dash-try-reason-reader'), listingReader);
    });
  });

  group('Enter on a laptop (A5.1)', () {
    for (final ReasonSheet s in sixSheets) {
      testOnDesktop('${s.name}: Enter in the reason\'s box does not press the main button', (
        WidgetTester tester,
      ) async {
        await openDeveloperDesktop(tester);
        await openSheet(tester, s, laptop: true);
        final String p = s.prefix;
        if (s.confirm case final String typed) await typeIn(tester, '$p-typed', typed);
        await tester.tap(keyed('$p-reason'));
        await typeIn(tester, '$p-reason', 'The photos are');
        expect(deskButtonIsOn(tester, '$p-confirm'), isTrue);
        final int logged = (await demoApi(tester).auditLog()).valueOrNull!.length;
        for (final LogicalKeyboardKey key in <LogicalKeyboardKey>[
          LogicalKeyboardKey.enter,
          LogicalKeyboardKey.numpadEnter,
        ]) {
          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
        }
        expect(keyed('$p-title'), findsOneWidget, reason: 'the question is still open');
        expect((await demoApi(tester).auditLog()).valueOrNull!.length, logged, reason: 'nothing was done');
      });
    }

    testOnDesktop('the reason\'s box has the keyboard first; Enter in the title\'s box still presses the button', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      final ReasonSheet s = sixSheets[1];
      await openSheet(tester, s, laptop: true);
      tester.testTextInput.enterText('The photos are not of this lamp.');
      await tester.pumpAndSettle();
      expect(typedIn(tester, '${s.prefix}-reason'), 'The photos are not of this lamp.');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      tester.testTextInput.enterText(s.confirm!);
      await tester.pumpAndSettle();
      expect(typedIn(tester, '${s.prefix}-typed'), s.confirm, reason: 'one Tab from the reason to the title');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(keyed('${s.prefix}-done'), findsOneWidget);
    });
  });

  group('on an iPhone SE with the keyboard up (A5.1)', () {
    // 375 by 667. The second is what Safari leaves: its address and the bar over the keyboard take room too.
    for (final (String name, double keyboard, GlassMode mode) in <(String, double, GlassMode)>[
      ('a keyboard of 300', 300, GlassMode.solid),
      ('Safari\'s bars over the keyboard', 361, GlassMode.solid),
      ('a keyboard of 300, on glass', 300, GlassMode.frosted),
    ]) {
      for (final ReasonSheet s in sixSheets) {
        testOnPhone('$name, ${s.name}: the box, its line and its count are whole, and so is what is pressed next', (
          WidgetTester tester,
        ) async {
          await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow, mode: mode);
          tester.view.physicalSize = const Size(375, 667) * phonePixelRatio;
          tester.view.padding = const FakeViewPadding(top: 20 * phonePixelRatio);
          tester.view.viewPadding = tester.view.padding;
          await tester.pumpAndSettle();
          await openDeveloperEntry(tester);
          await openSheet(tester, s, laptop: false);
          final String p = s.prefix;

          final List<String> buttons = <String>['$p-confirm', '$p-cancel'];

          /// Expects every one of [keys] whole in what shows of the sheet, down to the keyboard: the two buttons, which
          /// stay under its scrolling part; anything else in that part, under the points its words fade out over (16, and
          /// 8 where the keyboard leaves little room).
          void expectWhole(List<String> keys, {double covered = 0}) {
            final Rect whole = tester.getRect(keyed('dash-sheet-fade'));
            final double keyboardTop = 667 - covered;
            final double fade = covered == 0 || (keyboard == 300 && mode == GlassMode.solid) ? AppSpace.s16 : AppSpace.s8;
            for (final String key in keys) {
              final Rect it = tester.getRect(keyed(key));
              final double floor = buttons.contains(key) || whole.bottom > keyboardTop ? keyboardTop : whole.bottom;
              expect(it.top, greaterThanOrEqualTo(whole.top + fade - 0.5), reason: key);
              expect(it.bottom, lessThanOrEqualTo(floor + 0.5), reason: key);
            }
          }

          // At rest, a sheet that ends right after the reason is as tall as what is on it: nothing to scroll to.
          if (s.confirm == null) expectWhole(<String>['$p-title', '$p-reason', '$p-reason-reader', ...buttons]);

          await tester.ensureVisible(keyed('$p-reason'));
          await tester.pumpAndSettle();
          await tester.tap(keyed('$p-reason'));
          tester.view.viewInsets = FakeViewPadding(bottom: keyboard * phonePixelRatio);
          await tester.pumpAndSettle();
          await typeIn(tester, '$p-reason', 'The photos are not of this item');
          expectWhole(
            <String>['$p-reason', '$p-reason-reader', '$p-reason-count', ...buttons],
            covered: keyboard,
          );

          if (s.confirm case final String typed) {
            // The title is typed next: its box and the buttons under it.
            await tester.ensureVisible(keyed('$p-typed'));
            await tester.pumpAndSettle();
            await tester.tap(keyed('$p-typed'));
            await typeIn(tester, '$p-typed', typed);
            expectWhole(<String>['$p-typed', ...buttons], covered: keyboard);
          }
          expect(mainButtonIsOn(tester, '$p-confirm'), isTrue);
          await tester.tap(keyed('$p-confirm'));
          tester.view.viewInsets = FakeViewPadding.zero;
          await tester.pumpAndSettle();
          expect((await demoApi(tester).auditLog()).valueOrNull!.first.detail,
              endsWith('. Reason: The photos are not of this item'));
          await toastGone(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('the rating sheet (A5.3)', () {
    onBoth('it says, under its quote, not to name the student who reported the rating', (
      WidgetTester tester,
      bool laptop,
    ) async {
      laptop ? await openDeveloperDesktop(tester) : await openDeveloperPhone(tester);
      laptop ? await go(tester, DeskSection.ratings) : await openSection(tester, DashSection.ratings);
      const String remove = 'dash-rating-remove-rating-29';
      laptop ? await click(tester, remove) : await scrollAndTap(tester, remove);
      expect(
        find.text('It will no longer be shown or counted. Do not name the student who reported\u00A0it.'),
        findsOneWidget,
      );
    });
  });
}
