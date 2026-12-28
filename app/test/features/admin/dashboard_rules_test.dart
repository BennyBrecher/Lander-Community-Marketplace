// The developer dashboard's Rules page, in both layouts, against the demo stand-in's rules: the groups, each
// rule's value, default and range, the edit form with its check before anything is sent, and "Back to default".
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_words.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

const String bookmarking = 'interest.bookmark_points';
const String fading = 'interest.half_life_days';
const String keeping = 'retention.unlisted_days';

Future<RuleRow> ruleNow(WidgetTester tester, String key) async =>
    (await demoApi(tester).rules()).valueOrNull!.firstWhere((RuleRow r) => r.key == key);

void main() {
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  group('the words', () {
    const RuleRow points = RuleRow(
      key: bookmarking,
      group: 'Interest scoring',
      label: 'Bookmarking',
      help: '',
      kind: RuleKind.decimal,
      unit: 'points',
      value: '3',
      defaultValue: '3',
      min: 0,
      max: 20,
      changed: false,
    );
    const RuleRow days = RuleRow(
      key: keeping,
      group: 'Keeping posts',
      label: 'Keeping an unlisted post',
      help: '',
      kind: RuleKind.days,
      unit: 'days',
      value: '30',
      defaultValue: '30',
      min: 1,
      max: 365,
      changed: false,
    );

    test('a value with its unit, the range, and the refusal as the server words it', () {
      expect(ruleAmountWords('3', 'points'), '3 points');
      expect(ruleAmountWords('1', 'points'), '1 point');
      expect(ruleAmountWords('1', 'days'), '1 day');
      expect(ruleAmountWords('2.5', 'points'), '2.5 points');
      expect(ruleRangeWords(points), '0 to 20');
      expect(ruleRangeWords(days), '1 to 365');
      expect(ruleRefusalWords(points), 'Bookmarking takes a number from 0 to 20.');
      expect(ruleRefusalWords(days), 'Keeping an unlisted post takes a whole number of days from 1 to 365.');
    });

    test('what a rule takes: a decimal takes a point, days do not, and nothing outside the range', () {
      expect(ruleNumberFrom(points, ' 2.5 '), 2.5);
      expect(ruleNumberFrom(points, '20'), 20);
      expect(ruleNumberFrom(points, '20.1'), isNull);
      expect(ruleNumberFrom(points, '-1'), isNull);
      expect(ruleNumberFrom(points, 'lots'), isNull);
      expect(ruleNumberFrom(points, ''), isNull);
      expect(ruleNumberFrom(days, '45'), 45);
      expect(ruleNumberFrom(days, '45.5'), isNull);
      expect(ruleNumberFrom(days, '0'), isNull);
      expect(ruleNumberFrom(days, '366'), isNull);
    });
  });

  group('on a phone', () {
    testOnPhone('a card for each of the server\'s groups; each rule says its value, default and range', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.rules);
      expect(find.byKey(const Key('dash-rules-group-0')), findsOneWidget);
      expect(find.byKey(const Key('dash-rules-group-1'), skipOffstage: false), findsOneWidget);
      expect(find.text('INTEREST SCORING'), findsOneWidget);
      expect(textOf(tester, 'dash-rule-value:interest.view_points'), '1 point');
      expect(textOf(tester, 'dash-rule-value:$bookmarking'), '3 points');
      expect(find.text('Default 3 points · allowed 0 to 20'), findsOneWidget);
      expect(
        find.text('Points gained when a student bookmarks a listing or a service in the category.'),
        findsOneWidget,
      );
      await scrollTo(tester, find.byKey(const Key('dash-rule:$keeping')));
      expect(textOf(tester, 'dash-rule-value:$keeping'), '30 days');
      expect(find.text('Default 30 days · allowed 1 to 365'), findsNWidgets(2), reason: 'both rules counted in days');
    });

    testOnPhone('editing: a number outside the range is said before anything is sent; a good one is saved', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.rules);
      await scrollAndTap(tester, 'dash-rule-edit:$bookmarking');
      expect(textOf(tester, 'dash-rule-form-title'), 'Bookmarking');
      expect(textOf(tester, 'dash-rule-range'), 'A number from 0 to 20. The default is 3 points.');
      expect(typedIn(tester, 'dash-rule-number'), '3');
      expect(
        tester.widget<DashAction>(find.byKey(const Key('dash-rule-reset'))).onTap,
        isNull,
        reason: 'it is at its default',
      );

      await typeIn(tester, 'dash-rule-number', '21');
      await tapInSheet(tester, 'dash-rule-submit');
      expect(find.widgetWithText(ErrorLine, 'Bookmarking takes a number from 0 to 20.'), findsOneWidget);
      expect((await ruleNow(tester, bookmarking)).changed, isFalse);
      expect((await demoApi(tester).auditLog()).valueOrNull, isEmpty, reason: 'nothing was sent');

      await typeIn(tester, 'dash-rule-number', '2.5');
      expect(find.byType(ErrorLine), findsNothing, reason: 'typing again clears the sentence');
      await tapInSheet(tester, 'dash-rule-submit');
      expect(find.byKey(const Key('dash-rule-form-title')), findsNothing);
      expect(find.text('"Bookmarking" is now 2.5 points.'), findsOneWidget);
      expect(textOf(tester, 'dash-rule-value:$bookmarking'), '2.5 points');
      expect(chipWords(tester, 'dash-rule-changed:$bookmarking'), 'Changed');
      expect(find.text('By lcm.developer, just now'), findsOneWidget);

      // Back to default forgets the change.
      await toastGone(tester);
      await scrollAndTap(tester, 'dash-rule-edit:$bookmarking');
      await tapInSheet(tester, 'dash-rule-reset');
      expect(find.text('"Bookmarking" is back at its default, 3 points.'), findsOneWidget);
      expect(textOf(tester, 'dash-rule-value:$bookmarking'), '3 points');
      expect(find.byKey(const Key('dash-rule-changed:$bookmarking')), findsNothing);
    });
  });

  group('in a laptop window', () {
    testOnDesktop(
      'Rules is its own page in the rail: a table for each group, with every column the phone has in words',
      (WidgetTester tester) async {
        await openDeveloperDesktop(tester);
        await go(tester, DeskSection.rules);
        expect(pageTitle(tester), 'Rules');
        // Four groups: the Meals rule of 2026-12-20 went with the trade's 30-minute switch.
        expect(find.byType(DeskTable<RuleRow>), findsNWidgets(4));
        expect(find.text('Interest scoring'), findsOneWidget);
        expect(find.text('Keeping posts'), findsOneWidget);
        expect(find.text('Ratings'), findsWidgets);
        expect(rowIds(tester, 'dash-rule:'), <String>[
          'interest.view_points',
          bookmarking,
          'interest.conversation_points',
          'interest.bid_points',
          'interest.request_post_points',
          fading,
          keeping,
          'looking_for.expiry_warning_days',
          'cleanup.deletes_on',
          'ratings.spotlight_min_ratings',
          'staff.invite_days',
        ]);
        final Finder row = find.byKey(const Key('dash-rule:$fading'));
        for (final String words in <String>['How fast interest fades', '30 days', '1 to 365', 'At its default']) {
          expect(
            find.descendant(of: row, matching: find.text(words)),
            findsWidgets,
            reason: words,
          );
        }
        expect(
          find.descendant(
            of: row,
            matching: find.text(
              "After this many days without new points, a student's interest in a category counts half as much.",
            ),
          ),
          findsOneWidget,
        );
      },
    );

    testOnDesktop('editing in a dialog: the keyboard is in the box, Enter saves, and the row says who changed it', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.rules);
      await click(tester, 'dash-rule-edit:$fading');
      expect(textOf(tester, 'dash-rule-form-title'), 'How fast interest fades');
      expect(textOf(tester, 'dash-rule-range'), 'A whole number of days from 1 to 365. The default is 30 days.');

      await typeIn(tester, 'dash-rule-number', '7.5');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(ErrorLine, 'How fast interest fades takes a whole number of days from 1 to 365.'),
        findsOneWidget,
      );
      await typeIn(tester, 'dash-rule-number', '45');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dash-rule-form-title')), findsNothing);
      expect(textOf(tester, 'dash-rule-value:$fading'), '45 days');
      final Finder row = find.byKey(const Key('dash-rule:$fading'));
      expect(find.descendant(of: row, matching: find.text('By lcm.developer, just now')), findsOneWidget);
      expect(chipWords(tester, 'dash-rule-changed:$fading'), 'Changed');
      expect((await ruleNow(tester, fading)).value, '45');

      await toastGone(tester);
      await click(tester, 'dash-rule-edit:$fading');
      expect(typedIn(tester, 'dash-rule-number'), '45');
      await click(tester, 'dash-rule-reset');
      expect(textOf(tester, 'dash-rule-value:$fading'), '30 days');
      expect(find.descendant(of: row, matching: find.text('At its default')), findsOneWidget);

      await toastGone(tester);
      await go(tester, DeskSection.log);
      expect(find.text('Changed a rule'), findsOneWidget);
      expect(find.text('Put a rule back to its default'), findsOneWidget);
      expect(
        find.text('Changed "How fast interest fades" (interest.half_life_days) from 30 to 45 days.'),
        findsOneWidget,
      );
    });

    testOnDesktop('the two tables fit a small laptop window', (WidgetTester tester) async {
      await openDeveloperDesktop(tester, size: const Size(1024, 768));
      await go(tester, DeskSection.rules);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('dash-rule-edit:$keeping'), skipOffstage: false), findsOneWidget);
    });
  });
}
