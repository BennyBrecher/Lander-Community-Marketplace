// A student's business dashboard (features/businesses/presentation/business_dashboard_*.dart), on a pretend phone
// and in a pretend laptop window: the practice sign-in and the way in from Account, every page of the dashboard,
// every state a service can be in, the "Needs you" list, Delete (and that Account, the Service Hub and the dashboard
// agree afterwards), the empty state, and what the page says while it loads and when it cannot.
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/util/words.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_all_time.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/core/widgets/empty_state.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/core/widgets/inset_chip.dart';
import 'package:lcm/core/widgets/rating_line.dart';
import 'package:lcm/features/admin/presentation/admin_screen.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/demo_my_business.dart';
import 'package:lcm/features/businesses/data/my_business.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/my_business_words.dart';
import 'package:lcm/features/businesses/data/service_draft.dart';
import 'package:lcm/features/businesses/data/service_writes.dart';
import 'package:lcm/features/businesses/presentation/business_dashboard_cards.dart';
import 'package:lcm/features/businesses/presentation/business_dashboard_desktop.dart';
import 'package:lcm/features/businesses/presentation/business_dashboard_screen.dart';
import 'package:lcm/features/businesses/presentation/service_form_screen.dart';
import 'package:lcm/features/messages/presentation/conversation_screen.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

/// The dashboard's answer, as the running app holds it.
MyBusiness business(WidgetTester tester) => containerOf(tester).read(myBusinessProvider)!.businessOrNull!;

/// The label and the value of the fact row with [key].
List<String?> factOf(WidgetTester tester, String key) => <String?>[
      for (final Element e
          in find.descendant(of: find.byKey(Key(key), skipOffstage: false), matching: find.byType(Text)).evaluate())
        (e.widget as Text).data,
    ];

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

/// The words of the Text with [key], wherever it is on the page.
String wordsOf(WidgetTester tester, String key) => tester.widget<Text>(keyed(key)).data!;

String chipOf(WidgetTester tester, String key) => tester.widget<DashChip>(keyed(key)).words;

/// The keys on the page that start with [prefix], top to bottom.
List<String> keysStarting(WidgetTester tester, String prefix) => <String>[
      for (final String id in rowIds(tester, prefix)) '$prefix$id',
    ];

/// The services, in the order the dashboard lists them: newest first.
const List<String> serviceIds = <String>['p03', 'p02', 'p01', 'p04'];

/// What "Needs you" must hold for the demo business owner, in order, on either layout.
const List<String> needKeys = <String>[
  'biz-need-reply-chat-demo-4',
  'biz-need-reply-chat-demo-3',
  'biz-need-notApproved-p02',
  'biz-need-unlisted-p04',
  'biz-need-waiting-p03',
];

/// A dashboard service that answers what a test tells it to, and counts how often it was asked.
class _FakeApi implements MyBusinessApi {
  _FakeApi(this.answer);

  FutureOr<MyBusinessAnswer> Function() answer;
  int loads = 0;

  @override
  Future<MyBusinessAnswer> load() async {
    loads += 1;
    return answer();
  }

  @override
  Future<MyBusinessHistoryAnswer> history({String? serviceId}) async =>
      const MyBusinessHistoryNotLoaded(MyBusinessProblem(MyBusinessProblemKind.failed, "Didn't go through."));

  @override
  Future<MyBusinessProblem?> delist(String serviceId) async => null;
}

/// The demo's own dashboard service, except that every all-time history it is asked for waits until the test lets
/// it go: with the demo's own answer, or with one the test gives.
class _HeldHistory implements MyBusinessApi {
  _HeldHistory(this._demo);

  final MyBusinessApi _demo;

  /// Every history asked for, in order: for which service, and the answer still to give.
  final List<({String? serviceId, Completer<MyBusinessHistoryAnswer> answer})> asked =
      <({String? serviceId, Completer<MyBusinessHistoryAnswer> answer})>[];

  @override
  Future<MyBusinessAnswer> load() => _demo.load();

  @override
  Future<MyBusinessProblem?> delist(String serviceId) => _demo.delist(serviceId);

  @override
  Future<MyBusinessHistoryAnswer> history({String? serviceId}) {
    final Completer<MyBusinessHistoryAnswer> answer = Completer<MyBusinessHistoryAnswer>();
    asked.add((serviceId: serviceId, answer: answer));
    return answer.future;
  }

  /// The demo's own answer to the [i]th question.
  Future<MyBusinessHistory> demoAnswer(int i) async =>
      ((await _demo.history(serviceId: asked[i].serviceId)) as MyBusinessHistoryLoaded).history;

  /// Lets the [i]th question have the demo's own answer.
  Future<void> answer(int i) async => asked[i].answer.complete(MyBusinessHistoryLoaded(await demoAnswer(i)));
}

/// The dashboard's service as [_HeldHistory], for a test that put one in with [_holdHistory].
_HeldHistory _held(WidgetTester tester) => containerOf(tester).read(myBusinessApiProvider) as _HeldHistory;

final Override _holdHistory = myBusinessApiProvider.overrideWith((Ref ref) => _HeldHistory(DemoMyBusinessApi(ref)));

/// The all-time history the demo gives for [serviceId] (null: every service together).
Future<MyBusinessHistory> _demoHistory(WidgetTester tester, [String? serviceId]) async =>
    ((await containerOf(tester).read(myBusinessApiProvider).history(serviceId: serviceId)) as MyBusinessHistoryLoaded)
        .history;

/// Taps [key] when what it starts shows a spinner, which never comes to rest: half a second of frames instead.
Future<void> _pressWhileLoading(WidgetTester tester, String key) async {
  await tester.tap(keyed(key));
  await pumpFor(tester, const Duration(milliseconds: 500));
}

/// The sum of a chart's values.
int _sum(List<int> values) => values.fold<int>(0, (int a, int v) => a + v);

/// Opens the business dashboard while its answer is still on its way. The "loading" spinner never comes to rest, so
/// this draws a second of frames instead of waiting for stillness.
Future<void> openWhileLoading(WidgetTester tester) async {
  unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.business));
  await pumpFor(tester, const Duration(seconds: 1));
}

const ServiceDraft _newService = ServiceDraft(
  name: 'Tie Knots for Interviews',
  category: BusinessCategory.tailoring,
  description: 'A neat knot tied for you before an interview or a wedding.',
  priceNote: r'$2 a knot',
  hours: 'Mornings',
  area: 'Dorm lobby',
);

