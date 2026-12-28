// The service review queue, which college staff and developers share, in both layouts: what a waiting service shows
// of itself, and turning one down, which needs a reason its owner will read.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/core/widgets/inset_chip.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_words.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/admin/presentation/dashboard_turn_down.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

Future<ServiceRow> bikeRepair(WidgetTester tester) async =>
    (await demoApi(tester).findServices(query: 'Weekend Bike Repair')).valueOrNull!.rows.single;

void main() {
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  test('a reason is measured the way the server measures it: ends cut, runs of spaces made one', () {
    expect(tidyReason('  The price   or hours\nare missing. '), 'The price or hours are missing.');
    expect(tidyReason('   '), '');
    expect(turnDownReasons, hasLength(5));
    expect(turnDownReasons.every((String r) => r.length >= 3 && r.length <= 300 && r.endsWith('.')), isTrue);
  });

  group('on a phone', () {
    testOnPhone('a waiting service shows its price, hours, area and contact note when its owner gave them', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.review);
      final Finder bikes = find.byKey(const Key('dash-review-details-svc-1'));
      for (final String words in <String>[
        'Price',
        r'$10 a flat, $15 for brakes',
        'Hours',
        'Sundays, 10 AM to 2 PM',
        'Area',
        'Outside the dorm',
        'Contact',
        'Message me here first',
      ]) {
        expect(
          find.descendant(of: bikes, matching: find.text(words)),
          findsOneWidget,
          reason: words,
        );
      }
      // One whose owner gave only a price shows only that.
      final Finder resumes = find.byKey(const Key('dash-review-details-svc-2'));
      expect(find.descendant(of: resumes, matching: find.text(r'$8 a page')), findsOneWidget);
      expect(find.descendant(of: resumes, matching: find.text('Hours')), findsNothing);
    });

    testOnPhone('college staff turn a service down: the button waits for a reason, a common one fills the box and '
        'stays editable, and the owner\'s copy keeps it', (WidgetTester tester) async {
      await openStaffPhone(tester);
      await scrollAndTap(tester, 'dash-review-reject-svc-1');
      expect(textOf(tester, 'dash-turn-down-title'), 'Turn down Weekend Bike Repair?');
      expect(
        textOf(tester, 'dash-turn-down-reader'),
        'The student sees this reason on their service. They can edit the service and send it again.',
      );
      expect(textOf(tester, 'dash-turn-down-count'), '0 of 300');
      expect(mainButtonIsOn(tester, 'dash-turn-down-confirm'), isFalse, reason: 'no reason yet');
      for (int i = 0; i < turnDownReasons.length; i++) {
        expect(tester.widget<InsetChip>(find.byKey(Key('dash-turn-down-common-$i'))).label, turnDownReasons[i]);
      }

      // Two characters are not a reason.
      await typeIn(tester, 'dash-turn-down-reason', 'no');
      expect(textOf(tester, 'dash-turn-down-count'), '2 of 300');
      expect(mainButtonIsOn(tester, 'dash-turn-down-confirm'), isFalse);

      // One tap fills the box; it can be added to.
      await tapInSheet(tester, 'dash-turn-down-common-2');
      expect(typedIn(tester, 'dash-turn-down-reason'), 'The price or hours are missing.');
      expect(textOf(tester, 'dash-turn-down-count'), '31 of 300');
      expect(mainButtonIsOn(tester, 'dash-turn-down-confirm'), isTrue);
      await typeIn(tester, 'dash-turn-down-reason', 'The price or hours are missing. Say what a brake job costs.');
      expect(textOf(tester, 'dash-turn-down-count'), '59 of 300');

      await tapInSheet(tester, 'dash-turn-down-confirm');
      expect(find.byKey(const Key('dash-turn-down-title')), findsNothing, reason: 'the sheet closed');
      expect(find.text('Weekend Bike Repair was turned down. Its owner sees your reason.'), findsOneWidget);
      expect(find.byKey(const Key('dash-review-svc-1')), findsNothing);
    });

    testOnPhone('a reason that is too long cannot be sent, and the count says so in red', (WidgetTester tester) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.review);
      await scrollAndTap(tester, 'dash-review-reject-svc-1');
      await typeIn(tester, 'dash-turn-down-reason', 'x' * 301);
      expect(textOf(tester, 'dash-turn-down-count'), '301 of 300');
      expect(mainButtonIsOn(tester, 'dash-turn-down-confirm'), isFalse);
      await typeIn(tester, 'dash-turn-down-reason', 'x' * 300);
      expect(mainButtonIsOn(tester, 'dash-turn-down-confirm'), isTrue);
      await tapInSheet(tester, 'dash-turn-down-cancel');
      expect((await bikeRepair(tester)).state, ServiceState.pendingReview, reason: 'cancelled: nothing decided');
    });

    testOnPhone("a refusal from the server shows in the sheet, in the server's own sentence, and the sheet stays", (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.review);
      await scrollAndTap(tester, 'dash-review-reject-svc-1');
      // Someone else decides it while the sheet is open.
      expect(await demoApi(tester).decideService('svc-1', approve: true), isNull);
      await tapInSheet(tester, 'dash-turn-down-common-0');
      await tapInSheet(tester, 'dash-turn-down-confirm');
      expect(find.widgetWithText(ErrorLine, 'This service was already\u00A0reviewed.'), findsOneWidget);
      expect(find.byKey(const Key('dash-turn-down-title')), findsOneWidget);
      expect(mainButtonIsOn(tester, 'dash-turn-down-confirm'), isFalse, reason: 'trying again would change nothing');
    });
  });

  group('in a laptop window', () {
    testOnDesktop('the table shows each waiting service\'s details under its description', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.review);
      final Finder row = find.byKey(const Key('dash-review-svc-1'));
      expect(find.descendant(of: row, matching: find.text('Sundays, 10 AM to 2 PM')), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text('Message me here first')), findsOneWidget);
      expect(find.byKey(const Key('dash-review-details-svc-2')), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key('dash-review-svc-3')), matching: find.text('The lobby')),
        findsOneWidget,
      );
    });

    testOnDesktop('Turn down is a dialog: the keyboard is in the reason box, a common reason is one click, and the '
        'turned-down service keeps the reason', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.review);
      await click(tester, 'dash-review-reject-svc-1');
      expect(textOf(tester, 'dash-turn-down-title'), 'Turn down Weekend Bike Repair?');
      expect(deskButtonIsOn(tester, 'dash-turn-down-confirm'), isFalse);
      // The box has the keyboard from the start: typing goes into it.
      final EditableText box = tester.widget<EditableText>(
        find.descendant(of: find.byKey(const Key('dash-turn-down-reason')), matching: find.byType(EditableText)),
      );
      expect(box.focusNode.hasFocus, isTrue);

      await click(tester, 'dash-turn-down-common-1');
      expect(typedIn(tester, 'dash-turn-down-reason'), 'The description needs more detail.');
      expect(textOf(tester, 'dash-turn-down-count'), '34 of 300');
      expect(deskButtonIsOn(tester, 'dash-turn-down-confirm'), isTrue);
      await click(tester, 'dash-turn-down-confirm');
      expect(find.byKey(const Key('dash-turn-down-title')), findsNothing);
      expect(find.byKey(const Key('dash-review-svc-1')), findsNothing);
      expect(chipWords(tester, 'dash-nav-review-count'), '2', reason: 'the number in the rail follows');

      final ServiceRow bikes = await bikeRepair(tester);
      expect(bikes.state, ServiceState.rejected);
      expect(bikes.reviewNote, 'The description needs more detail.');
      // And the Services page shows it in the row.
      await toastGone(tester);
      await go(tester, DeskSection.services);
      expect(textOf(tester, 'dash-service-reason-svc-1'), 'Turned down: The description needs more detail.');
      await go(tester, DeskSection.log);
      expect(find.text('Turned down "Weekend Bike Repair": The description needs more detail.'), findsOneWidget);
    });

    testOnDesktop('college staff get the same dialog on their review page', (WidgetTester tester) async {
      await openStaffDesktop(tester);
      await click(tester, 'dash-review-reject-svc-2');
      expect(textOf(tester, 'dash-turn-down-title'), 'Turn down Resume Proofreading?');
      await click(tester, 'dash-turn-down-common-4');
      await click(tester, 'dash-turn-down-confirm');
      expect(find.byKey(const Key('dash-review-svc-2')), findsNothing);
      expect(chipWords(tester, 'dash-nav-review-count'), '1');
    });
  });
}
