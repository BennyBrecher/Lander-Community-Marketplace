// The dashboards' words since the test-data college got its name: "Test-data college" wherever the dashboard used
// to say "Demo college", the practice-copy strip across the top of both dashboards in the demo build, what Load and
// Clear do in a practice copy, and "Every developer gets an email about this." on each action the server emails
// about. Both layouts.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/admin/data/admin_api.dart';
import 'package:lcm/features/admin/data/admin_words.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_practice.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/admin/presentation/dashboard_sheets.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

const String strip =
    'Practice copy. Every name and number on this dashboard is made up, and no button reaches the live site.';

String stripWords(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('dash-practice-words'))).textSpan!.toPlainText();

void main() {
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  test('the names: the section, the typed words, the log, and the college itself', () {
    expect(DashSection.demo.label, 'Test-data college');
    expect(DeskSection.demo.label, 'Test-data college');
    expect(clearDemoWord, 'clear test data');
    expect(demoCollegeName, 'LCM Test Data College');
    expect(auditActionWords('demo.populate'), 'Loaded the test-data college');
    expect(auditActionWords('demo.clear'), 'Cleared the test-data college');
    expect(developersEmailedWords, 'Every developer gets an email about this.');
    expect('$practiceCopyLead $practiceCopyWords', strip);
  });

  group('on a phone', () {
    testOnPhone('the practice strip is across the top of the developer dashboard, on every section', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      expect(stripWords(tester), strip);
      final Rect bar = tester.getRect(find.byKey(const Key('dash-practice-strip')));
      expect(bar.top, 0);
      expect(bar.width, phoneSize.width);
      expect(
        tester.getRect(find.byKey(const Key('title-pill'))).top,
        greaterThan(bar.bottom),
        reason: 'the header sits under it',
      );
      await openSection(tester, DashSection.listings);
      expect(find.byKey(const Key('dash-practice-strip')), findsOneWidget);
      // Leaving the dashboard leaves the strip behind: the rest of the practice app says "demo" in its own ways.
      await tapKey(tester, 'page-back');
      expect(find.byKey(const Key('dash-practice-strip')), findsNothing);
    });

    testOnPhone('and across the top of the staff dashboard', (WidgetTester tester) async {
      await openStaffPhone(tester);
      expect(stripWords(tester), strip);
    });

    testOnPhone('the Test-data college section: its name, what Load and Clear do here, and the words to type', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      expect(find.text('Demo college'), findsNothing);
      await openSection(tester, DashSection.demo);
      expect(find.text('TEST-DATA COLLEGE'), findsOneWidget, reason: "the card's label");
      expect(
        find.text(
          'In this practice copy, Load adds one more made-up college with the sample listings, and Clear removes it.',
        ),
        findsOneWidget,
      );
      expect(find.text('The test-data college has not been created yet.'), findsOneWidget);
      await scrollAndTap(tester, 'dash-demo-load');
      expect(find.text('Load the test-data college?'), findsOneWidget);
      expect(find.text(developersEmailedWords), findsNothing, reason: 'loading is not emailed about');
      await tapInSheet(tester, 'dash-demo-load-confirm');
      expect(find.text('LCM Test Data College'), findsOneWidget);

      await toastGone(tester);
      await scrollAndTap(tester, 'dash-demo-clear');
      expect(find.text('Clear the test-data college?'), findsOneWidget);
      expect(textOf(tester, 'dash-demo-clear-type-this'), 'clear test data');
      expect(find.text(developersEmailedWords), findsOneWidget);
      await typeIn(tester, 'dash-demo-clear-typed', 'clear demo');
      expect(mainButtonIsOn(tester, 'dash-demo-clear-confirm'), isFalse, reason: 'the old words no longer do');
      await typeIn(tester, 'dash-demo-clear-typed', 'clear test data');
      await tapInSheet(tester, 'dash-demo-clear-confirm');
      expect(find.text('The test-data college is empty.'), findsOneWidget);

      // Its made-up sellers and the college itself are marked with the same name.
      await toastGone(tester);
      await demoApi(tester).populateDemo();
      await openSection(tester, DashSection.colleges);
      await scrollTo(tester, find.byKey(const Key('dash-college-demo')));
      expect(
        find.descendant(of: find.byKey(const Key('dash-college-demo')), matching: find.text('Test-data college')),
        findsOneWidget,
      );
      await openSection(tester, DashSection.students);
      await scrollAndTap(tester, 'dash-students-college-demo');
      expect(chipWords(tester, 'dash-student-seed-seed-1'), 'Test-data seller');
    });

    testOnPhone('each question the server emails every developer about says so; the others do not', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);

      Future<void> opens(DashSection section, String action, String cancel, {required bool emailed}) async {
        await openSection(tester, section);
        await scrollAndTap(tester, action);
        expect(find.text(developersEmailedWords), emailed ? findsOneWidget : findsNothing, reason: action);
        await tapInSheet(tester, cancel);
      }

      await opens(DashSection.aws, 'dash-database-stop', 'dash-stop-cancel', emailed: true);
      await opens(DashSection.aws, 'dash-database-snapshot', 'dash-snapshot-cancel', emailed: false);
      await opens(DashSection.students, 'dash-student-role-developer-s2', 'dash-role-cancel', emailed: true);
      await opens(DashSection.students, 'dash-student-close-s2', 'dash-close-cancel', emailed: true);
      await opens(DashSection.students, 'dash-student-delete-s2', 'dash-delete-student-cancel', emailed: true);
      await opens(DashSection.listings, 'dash-listing-unlist-item-1', 'dash-unlist-cancel', emailed: false);
      await opens(DashSection.listings, 'dash-listing-delete-item-1', 'dash-delete-listing-cancel', emailed: true);
      await opens(DashSection.services, 'dash-service-delete-svc-1', 'dash-delete-service-cancel', emailed: true);
      await opens(DashSection.requests, 'dash-request-close-req-1', 'dash-close-request-cancel', emailed: false);
      await opens(DashSection.requests, 'dash-request-delete-req-1', 'dash-delete-request-cancel', emailed: true);
      // The sign-in that never became a profile is far down its list: found by a search first.
      await openSection(tester, DashSection.logins);
      await typeIn(tester, 'dash-logins-search', 'new.signup');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await scrollAndTap(tester, 'dash-login-remove-kc-unfinished-1');
      expect(find.text(developersEmailedWords), findsOneWidget);
      await tapInSheet(tester, 'dash-remove-login-cancel');
      await opens(DashSection.colleges, 'dash-overall-reset', 'dash-reset-activity-cancel', emailed: true);
      await opens(
        DashSection.categories,
        'dash-category-retire:vehicles',
        'dash-retire-category-cancel',
        emailed: false,
      );

      // Reopening an account asks nothing first, so its toast carries the sentence.
      await demoApi(tester).setStudentClosed('s2', closed: true);
      await openSection(tester, DashSection.listings);
      await openSection(tester, DashSection.students);
      await scrollAndTap(tester, 'dash-student-reopen-s2');
      expect(find.textContaining(developersEmailedWords), findsOneWidget);
    });
  });

  group('in a laptop window', () {
    testOnDesktop('the practice strip runs across the whole window, above the rail and the page, on both dashboards', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      expect(stripWords(tester), strip);
      final Rect bar = tester.getRect(find.byKey(const Key('dash-practice-strip')));
      expect(bar.top, 0);
      expect(bar.left, 0);
      expect(bar.width, laptopWindow.width);
      expect(tester.getRect(find.byKey(const Key('dash-rail'))).top, bar.bottom);
      expect(tester.getRect(find.byKey(const Key('desk-page-title'))).top, greaterThan(bar.bottom));
      await go(tester, DeskSection.services);
      expect(find.byKey(const Key('dash-practice-strip')), findsOneWidget);
    });

    testOnDesktop('the staff dashboard has it too', (WidgetTester tester) async {
      await openStaffDesktop(tester);
      expect(stripWords(tester), strip);
    });

    testOnDesktop('the rail: eighteen pages in four groups, Marketplace between Records and Tools', (
      WidgetTester tester,
    ) async {
      // (That fifteen show at once in a 1440 by 900 window was looked at in a browser: a test draws text in a
      // stand-in font far wider than the real one, so it cannot measure that.)
      await openDeveloperDesktop(tester);
      // The sixteenth, College staff (2026-12-20), was not looked at in a browser that way.
      // The seventeenth, Meal menu (2026-12-20), in Marketplace.
      // The eighteenth, Majors (2026-12-28), beside Categories.
      expect(DeskSection.forDevelopers, hasLength(18));
      // The groups' headings, in the rail. ("Records" is also a tile's label on the Overview.)
      final Finder rail = find.byKey(const Key('dash-rail'));
      for (final String group in <String>['SYSTEM', 'RECORDS', 'MARKETPLACE', 'TOOLS']) {
        expect(find.descendant(of: rail, matching: find.text(group)), findsOneWidget, reason: group);
      }
      double top(String key) => tester.getTopLeft(find.byKey(Key(key), skipOffstage: false)).dy;
      final List<String> order = <String>[
        'overview',
        'health',
        'aws',
        'colleges',
        'students',
        'listings',
        'services',
        'requests',
        'review',
        'ratings',
        'logins',
        'staff',
        'categories',
        'majors',
        'mealMenu',
        'rules',
        'demo',
        'log',
      ];
      expect(<String>[for (final DeskSection s in DeskSection.forDevelopers) s.name], order);
      for (int i = 1; i < order.length; i++) {
        expect(top('dash-nav-${order[i - 1]}') < top('dash-nav-${order[i]}'), isTrue, reason: order[i]);
      }
      expect(top('dash-nav-logins') < tester.getTopLeft(find.text('MARKETPLACE')).dy, isTrue);
      expect(tester.getTopLeft(find.text('MARKETPLACE')).dy < top('dash-nav-categories'), isTrue);
      expect(top('dash-nav-rules') < tester.getTopLeft(find.text('TOOLS')).dy, isTrue);
    });

    testOnDesktop('the Test-data college page and its chip, under the new name; its dialogs say who is emailed', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      expect(find.text('Demo college'), findsNothing);
      await go(tester, DeskSection.demo);
      expect(pageTitle(tester), 'Test-data college');
      expect(find.byKey(const Key('dash-demo-practice')), findsOneWidget);
      await click(tester, 'dash-demo-load');
      await click(tester, 'dash-demo-load-confirm');
      await toastGone(tester);
      await click(tester, 'dash-demo-clear');
      expect(find.text(developersEmailedWords), findsOneWidget);
      await click(tester, 'dash-demo-clear-cancel');

      await go(tester, DeskSection.colleges);
      expect(
        find.descendant(of: find.byKey(const Key('dash-college-demo')), matching: find.text('Test-data college')),
        findsOneWidget,
      );
      await go(tester, DeskSection.aws);
      await click(tester, 'dash-database-stop');
      expect(find.text(developersEmailedWords), findsOneWidget);
    });
  });
}