void main() {
  group('the ways in', () {
    testOnPhone('"Try the demo" → Business owner → Account → "Business dashboard", with what is on it in one line', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, clock: () => dashNow);
      await tapKey(tester, 'login-demo');
      expect(find.text('Business owner'), findsOneWidget);
      expect(find.text('A Lander student who runs services: sees the business dashboard.'), findsOneWidget);
      // After the student and before the staff.
      final double owner = tester.getTopLeft(find.byKey(const Key('demo-sign-in-$demoOwnerId'))).dy;
      expect(owner, greaterThan(tester.getTopLeft(find.byKey(const Key('demo-sign-in-$demoStudentId'))).dy));
      expect(owner, lessThan(tester.getTopLeft(find.byKey(const Key('demo-sign-in-$demoStaffId'))).dy));

      await tapKey(tester, 'demo-sign-in-$demoOwnerId');
      expect(titlePill('Home'), findsOneWidget, reason: 'a student, so the student app');
      expect(containerOf(tester).read(currentAccountProvider)!.displayName, 'Noam Sternberg');

      await tapKey(tester, 'shell-account');
      expect(find.byKey(const Key('account-business-owner')), findsOneWidget, reason: 'one service is approved');
      final Finder row = find.byKey(const Key('account-business-dashboard'));
      await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
      expect(find.descendant(of: row, matching: find.text('Business dashboard')), findsOneWidget);
      // The count is of the rows listed under it (p04, unlisted, is counted apart: it is only on the dashboard).
      expect(
        wordsOf(tester, 'account-business-dashboard-summary'),
        '3 services, and 1 unlisted. 2 chats waiting for your reply.',
      );
      // The first row of the panel: above Create Service and above the services themselves.
      final double at = tester.getTopLeft(row).dy;
      expect(at, lessThan(tester.getTopLeft(keyed('account-create-service')).dy));
      expect(at, lessThan(tester.getTopLeft(keyed('account-service-p03')).dy));
      // The rows that were there before are all still there (an unlisted service stays off this list).
      for (final String id in <String>['p03', 'p02', 'p01']) {
        expect(keyed('account-service-$id'), findsOneWidget, reason: id);
      }
      expect(keyed('account-service-p04'), findsNothing);

      await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(BusinessDashboardScreen), findsOneWidget);
      expect(titlePill('Business dashboard'), findsOneWidget);
      // The demo build's strip, as on the staff and developer dashboards.
      expect(find.byKey(const Key('dash-practice-strip')), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key('dash-context')), matching: find.text('Business Owner')),
        findsOneWidget,
      );
      expect(wordsOf(tester, 'dash-scope'), 'Everything here is about your own services. Only you see it.');

      // Back is back to Account.
      await tapKey(tester, 'page-back');
      expect(find.byType(BusinessDashboardScreen), findsNothing);
      expect(titlePill('Account'), findsOneWidget);
    });

    testOnPhone('a student with no service has no row on Account; it appears with their first service', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, signedIn: true, clock: () => dashNow);
      await tapKey(tester, 'shell-account');
      await tester.scrollUntilVisible(keyed('account-create-service'), 200, scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
      expect(keyed('account-services'), findsOneWidget);
      expect(keyed('account-business-dashboard'), findsNothing);

      expect((await containerOf(tester).read(serviceWritesProvider).create(_newService)).succeeded, isTrue);
      await tester.pumpAndSettle();
      expect(keyed('account-business-dashboard'), findsOneWidget);
      expect(wordsOf(tester, 'account-business-dashboard-summary'), '1 service. No chats waiting for your reply.');
    });

    testOnPhone('an admin account never reaches it: its every address is its own dashboard', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoStaffId, clock: () => dashNow);
      containerOf(tester).read(appRouterProvider).go(RoutePaths.business);
      await tester.pumpAndSettle();
      expect(find.byType(BusinessDashboardScreen), findsNothing);
      expect(find.byType(AdminScreen), findsOneWidget);
      expect(containerOf(tester).read(myBusinessProvider), isNull, reason: 'and nothing was asked for');
    });
  });

  group('on a phone', () {
    testOnPhone('Overview: the five figures, the charts for all services or one, and the services at a glance', (
      WidgetTester tester,
    ) async {
      await openBusinessPhone(tester);
      final MyBusiness b = business(tester);
      // One section at a time, starting on the Overview.
      for (final BizSection s in BizSection.values) {
        expect(keyed('biz-section-${s.name}'), findsOneWidget, reason: s.label);
      }
      expect(keyed('biz-figures'), findsOneWidget);
      expect(keyed('biz-inbox'), findsNothing);

      // Every figure in all, with the last 14 days under it.
      expect(factOf(tester, 'biz-figure-views'), <String>[
        'Views',
        '${countWords(b.viewsTotal)}\n${b.views14} in the last 14 days',
      ]);
      expect(b.viewsTotal, greaterThan(b.views14));
      expect(factOf(tester, 'biz-figure-bookmarks'), <String>['Bookmarks', '13\n9 in the last 14 days']);
      expect(factOf(tester, 'biz-figure-chats'), <String>['Chats', '5\n4 new in the last 14 days']);
      expect(factOf(tester, 'biz-figure-waiting'), <String>['Waiting for your reply', '2']);
      // The rating, set like the rows above it. Since ratings were approved (2026-12-14) it is the services'
      // rating, all of them together, not the owner's own as a person.
      expect(factOf(tester, 'biz-figure-rating'), <String>[
        'Rating',
        '4.0 from 4 students\n3 new ratings in the last 14 days',
      ]);

      // The charts: fourteen days each, for every service together.
      await scrollTo(tester, keyed('biz-chart-views'));
      DashBars bars(String key) => tester.widget<DashBars>(keyed(key));
      expect(bars('biz-chart-views').values, hasLength(14));
      expect(bars('biz-chart-views').values.fold<int>(0, (int a, int v) => a + v), b.views14);
      expect(bars('biz-chart-bookmarks').values.fold<int>(0, (int a, int v) => a + v), 9);
      expect(bars('biz-chart-chats').values.fold<int>(0, (int a, int v) => a + v), 4);
      expect(bars('biz-chart-views').firstLabel, '19 Nov');
      expect(bars('biz-chart-views').lastLabel, '2 Dec');
      // Only a service that has been on the hub can be picked: the other two have nothing to chart.
      expect(keyed('biz-chart-all'), findsOneWidget);
      expect(keyed('biz-chart-of-p01'), findsOneWidget);
      expect(keyed('biz-chart-of-p04'), findsOneWidget);
      expect(keyed('biz-chart-of-p02'), findsNothing);
      expect(keyed('biz-chart-of-p03'), findsNothing);
      await scrollAndTap(tester, 'biz-chart-of-p04');
      expect(
        bars('biz-chart-views').values.fold<int>(0, (int a, int v) => a + v),
        b.service('p04')!.views14,
      );
      expect(bars('biz-chart-bookmarks').values, everyElement(0));
      await scrollAndTap(tester, 'biz-chart-all');
      expect(bars('biz-chart-views').values.fold<int>(0, (int a, int v) => a + v), b.views14);

      // The services, each with its status, and the way to the Services section.
      await scrollTo(tester, keyed('biz-services-list-open'));
      expect(keysStarting(tester, 'biz-services-list-p'), <String>[
        for (final String id in serviceIds) 'biz-services-list-$id',
      ]);
      expect(<String>[for (final String id in serviceIds) chipOf(tester, 'biz-services-list-status-$id')], <String>[
        'Waiting for review',
        'Not approved',
        'Available',
        'Unlisted',
      ]);
      await tapKey(tester, 'biz-services-list-open');
      expect(keyed('biz-service-p01'), findsOneWidget);
      expect(keyed('biz-figures'), findsNothing);
    });

    testOnPhone('Needs you: each chat to answer opens that chat, the turned-down service opens its form with the '
        'reason, and the other two only inform', (WidgetTester tester) async {
      await openBusinessPhone(tester);
      await scrollTo(tester, keyed('biz-needs'));
      expect(keysStarting(tester, 'biz-need-').where((String k) => !k.contains('open-chat') && !k.contains('edit')),
          needKeys);
      final List<MyNeed> needs = needsOf(business(tester), dashNow);
      for (final MyNeed need in needs) {
        expect(find.text(need.words, skipOffstage: false), findsOneWidget, reason: need.words);
      }
      // Buttons only where there is something to do.
      expect(keyed('biz-need-open-chat-chat-demo-4'), findsOneWidget);
      expect(keyed('biz-need-open-chat-chat-demo-3'), findsOneWidget);
      expect(keyed('biz-need-edit-p02'), findsOneWidget);
      expect(find.descendant(of: keyed('biz-need-unlisted-p04'), matching: find.byType(DashAction)), findsNothing);
      expect(find.descendant(of: keyed('biz-need-waiting-p03'), matching: find.byType(DashAction)), findsNothing);

      await scrollAndTap(tester, 'biz-need-open-chat-chat-demo-4');
      expect(find.byType(ConversationScreen), findsOneWidget);
      expect(tester.widget<ConversationScreen>(find.byType(ConversationScreen)).conversationId, 'chat-demo-4');
      expect(find.text('Can you fit in a beard line-up tonight?'), findsOneWidget);
      await tapKey(tester, 'page-back');
      expect(find.byType(BusinessDashboardScreen), findsOneWidget);

      await scrollAndTap(tester, 'biz-need-edit-p02');
      expect(find.byType(ServiceFormScreen), findsOneWidget);
      expect(find.byKey(const Key('service-review-note')), findsOneWidget);
      expect(find.text('You already have a service like this one.'), findsOneWidget);
    });

    testOnPhone('Services: every state, its figures, its details as students see them, and only the buttons that '
        'apply', (WidgetTester tester) async {
      await openBusinessPhone(tester);
      await openBizSection(tester, BizSection.services);
      final MyBusiness b = business(tester);
      expect(keysStarting(tester, 'biz-service-p').where((String k) => k.length == 'biz-service-p00'.length),
          <String>[for (final String id in serviceIds) 'biz-service-$id']);

      // Waiting for review: nothing to do but wait, and no figures yet.
      expect(chipOf(tester, 'biz-service-status-p03'), 'Waiting for review');
      expect(wordsOf(tester, 'biz-service-means-p03'), 'College staff are reviewing it. Nothing to do.');
      expect(wordsOf(tester, 'biz-service-dates-p03'), 'Sent for review 1 day ago.');
      expect(keyed('biz-service-no-figures-p03'), findsOneWidget);
      expect(keyed('biz-service-views-p03'), findsNothing);
      expect(tester.widget<DashAction>(keyed('biz-service-edit-p03')).label, 'Edit');

      // Not approved: the reason, and "Edit and send again".
      expect(chipOf(tester, 'biz-service-status-p02'), 'Not approved');
      expect(wordsOf(tester, 'biz-service-means-p02'), 'Not approved: You already have a service like this one.');
      expect(wordsOf(tester, 'biz-service-dates-p02'), 'Sent for review 6 days ago. Not approved 5 days ago.');
      expect(tester.widget<DashAction>(keyed('biz-service-edit-p02')).label, 'Edit and send again');
      expect(keyed('biz-service-delete-p02'), findsOneWidget);

      // Available: its figures, recent and in all.
      final MyService up = b.service('p01')!;
      expect(chipOf(tester, 'biz-service-status-p01'), 'Available');
      expect(wordsOf(tester, 'biz-service-means-p01'), 'On the Service Hub and in search.');
      expect(wordsOf(tester, 'biz-service-dates-p01'), 'Sent for review 40 days ago. Approved 39 days ago.');
      expect(factOf(tester, 'biz-service-views-p01'), <String>[
        'Views',
        '${up.views14} in the last 14 days\n${up.viewsTotal} in all',
      ]);
      expect(factOf(tester, 'biz-service-bookmarks-p01'), <String>['Bookmarks', '9 in the last 14 days\n11 in all']);
      expect(factOf(tester, 'biz-service-chats-p01'), <String>['Chats', '4 new in the last 14 days\n4 in all']);
      expect(factOf(tester, 'biz-service-waiting-p01'), <String>['Waiting for your reply', '2']);
      // Its details, under their heading.
      final Finder details = keyed('biz-service-details-p01');
      expect(find.descendant(of: details, matching: find.text('AS STUDENTS SEE IT', skipOffstage: false)), findsOneWidget);
      Finder inCard(String words) =>
          find.descendant(of: keyed('biz-service-p01'), matching: find.text(words, skipOffstage: false));
      for (final String words in <String>[
        'Price',
        r'$14 a cut, $5 beard line-up',
        'Hours',
        'Sun–Thu 7–10 pm',
        'Where',
        'Dorm, 4th floor',
      ]) {
        expect(inCard(words), findsOneWidget, reason: words);
      }
      expect(inCard('Contact'), findsNothing, reason: 'the demo keeps no contact note');
      for (final String button in <String>['open', 'edit', 'delete']) {
        expect(keyed('biz-service-$button-p01'), findsOneWidget, reason: button);
      }
      expect(tester.widget<DashAction>(keyed('biz-service-delete-p01')).label, 'Unlist…');

      // Unlisted: since when, how many days are left, and no button that would bring it back.
      expect(chipOf(tester, 'biz-service-status-p04'), 'Unlisted');
      expect(chipOf(tester, 'biz-service-days-left-p04'), '18 days left');
      expect(
        wordsOf(tester, 'biz-service-means-p04'),
        'Unlisted since 20 Nov 2026. Students who bookmarked it can open it for 18 more days; then it is deleted for '
        'good.',
      );
      expect(keyed('biz-service-open-p04'), findsOneWidget);
      expect(keyed('biz-service-edit-p04'), findsNothing);
      expect(keyed('biz-service-delete-p04'), findsNothing);
      expect(find.textContaining('Put back', skipOffstage: false), findsNothing);
      expect(find.textContaining('Restore', skipOffstage: false), findsNothing);

      // "Open its page" is the service's own page, as students see it.
      await scrollAndTap(tester, 'biz-service-open-p01');
      expect(find.byKey(const Key('flyer-paper')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('flyer-name')), matching: find.text('Dorm Room Haircuts'), matchRoot: true),
          findsOneWidget);
    });

    testOnPhone('Create Service and Refresh are on every section', (WidgetTester tester) async {
      await openBusinessPhone(tester);
      for (final BizSection s in BizSection.values) {
        await openBizSection(tester, s);
        await tester.drag(find.byType(Scrollable).last, const Offset(0, 20000), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('biz-create')), findsOneWidget, reason: s.label);
        expect(find.byKey(const Key('biz-refresh')), findsOneWidget, reason: s.label);
      }
      await tapKey(tester, 'biz-refresh');
      expect(find.text('Up to date.'), findsOneWidget);
      await toastGone(tester);
      await tapKey(tester, 'biz-create');
      expect(find.byType(ServiceFormScreen), findsOneWidget);
      expect(find.text('New service'), findsOneWidget);
    });

    testOnPhone('Unlist says plainly what it does; Keep it changes nothing; the Unlist button unlists it, and Account, '
        'the Service Hub and the dashboard agree', (WidgetTester tester) async {
      await openBusinessPhone(tester);
      await openBizSection(tester, BizSection.services);
      await scrollAndTap(tester, 'biz-service-delete-p01');
      expect(find.text('Unlist Dorm Room Haircuts?'), findsOneWidget);
      expect(
        find.text(
          'It comes off the Service Hub and out of search now. Students who bookmarked it can still open it for 30 '
          'more days. After that it is deleted for good. You cannot put it\u00A0back.',
        ),
        findsOneWidget,
      );
      expect(find.descendant(of: keyed('service-delete-confirm'), matching: find.text('Unlist')), findsOneWidget);
      await tapInSheet(tester, 'service-delete-cancel');
      expect(find.text('Unlist Dorm Room Haircuts?'), findsNothing);
      expect(chipOf(tester, 'biz-service-status-p01'), 'Available');

      await scrollAndTap(tester, 'biz-service-delete-p01');
      await tapInSheet(tester, 'service-delete-confirm');
      expect(find.text('Dorm Room Haircuts is unlisted. It is deleted for good in 30 days.'), findsOneWidget);
      await toastGone(tester);
      // The dashboard: unlisted, thirty days left, and nothing left to press but its page.
      await scrollTo(tester, keyed('biz-service-open-p01'));
      expect(chipOf(tester, 'biz-service-status-p01'), 'Unlisted');
      expect(chipOf(tester, 'biz-service-days-left-p01'), '30 days left');
      expect(keyed('biz-service-edit-p01'), findsNothing);
      expect(keyed('biz-service-delete-p01'), findsNothing);
      expect(keyed('biz-service-open-p01'), findsOneWidget);
      // Back at the top of the page: no approved service is left, so the chip no longer says Business Owner.
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 20000), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byKey(const Key('dash-context')), matching: find.text('Your services')),
        findsOneWidget,
      );

      // The Service Hub and Account's list no longer hold it; Account's row still counts it.
      final ProviderContainer c = containerOf(tester);
      expect(c.read(browsableBusinessesProvider).any((Business b) => b.id == 'p01'), isFalse);
      expect(c.read(myServicesProvider).any((Business b) => b.id == 'p01'), isFalse);
      await tapKey(tester, 'page-back');
      await tester.tap(tab('Services'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('business-p01'), skipOffstage: false), findsNothing);
      await tapKey(tester, 'shell-account');
      await tester.scrollUntilVisible(keyed('account-create-service'), 200, scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
      expect(keyed('account-business-owner'), findsNothing);
      expect(keyed('account-service-p01'), findsNothing);
      expect(
        wordsOf(tester, 'account-business-dashboard-summary'),
        '2 services, and 2 unlisted. 2 chats waiting for your reply.',
      );
    });

    testOnPhone('an Unlist that does not get through says why and offers Try again; nothing changed', (
      WidgetTester tester,
    ) async {
      await openBusinessPhone(tester);
      await openBizSection(tester, BizSection.services);
      await scrollAndTap(tester, 'biz-service-delete-p01');
      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      await tapInSheet(tester, 'service-delete-confirm');
      expect(
        tester.widget<ErrorLine>(find.byKey(const Key('confirm-problem'))).message,
        "LCM can't reach its server from this network. Try again.",
      );
      expect(find.text('Try again'), findsOneWidget);
      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      await tapInSheet(tester, 'service-delete-confirm');
      expect(find.text('Dorm Room Haircuts is unlisted. It is deleted for good in 30 days.'), findsOneWidget);
      await toastGone(tester);
    });

    testOnPhone('Messages: who, about which service, when, and who wrote last; never the words; Open chat opens it', (
      WidgetTester tester,
    ) async {
      await openBusinessPhone(tester);
      await openBizSection(tester, BizSection.messages);
      const List<String> chats = <String>['chat-demo-4', 'chat-demo-3', 'chat-demo-2', 'chat-demo-1', 'chat-demo-5'];
      expect(
        keysStarting(tester, 'biz-chat-chat-demo-'),
        <String>[for (final String id in chats) 'biz-chat-$id'],
      );
      expect(<String>[for (final String id in chats) chipOf(tester, 'biz-chat-reply-$id')], <String>[
        'Waiting for your reply',
        'Waiting for your reply',
        'You replied',
        'You replied',
        'You replied',
      ]);
      Finder inRow(String id, String words) =>
          find.descendant(of: keyed('biz-chat-$id'), matching: find.text(words, skipOffstage: false));
      expect(inRow('chat-demo-4', 'Eitan Roth'), findsOneWidget);
      expect(inRow('chat-demo-4', 'About Dorm Room Haircuts'), findsOneWidget);
      expect(inRow('chat-demo-4', '3 hours ago'), findsOneWidget);
      expect(inRow('chat-demo-5', 'Binyomin Feuer'), findsOneWidget);
      expect(inRow('chat-demo-5', 'About Finals Week Coffee Runs'), findsOneWidget);
      expect(inRow('chat-demo-5', '20 days ago'), findsOneWidget);
      // No message's words anywhere on the page.
      expect(find.textContaining('beard line-up', skipOffstage: false), findsNothing);
      expect(find.textContaining('Wednesday', skipOffstage: false), findsNothing);

      await scrollAndTap(tester, 'biz-chat-open-chat-demo-3');
      expect(tester.widget<ConversationScreen>(find.byType(ConversationScreen)).conversationId, 'chat-demo-3');
    });

    testOnPhone('Activity: what happened in plain words, newest first, with the dashboards\' time words and no '
        'student named', (WidgetTester tester) async {
      await openBusinessPhone(tester);
      await openBizSection(tester, BizSection.activity);
      final List<MyServiceEvent> events = business(tester).events;
      expect(events, hasLength(20));
      expect(keysStarting(tester, 'biz-event-'), hasLength(20));
      Finder inRow(int i, String words) =>
          find.descendant(of: keyed('biz-event-$i'), matching: find.text(words, skipOffstage: false));
      expect(inRow(0, 'New message about Dorm Room Haircuts'), findsOneWidget);
      expect(inRow(0, '3 hours ago'), findsOneWidget);
      expect(inRow(1, 'Someone bookmarked Dorm Room Haircuts'), findsOneWidget);
      expect(inRow(1, '5 hours ago'), findsOneWidget);
      final int turnedDown = events.indexWhere((MyServiceEvent e) => e.kind == MyServiceEventKind.notApproved);
      expect(inRow(turnedDown, 'Not approved: Haircuts at Your Door'), findsOneWidget);
      expect(inRow(19, 'Approved: Dorm Room Haircuts'), findsOneWidget);
      expect(inRow(19, '39 days ago'), findsOneWidget);
      // The students who bookmarked are named nowhere: the dashboard's answer carries no name for an event.
      for (final String name in <String>['Eitan Roth', 'Chaim Weinberg', 'Moshe Kaplowitz']) {
        expect(find.textContaining(name, skipOffstage: false), findsNothing, reason: name);
      }
    });

    testOnPhone('a student with no service: what a service is, that college staff approve it first, and Create '
        'Service', (WidgetTester tester) async {
      await openBusinessPhone(tester, accountId: demoStudentId);
      expect(find.byType(BusinessDashboardScreen), findsOneWidget);
      expect(find.byKey(const Key('biz-empty')), findsOneWidget);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No services yet'), findsOneWidget);
      expect(
        find.text(
          'A service is something you do for other students: haircuts, tutoring, repairs, food. Create one here. '
          'College staff approve it first, and then it goes on the Service Hub.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('biz-sections')), findsNothing, reason: 'there is nothing to choose between yet');
      expect(find.byKey(const Key('dash-practice-strip')), findsOneWidget);
      await tester.tap(find.text('Create Service'));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceFormScreen), findsOneWidget);
    });

    testOnPhone('while it loads it says so; with no connection it says why and Try again loads it', (
      WidgetTester tester,
    ) async {
      final Completer<MyBusinessAnswer> held = Completer<MyBusinessAnswer>();
      final _FakeApi fake = _FakeApi(() => held.future);
      await pumpApp(
        tester,
        sessionId: demoStudentId,
        clock: () => dashNow,
        overrides: <Override>[myBusinessApiProvider.overrideWithValue(fake)],
      );
      await openWhileLoading(tester);
      expect(find.byKey(const Key('biz-loading')), findsOneWidget);
      expect(find.text('Loading your business dashboard…'), findsOneWidget);
      held.complete(const MyBusinessNotLoaded(MyBusinessProblem(MyBusinessProblemKind.failed, "Didn't go through.")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('biz-loading')), findsNothing);
      expect(find.byKey(const Key('biz-unreachable')), findsOneWidget);
      expect(find.text('The dashboard could not load'), findsOneWidget);
      expect(find.text("Didn't go through."), findsOneWidget, reason: "the server's sentence, as it is");
      expect(find.byKey(const Key('biz-open-status')), findsOneWidget);

      final int before = fake.loads;
      fake.answer = () => const MyBusinessLoaded(
            MyBusiness(
              services: <MyService>[],
              inbox: <MyServiceChat>[],
              events: <MyServiceEvent>[],
              rating: null,
              unlistedDays: 30,
            ),
          );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(fake.loads, before + 1);
      expect(find.byKey(const Key('biz-unreachable')), findsNothing);
      expect(find.byKey(const Key('biz-empty')), findsOneWidget);
    });

    testOnPhone('a refusal is shown in the server\'s own sentence, with a way Home and no Try again', (
      WidgetTester tester,
    ) async {
      for (final String sentence in <String>[
        'This account is closed.',
        'Finish setting up your profile to do this.',
        'You are browsing another college. Switch back to your own college to post or chat.',
      ]) {
        await tester.pumpWidget(const SizedBox.shrink());
        await openBusinessPhone(
          tester,
          accountId: demoStudentId,
          overrides: <Override>[
            myBusinessApiProvider.overrideWithValue(
              _FakeApi(() => MyBusinessNotLoaded(MyBusinessProblem(MyBusinessProblemKind.refused, sentence))),
            ),
          ],
        );
        expect(find.byKey(const Key('biz-refused')), findsOneWidget, reason: sentence);
        expect(find.text('Your business dashboard did not open'), findsOneWidget);
        expect(find.text(sentence), findsOneWidget);
        expect(find.text('Try again'), findsNothing);
        await tester.tap(find.text('Back to Home'));
        await tester.pumpAndSettle();
        expect(titlePill('Home'), findsOneWidget);
      }
    });

    testOnPhone('All time: the switch over the charts; three charts a week to a bar, the day counting started and the '
        'totals, the same as the figures in all; one service is read on its own', (WidgetTester tester) async {
      await openBusinessPhone(tester);
      final MyBusiness b = business(tester);
      await scrollTo(tester, keyed('biz-charts-period-14'));
      expect(tester.widget<InsetChip>(keyed('biz-charts-period-14')).selected, isTrue);
      expect(tester.widget<InsetChip>(keyed('biz-charts-period-all')).selected, isFalse);
      expect(find.descendant(of: keyed('biz-charts'), matching: find.text('LAST 14 DAYS')), findsOneWidget);
      expect(keyed('biz-chart-views'), findsOneWidget);
      expect(keyed('biz-charts-all-views'), findsNothing);

      await tapKey(tester, 'biz-charts-period-all');
      expect(tester.widget<InsetChip>(keyed('biz-charts-period-all')).selected, isTrue);
      expect(find.descendant(of: keyed('biz-charts'), matching: find.text('ALL TIME')), findsOneWidget);
      expect(keyed('biz-chart-views'), findsNothing);
      final MyBusinessHistory all = await _demoHistory(tester);
      await scrollTo(tester, keyed('biz-charts-all-totals'));
      DashBars bars(String key) => tester.widget<DashBars>(keyed(key));
      final DashBars views = bars('biz-charts-all-views');
      expect(views.title, 'Views');
      expect(views.values.length, inInclusiveRange(21, 24), reason: 'about five months, a bar a week');
      expect(views.firstLabel, startsWith('Week of '));
      expect(_sum(views.values), b.viewsTotal);
      expect(_sum(bars('biz-charts-all-bookmarks').values), b.bookmarksTotal);
      expect(bars('biz-charts-all-chats').title, 'New chats');
      expect(_sum(bars('biz-charts-all-chats').values), b.chatsTotal);
      expect(
        views.summary,
        'Views, all time by week: ${countWords(b.viewsTotal)} in total, ${views.values.reduce(max)} in the busiest '
        'week.',
      );
      expect(wordsOf(tester, 'biz-charts-all-caption'), lifetimeCaptionWords(all.countingSince!, ActivityGrain.week));
      expect(wordsOf(tester, 'biz-charts-all-caption'), startsWith('Counting since '));
      expect(
        wordsOf(tester, 'biz-charts-all-totals'),
        '${countWords(b.viewsTotal)} views, 13 bookmarks and 5 chats in all.',
      );

      // One service: its own history, from the day it was created (40 days: a bar a day).
      await scrollAndTap(tester, 'biz-chart-of-p01');
      final MyService haircuts = b.service('p01')!;
      final MyBusinessHistory one = await _demoHistory(tester, 'p01');
      await scrollTo(tester, keyed('biz-charts-all-totals'));
      expect(bars('biz-charts-all-views').values, hasLength(one.days.length));
      expect(_sum(bars('biz-charts-all-views').values), haircuts.viewsTotal);
      expect(wordsOf(tester, 'biz-charts-all-caption'), lifetimeCaptionWords(one.countingSince!, ActivityGrain.day));
      expect(wordsOf(tester, 'biz-charts-all-caption'), endsWith('Each bar is one day.'));
      expect(
        wordsOf(tester, 'biz-charts-all-totals'),
        '${countWords(haircuts.viewsTotal)} views, 11 bookmarks and 4 chats in all.',
      );

      // Back to 14 days: exactly what it showed before.
      await scrollAndTap(tester, 'biz-charts-period-14');
      expect(find.descendant(of: keyed('biz-charts'), matching: find.text('LAST 14 DAYS')), findsOneWidget);
      expect(bars('biz-chart-views').values, hasLength(14));
      expect(_sum(bars('biz-chart-views').values), haircuts.views14);
      expect(keyed('biz-charts-all-views'), findsNothing);
    });

    testOnPhone('All time while it loads, when it fails (Try again asks again), when another service is chosen (an '
        'older answer is dropped), and after Refresh and Delete', (WidgetTester tester) async {
      await openBusinessPhone(tester, overrides: <Override>[_holdHistory]);
      final _HeldHistory held = _held(tester);
      expect(held.asked, isEmpty, reason: 'nothing is read before All time is chosen');
      await scrollTo(tester, keyed('biz-charts-period-all'));
      await _pressWhileLoading(tester, 'biz-charts-period-all');
      expect(keyed('biz-charts-all-loading'), findsOneWidget);
      expect(<String?>[for (final a in held.asked) a.serviceId], <String?>[null]);

      held.asked[0].answer.complete(
        const MyBusinessHistoryNotLoaded(MyBusinessProblem(MyBusinessProblemKind.failed, "Didn't go through.")),
      );
      await tester.pumpAndSettle();
      expect(keyed('biz-charts-all-loading'), findsNothing);
      expect(tester.widget<ErrorLine>(keyed('biz-charts-all-problem')).message, "Didn't go through.");
      await scrollTo(tester, keyed('biz-charts-all-retry'));
      await _pressWhileLoading(tester, 'biz-charts-all-retry');
      expect(keyed('biz-charts-all-loading'), findsOneWidget);
      expect(held.asked, hasLength(2));
      await held.answer(1);
      await tester.pumpAndSettle();
      expect(keyed('biz-charts-all-problem'), findsNothing);
      final MyBusinessHistory all = await held.demoAnswer(1);
      expect(wordsOf(tester, 'biz-charts-all-totals'), endsWith('13 bookmarks and 5 chats in all.'));

      // Another service: "loading" at once, then its own. An answer that arrives for an earlier choice is dropped.
      await scrollTo(tester, keyed('biz-chart-of-p01'));
      await _pressWhileLoading(tester, 'biz-chart-of-p01');
      expect(keyed('biz-charts-all-loading'), findsOneWidget);
      expect(held.asked[2].serviceId, 'p01');
      // The spinner never rests, so the chip is brought to the middle of the screen without waiting for stillness.
      await Scrollable.ensureVisible(tester.element(keyed('biz-chart-all')), alignment: 0.5);
      await tester.pump();
      await _pressWhileLoading(tester, 'biz-chart-all');
      expect(held.asked[3].serviceId, isNull);
      await held.answer(3);
      await tester.pump();
      await held.answer(2);
      await tester.pumpAndSettle();
      expect(wordsOf(tester, 'biz-charts-all-caption'), lifetimeCaptionWords(all.countingSince!, ActivityGrain.week));

      // A refusal says the sentence and offers no Try again.
      await scrollTo(tester, keyed('biz-chart-of-p04'));
      await _pressWhileLoading(tester, 'biz-chart-of-p04');
      held.asked[4].answer.complete(const MyBusinessHistoryNotLoaded(demoNoSuchService));
      await tester.pumpAndSettle();
      expect(tester.widget<ErrorLine>(keyed('biz-charts-all-problem')).message, 'No such service of yours.');
      expect(keyed('biz-charts-all-retry'), findsNothing);
      await scrollTo(tester, keyed('biz-chart-all'));
      await _pressWhileLoading(tester, 'biz-chart-all');
      expect(held.asked, hasLength(6));
      await held.answer(5);
      await tester.pumpAndSettle();

      // Refresh reads it again; so does a service unlisted from the Services section.
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 20000), warnIfMissed: false);
      await tester.pumpAndSettle();
      await tapKey(tester, 'biz-refresh');
      expect(held.asked, hasLength(7));
      await held.answer(6);
      await toastGone(tester);
      await openBizSection(tester, BizSection.services);
      await scrollAndTap(tester, 'biz-service-delete-p01');
      await tapInSheet(tester, 'service-delete-confirm');
      // (In the demo build the dashboard is read once by Delete itself and once because the stores changed.)
      expect(held.asked.length, greaterThan(7));
      for (int i = 7; i < held.asked.length; i++) {
        await held.answer(i);
      }
      await toastGone(tester);
      // The switch is still on All time.
      await openBizSection(tester, BizSection.overview);
      await scrollTo(tester, keyed('biz-charts-all-totals'));
      expect(find.descendant(of: keyed('biz-charts'), matching: find.text('ALL TIME')), findsOneWidget);
    });

    testOnPhone('All time with nothing ever counted says so in one quiet line', (WidgetTester tester) async {
      await openBusinessPhone(tester, overrides: <Override>[_holdHistory]);
      await scrollTo(tester, keyed('biz-charts-period-all'));
      await _pressWhileLoading(tester, 'biz-charts-period-all');
      _held(tester).asked.single.answer.complete(
            MyBusinessHistoryLoaded(
              MyBusinessHistory(
                serviceId: null,
                countingSince: DateTime(2026, 12, 1),
                days: <MyServiceDay>[
                  MyServiceDay(day: DateTime(2026, 12, 1), views: 0, bookmarks: 0, chats: 0),
                  MyServiceDay(day: DateTime(2026, 12, 2), views: 0, bookmarks: 0, chats: 0),
                ],
                views: 0,
                bookmarks: 0,
                chats: 0,
              ),
            ),
          );
      await tester.pumpAndSettle();
      expect(keyed('biz-charts-all-empty'), findsOneWidget);
      expect(find.text('Nothing has been counted yet.'), findsOneWidget);
      expect(keyed('biz-charts-all-views'), findsNothing);
    });

    testWidgets('at 390 points wide every section lays out with nothing cut off or pushed sideways', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(390, 844) * 3;
      await tester.pumpAndSettle();
      await openAddress(tester, RoutePaths.business);
      for (final BizSection s in BizSection.values) {
        await openBizSection(tester, s);
        final Finder page = find.descendant(of: find.byType(BusinessDashboardScreen), matching: find.byType(Scrollable)).first;
        // Walk the whole section: an overflow anywhere on it would be thrown as it is drawn.
        for (int i = 0; i < 12; i++) {
          await tester.drag(page, const Offset(0, -500), warnIfMissed: false);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '${s.label} at 390 wide');
        }
        // Nothing scrolls sideways: the page's one scrolling area goes up and down.
        expect(tester.widget<Scrollable>(page).axisDirection, AxisDirection.down);
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  group("in a laptop's window", () {
    testOnDesktop('a rail with the four pages and the chats waiting beside Messages; the practice strip; and the '
        'Overview\'s tiles, each opening the page it is about', (WidgetTester tester) async {
      await openBusinessDesktop(tester);
      final MyBusiness b = business(tester);
      expect(find.byKey(const Key('dash-rail')), findsOneWidget);
      expect(wordsOf(tester, 'dash-title'), 'Business dashboard');
      expect(find.byKey(const Key('dash-practice-strip')), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key('dash-context')), matching: find.text('Business Owner')),
        findsOneWidget,
      );
      for (final BizSection s in BizSection.values) {
        expect(find.byKey(Key('biz-nav-${s.name}')), findsOneWidget, reason: s.label);
      }
      expect(chipOf(tester, 'biz-nav-messages-count'), '2');
      expect(find.byKey(const Key('page-back')), findsOneWidget);
      expect(find.byKey(const Key('title-pill')), findsNothing, reason: "not the phone's page stretched");
      expect(find.byKey(const Key('biz-sections')), findsNothing);
      expect(pageTitle(tester), 'Overview');
      // Both of the page's buttons, on every page.
      for (final BizSection s in BizSection.values) {
        await goBiz(tester, s);
        expect(pageTitle(tester), s.label);
        expect(find.text(s.sentence), findsOneWidget);
        expect(find.byKey(const Key('biz-refresh')), findsOneWidget, reason: s.label);
        expect(tester.widget<DeskButton>(find.byKey(const Key('biz-create'))).kind, DeskButtonKind.filled);
      }
      await goBiz(tester, BizSection.overview);

      DeskTile tile(String key) => tester.widget<DeskTile>(keyed('biz-tile-$key'));
      expect(<String>[tile('views').label, tile('views').value, tile('views').detail!], <String>[
        'Views',
        countWords(b.viewsTotal),
        '${b.views14} in the last 14 days',
      ]);
      expect(<String>[tile('bookmarks').label, tile('bookmarks').value, tile('bookmarks').detail!], <String>[
        'Bookmarks',
        '13',
        '9 in the last 14 days',
      ]);
      expect(<String>[tile('chats').label, tile('chats').value, tile('chats').detail!], <String>[
        'Chats',
        '5',
        '4 new in the last 14 days',
      ]);
      expect(<String>[tile('waiting').label, tile('waiting').value, tile('waiting').detail!], <String>[
        'Waiting for your reply',
        '2',
        'Open Messages to answer',
      ]);
      // The rating is the app's own star and words, and opens nothing.
      expect(tile('rating').label, 'Rating');
      expect(tile('rating').onOpen, isNull);
      expect(
        tester
            .widget<RatingLine>(find.descendant(of: keyed('biz-tile-rating'), matching: find.byType(RatingLine)))
            .words,
        '4.0',
      );
      // The five share one row, each the same width, the rating the fifth.
      final double top = tester.getTopLeft(keyed('biz-tile-views')).dy;
      for (final String key in <String>['bookmarks', 'chats', 'waiting', 'rating']) {
        expect(tester.getTopLeft(keyed('biz-tile-$key')).dy, top, reason: key);
        expect(tester.getSize(keyed('biz-tile-$key')).width, tester.getSize(keyed('biz-tile-views')).width);
      }
      expect(
        tester.getTopLeft(keyed('biz-tile-rating')).dx,
        greaterThan(tester.getTopLeft(keyed('biz-tile-waiting')).dx),
      );

      await click(tester, 'biz-tile-waiting');
      expect(pageTitle(tester), 'Messages');
      await goBiz(tester, BizSection.overview);
      await click(tester, 'biz-tile-views');
      expect(pageTitle(tester), 'Services');
    });

    testOnDesktop('Overview: Needs you with the same lines and buttons as the phone, the services as a table, and '
        'larger charts with a menu that picks one service', (WidgetTester tester) async {
      await openBusinessDesktop(tester);
      final MyBusiness b = business(tester);
      expect(keysStarting(tester, 'biz-need-').where((String k) => !k.contains('open-chat') && !k.contains('edit')),
          needKeys);
      expect(tester.widget<DashAction>(keyed('biz-need-open-chat-chat-demo-4')).label, 'Open chat');
      expect(tester.widget<DashAction>(keyed('biz-need-edit-p02')).label, 'Edit and send again');
      // Drawn for a mouse: a button that shows the pointer and the keyboard, not a bare word.
      expect(
        find.descendant(of: keyed('biz-need-open-chat-chat-demo-4'), matching: find.byType(DeskButton)),
        findsOneWidget,
      );

      // The services table: a row each, with its status, and its views and chats in all with the last 14 days
      // under them in the same cell.
      expect(find.descendant(of: keyed('biz-services-list'), matching: find.byType(DeskTable<MyService>)), findsOneWidget);
      expect(keysStarting(tester, 'biz-services-list-p'), <String>[
        for (final String id in serviceIds) 'biz-services-list-$id',
      ]);
      expect(chipOf(tester, 'biz-services-list-status-p01'), 'Available');
      final MyService haircuts = b.service('p01')!;
      List<String> cells(String id) => <String>[
            for (final DeskEndTwoLines cell in tester.widgetList<DeskEndTwoLines>(
              find.descendant(of: keyed('biz-services-list-$id'), matching: find.byType(DeskEndTwoLines)),
            )) ...<String>[cell.first, cell.second],
          ];
      expect(cells('p01'), <String>[countWords(haircuts.viewsTotal), '${haircuts.views14}', '4', '4']);
      final MyService coffee = b.service('p04')!;
      expect(cells('p04'), <String>[countWords(coffee.viewsTotal), '${coffee.views14}', '1', '0']);
      expect(cells('p03'), <String>['0', '0', '0', '0']);
      // The second line is the quieter one.
      expect(
        tester
            .widgetList<DeskClip>(
              find.descendant(of: keyed('biz-services-list-p01'), matching: find.byType(DeskClip)),
            )
            .where((DeskClip c) => c.text == '${haircuts.views14}')
            .single
            .style,
        DeskClip.quiet,
      );
      expect(
        find.descendant(of: keyed('biz-services-list'), matching: find.text(servicesTableNoteWords)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: keyed('biz-services-list'), matching: find.text('Last 14 days')),
        findsNothing,
        reason: 'the table is not about the last 14 days only',
      );
      for (final String heading in <String>['SERVICE', 'STATUS', 'VIEWS', 'CHATS']) {
        expect(find.descendant(of: keyed('biz-services-list'), matching: find.text(heading)), findsOneWidget);
      }

      // The charts.
      DeskBarChart chart(String key) => tester.widget<DeskBarChart>(keyed(key));
      expect(wordsOf(tester, 'biz-chart-showing'), 'All services');
      expect(chart('biz-chart-views').values, hasLength(14));
      expect(chart('biz-chart-views').values.fold<int>(0, (int a, int v) => a + v), b.views14);
      expect(chart('biz-chart-views').dayLabels.first, '19 Nov');
      expect(chart('biz-chart-views').dayLabels.last, '2 Dec');
      expect(chart('biz-chart-chats').values.fold<int>(0, (int a, int v) => a + v), 4);
      await click(tester, 'biz-chart-menu');
      expect(find.byKey(const Key('biz-chart-of-p02')), findsNothing, reason: 'never on the hub: nothing to chart');
      await tester.tap(find.byKey(const Key('biz-chart-of-p01')));
      await tester.pumpAndSettle();
      expect(wordsOf(tester, 'biz-chart-showing'), 'Dorm Room Haircuts');
      expect(chart('biz-chart-views').values.fold<int>(0, (int a, int v) => a + v), b.service('p01')!.views14);

      // A button in the list does what the phone's does.
      await click(tester, 'biz-need-open-chat-chat-demo-3');
      expect(tester.widget<ConversationScreen>(find.byType(ConversationScreen)).conversationId, 'chat-demo-3');
    });

    testOnDesktop('Services: a panel for each with the same facts and buttons as the phone; Unlist is a dialog with '
        'its two buttons side by side, and unlists it', (WidgetTester tester) async {
      await openBusinessDesktop(tester);
      await goBiz(tester, BizSection.services);
      for (final String id in serviceIds) {
        expect(keyed('biz-service-$id'), findsOneWidget, reason: id);
        expect(find.descendant(of: keyed('biz-service-$id'), matching: find.byType(DeskPanel)), findsOneWidget);
      }
      // Two panels side by side in this window.
      expect(tester.getTopLeft(keyed('biz-service-p03')).dy, tester.getTopLeft(keyed('biz-service-p02')).dy);
      expect(tester.getTopLeft(keyed('biz-service-p02')).dx, greaterThan(tester.getTopLeft(keyed('biz-service-p03')).dx));
      expect(chipOf(tester, 'biz-service-days-left-p04'), '18 days left');
      expect(keyed('biz-service-delete-p04'), findsNothing);
      expect(keyed('biz-service-edit-p04'), findsNothing);
      expect(tester.widget<DashAction>(keyed('biz-service-edit-p02')).label, 'Edit and send again');
      expect(wordsOf(tester, 'biz-service-means-p02'), 'Not approved: You already have a service like this one.');
      expect(keyed('biz-service-no-figures-p03'), findsOneWidget);

      await click(tester, 'biz-service-delete-p01');
      expect(find.text('Unlist Dorm Room Haircuts?'), findsOneWidget);
      expect(find.text(unlistServiceWords(BusinessStatus.available, 30)), findsOneWidget);
      // A dialog in the middle of the window, not a sheet from its bottom edge: two buttons a keyboard can reach.
      final DeskButton confirm = tester.widget<DeskButton>(find.byKey(const Key('service-delete-confirm')));
      final DeskButton keep = tester.widget<DeskButton>(find.byKey(const Key('service-delete-cancel')));
      expect(<String>[keep.label, confirm.label], <String>['Keep it', 'Unlist']);
      expect(confirm.kind, DeskButtonKind.filled);
      expect(
        tester.getTopLeft(find.byKey(const Key('service-delete-cancel'))).dx,
        lessThan(tester.getTopLeft(find.byKey(const Key('service-delete-confirm'))).dx),
      );
      final Rect dialog = tester.getRect(find.text('Unlist Dorm Room Haircuts?'));
      expect(dialog.center.dy, lessThan(laptopWindow.height * 0.6), reason: 'in the middle, not at the foot');

      await tester.tap(find.byKey(const Key('service-delete-cancel')));
      await tester.pumpAndSettle();
      expect(chipOf(tester, 'biz-service-status-p01'), 'Available');
      await click(tester, 'biz-service-delete-p01');
      await tester.tap(find.byKey(const Key('service-delete-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Dorm Room Haircuts is unlisted. It is deleted for good in 30 days.'), findsOneWidget);
      await toastGone(tester);
      expect(chipOf(tester, 'biz-service-status-p01'), 'Unlisted');
      expect(chipOf(tester, 'biz-service-days-left-p01'), '30 days left');
      expect(keyed('biz-service-delete-p01'), findsNothing);
      expect(
        containerOf(tester).read(browsableBusinessesProvider).any((Business b) => b.id == 'p01'),
        isFalse,
        reason: 'off the Service Hub',
      );
    });

    testOnDesktop('Messages and Activity are tables: the same rows as the phone, and Open chat opens the chat', (
      WidgetTester tester,
    ) async {
      await openBusinessDesktop(tester);
      await goBiz(tester, BizSection.messages);
      expect(find.byType(DeskTable<MyServiceChat>), findsOneWidget);
      for (final String heading in <String>['STUDENT', 'ABOUT', 'LAST MESSAGE', 'REPLY', 'OPEN']) {
        expect(find.descendant(of: keyed('biz-inbox'), matching: find.text(heading)), findsOneWidget, reason: heading);
      }
      expect(keysStarting(tester, 'biz-chat-chat-demo-'), <String>[
        'biz-chat-chat-demo-4',
        'biz-chat-chat-demo-3',
        'biz-chat-chat-demo-2',
        'biz-chat-chat-demo-1',
        'biz-chat-chat-demo-5',
      ]);
      expect(find.text('5 chats · 2 waiting for your reply'), findsOneWidget);
      expect(chipOf(tester, 'biz-chat-reply-chat-demo-4'), 'Waiting for your reply');
      expect(chipOf(tester, 'biz-chat-reply-chat-demo-1'), 'You replied');
      Finder inRow(String id, String words) =>
          find.descendant(of: keyed('biz-chat-$id'), matching: find.text(words, skipOffstage: false));
      expect(inRow('chat-demo-4', 'Eitan Roth'), findsOneWidget);
      expect(inRow('chat-demo-4', 'Dorm Room Haircuts'), findsOneWidget);
      expect(inRow('chat-demo-4', '3 hours ago'), findsOneWidget);
      expect(find.textContaining('beard line-up', skipOffstage: false), findsNothing, reason: 'no message text');

      await goBiz(tester, BizSection.activity);
      expect(find.byType(DeskTable<(int, MyServiceEvent)>), findsOneWidget);
      for (final String heading in <String>['KIND', 'WHAT HAPPENED', 'WHEN', 'DATE']) {
        expect(find.descendant(of: keyed('biz-activity'), matching: find.text(heading)), findsOneWidget);
      }
      expect(keysStarting(tester, 'biz-event-'), hasLength(20));
      Finder inEvent(int i, String words) =>
          find.descendant(of: keyed('biz-event-$i'), matching: find.text(words, skipOffstage: false));
      expect(inEvent(0, 'Message'), findsOneWidget);
      expect(inEvent(0, 'New message about Dorm Room Haircuts'), findsOneWidget);
      expect(inEvent(0, '3 hours ago'), findsOneWidget);
      expect(inEvent(0, '2 Dec 2026, 9:00 AM'), findsOneWidget);
      expect(inEvent(1, 'Bookmark'), findsOneWidget);
      expect(inEvent(1, 'Someone bookmarked Dorm Room Haircuts'), findsOneWidget);
      expect(inEvent(19, 'Review'), findsOneWidget);
      expect(inEvent(19, 'Approved: Dorm Room Haircuts'), findsOneWidget);

      await goBiz(tester, BizSection.messages);
      await click(tester, 'biz-chat-open-chat-demo-4');
      expect(tester.widget<ConversationScreen>(find.byType(ConversationScreen)).conversationId, 'chat-demo-4');
    });

    testOnDesktop('a student with no service: the same words as the phone, in the middle of the page, with no '
        'pages in the rail', (WidgetTester tester) async {
      await openBusinessDesktop(tester, accountId: demoStudentId);
      expect(find.byKey(const Key('dash-rail')), findsOneWidget);
      expect(find.byKey(const Key('biz-empty')), findsOneWidget);
      expect(find.text('No services yet'), findsOneWidget);
      expect(find.text(myBusinessEmptyWords), findsOneWidget);
      for (final BizSection s in BizSection.values) {
        expect(find.byKey(Key('biz-nav-${s.name}')), findsNothing, reason: s.label);
      }
      expect(find.byKey(const Key('page-back')), findsOneWidget);
      expect(tester.widget<DeskButton>(find.byKey(const Key('biz-create'))).label, 'Create Service');
      await click(tester, 'biz-create');
      expect(find.byType(ServiceFormScreen), findsOneWidget);
    });

    testOnDesktop('loading, a failure with Try again, and a refusal are said in the middle of the page', (
      WidgetTester tester,
    ) async {
      final Completer<MyBusinessAnswer> held = Completer<MyBusinessAnswer>();
      final _FakeApi fake = _FakeApi(() => held.future);
      await pumpApp(
        tester,
        sessionId: demoStudentId,
        clock: () => dashNow,
        overrides: <Override>[myBusinessApiProvider.overrideWithValue(fake)],
      );
      await useWindow(tester, laptopWindow);
      await openWhileLoading(tester);
      expect(find.byKey(const Key('dash-rail')), findsOneWidget);
      expect(find.byKey(const Key('biz-loading')), findsOneWidget);
      held.complete(
        const MyBusinessNotLoaded(MyBusinessProblem(MyBusinessProblemKind.failed, 'LCM did not answer. Try again in a moment.')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('biz-unreachable')), findsOneWidget);
      expect(find.text('LCM did not answer. Try again in a moment.'), findsOneWidget);
      expect(tester.widget<DeskButton>(find.byKey(const Key('biz-try-again'))).label, 'Try again');
      expect(find.byKey(const Key('biz-open-status')), findsOneWidget);

      fake.answer = () => const MyBusinessNotLoaded(
            MyBusinessProblem(MyBusinessProblemKind.refused, 'This account is closed.'),
          );
      await click(tester, 'biz-try-again');
      expect(find.byKey(const Key('biz-refused')), findsOneWidget);
      expect(find.text('This account is closed.'), findsOneWidget);
      expect(find.byKey(const Key('biz-try-again')), findsNothing);
      expect(tester.widget<DeskButton>(find.byKey(const Key('biz-go-home'))).label, 'Back to Home');
    });

    testOnDesktop('All time: the switch beside the menu, the kicker that says which, three larger charts with the day '
        'counting started and the totals; the menu reads one service; loading, a failure and Try again', (
      WidgetTester tester,
    ) async {
      await openBusinessDesktop(tester, overrides: <Override>[_holdHistory]);
      final MyBusiness b = business(tester);
      final _HeldHistory held = _held(tester);
      expect(wordsOf(tester, 'biz-charts-period-words'), 'LAST 14 DAYS');
      expect(keyed('biz-charts-period-14'), findsOneWidget);
      // The switch sits in the panel's header, between its title and the menu.
      final double y = tester.getCenter(keyed('biz-chart-menu')).dy;
      expect((tester.getCenter(keyed('biz-charts-period-all')).dy - y).abs(), lessThan(4));
      expect(tester.getTopRight(keyed('biz-charts-period-all')).dx, lessThan(tester.getTopLeft(keyed('biz-chart-menu')).dx));

      await Scrollable.ensureVisible(tester.element(keyed('biz-charts-period-all')), alignment: 0.5);
      await tester.pumpAndSettle();
      await _pressWhileLoading(tester, 'biz-charts-period-all');
      expect(wordsOf(tester, 'biz-charts-period-words'), 'ALL TIME');
      expect(keyed('biz-charts-all-loading'), findsOneWidget);
      held.asked[0].answer.complete(
        const MyBusinessHistoryNotLoaded(MyBusinessProblem(MyBusinessProblemKind.failed, 'LCM did not answer.')),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<ErrorLine>(keyed('biz-charts-all-problem')).message, 'LCM did not answer.');
      expect(find.descendant(of: keyed('biz-charts-all-retry'), matching: find.byType(DeskButton)), findsOneWidget);
      await _pressWhileLoading(tester, 'biz-charts-all-retry');
      expect(held.asked, hasLength(2));
      await held.answer(1);
      await tester.pumpAndSettle();

      final MyBusinessHistory all = await held.demoAnswer(1);
      DeskBarChart chart(String key) => tester.widget<DeskBarChart>(keyed(key));
      expect(chart('biz-charts-all-views').title, 'Views');
      expect(chart('biz-charts-all-views').dayLabels.first, startsWith('Week of '));
      expect(_sum(chart('biz-charts-all-views').values), b.viewsTotal);
      expect(_sum(chart('biz-charts-all-bookmarks').values), b.bookmarksTotal);
      expect(_sum(chart('biz-charts-all-chats').values), b.chatsTotal);
      // Side by side.
      expect(tester.getTopLeft(keyed('biz-charts-all-bookmarks')).dy, tester.getTopLeft(keyed('biz-charts-all-views')).dy);
      expect(wordsOf(tester, 'biz-charts-all-caption'), lifetimeCaptionWords(all.countingSince!, ActivityGrain.week));
      expect(
        wordsOf(tester, 'biz-charts-all-totals'),
        '${countWords(b.viewsTotal)} views, 13 bookmarks and 5 chats in all.',
      );

      // The menu picks one service: read again, from "loading".
      await click(tester, 'biz-chart-menu');
      await _pressWhileLoading(tester, 'biz-chart-of-p04');
      expect(keyed('biz-charts-all-loading'), findsOneWidget);
      expect(held.asked[2].serviceId, 'p04');
      await held.answer(2);
      await tester.pumpAndSettle();
      final MyBusinessHistory coffee = await held.demoAnswer(2);
      expect(wordsOf(tester, 'biz-chart-showing'), 'Finals Week Coffee Runs');
      expect(wordsOf(tester, 'biz-charts-all-caption'), lifetimeCaptionWords(coffee.countingSince!, ActivityGrain.week));
      expect(_sum(chart('biz-charts-all-views').values), b.service('p04')!.viewsTotal);
      expect(
        wordsOf(tester, 'biz-charts-all-totals'),
        '${countWords(b.service('p04')!.viewsTotal)} views, 2 bookmarks and 1 chat in all.',
      );

      // Refresh reads it again.
      await click(tester, 'biz-refresh');
      expect(held.asked, hasLength(4));
      expect(held.asked[3].serviceId, 'p04');
      await held.answer(3);
      await toastGone(tester);

      // Back to 14 days: the fourteen-day charts as before.
      await click(tester, 'biz-charts-period-14');
      expect(wordsOf(tester, 'biz-charts-period-words'), 'LAST 14 DAYS');
      expect(chart('biz-chart-views').values, hasLength(14));
      expect(keyed('biz-charts-all-views'), findsNothing);
    });

    testOnDesktop('in a 1024-wide window the services table and the charts\' header fit, with nothing cut', (
      WidgetTester tester,
    ) async {
      await openBusinessDesktop(tester, size: const Size(1024, 768));
      expect(tester.takeException(), isNull);
      // A cut cell shows its whole words in a tip: none is needed here, but for the ratings' words, which the test's
      // stand-in font draws far wider than a browser does (a capital-width box per letter).
      int tips(Finder of) => find.descendant(of: of, matching: find.byType(DeskTip)).evaluate().length;
      int ratingTips = 0;
      for (final String id in serviceIds) {
        ratingTips += tips(keyed('biz-services-list-rating-$id'));
      }
      expect(tips(keyed('biz-services-list')), ratingTips);
      expect(find.descendant(of: keyed('biz-services-list'), matching: find.byType(DeskEndTwoLines)), findsNWidgets(8));
      await click(tester, 'biz-charts-period-all');
      expect(tester.takeException(), isNull);
      expect(keyed('biz-charts-all-views'), findsOneWidget);
      final Rect panel = tester.getRect(keyed('biz-charts'));
      for (final String key in <String>['biz-charts-period-all', 'biz-chart-menu', 'biz-charts-all-chats']) {
        final Rect r = tester.getRect(keyed(key));
        expect(r.right, lessThanOrEqualTo(panel.right), reason: key);
      }
    });

    testOnDesktop('it lays out at every window size, and below 1024 it is the phone\'s page again', (
      WidgetTester tester,
    ) async {
      await openBusinessDesktop(tester);
      for (final Size size in const <Size>[Size(1024, 768), Size(1200, 800), Size(1440, 900), Size(1920, 1080)]) {
        await useWindow(tester, size);
        for (final BizSection s in BizSection.values) {
          await goBiz(tester, s);
          expect(tester.takeException(), isNull, reason: '${s.label} at $size');
          expect(pageTitle(tester), s.label);
        }
        // Below 1200 the rail is icons only, and who is looking moves to the top of the page.
        expect(find.byKey(const Key('dash-title')), size.width >= 1200 ? findsOneWidget : findsNothing);
        expect(find.byKey(const Key('dash-context')), findsOneWidget);
      }
      // In the narrowest window the tiles go three to a row, so the longest label still fits on one line.
      await useWindow(tester, const Size(1024, 768));
      await goBiz(tester, BizSection.overview);
      expect(tester.getTopLeft(keyed('biz-tile-chats')).dy, tester.getTopLeft(keyed('biz-tile-views')).dy);
      expect(
        tester.getTopLeft(keyed('biz-tile-waiting')).dy,
        greaterThan(tester.getTopLeft(keyed('biz-tile-views')).dy),
      );
      expect(tester.getSize(keyed('biz-tile-waiting')).width, greaterThan(250));

      await useWindow(tester, const Size(1000, 800));
      expect(find.byKey(const Key('dash-rail')), findsNothing);
      expect(find.byKey(const Key('biz-sections')), findsOneWidget);
      expect(titlePill('Business dashboard'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
