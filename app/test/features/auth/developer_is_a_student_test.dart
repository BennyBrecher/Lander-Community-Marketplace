// The practice copy's developer is a full student with the developer dashboard added (the owner's decision of
// 2026-12-17: "developer accounts should be full regular student capabilities PLUS dev stuff, it shouldnt be a
// handicap but a secure addon"), as every account already is in the server build. College staff stay as they were:
// the dashboard only.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/demo/outcome.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';
import 'package:lcm/features/bounties/data/bounty.dart';
import 'package:lcm/features/bounties/data/bounty_draft.dart';
import 'package:lcm/features/bounties/data/bounty_writes.dart';
import 'package:lcm/features/businesses/data/business.dart';
import 'package:lcm/features/businesses/data/businesses_providers.dart';
import 'package:lcm/features/businesses/data/demo_my_business.dart';
import 'package:lcm/features/businesses/data/my_business.dart';
import 'package:lcm/features/businesses/data/my_business_providers.dart';
import 'package:lcm/features/businesses/data/service_draft.dart';
import 'package:lcm/features/businesses/data/service_writes.dart';
import 'package:lcm/features/listings/data/listings_providers.dart';
import 'package:lcm/features/listings/meals/data/meal.dart';
import 'package:lcm/features/listings/meals/data/meal_words.dart';
import 'package:lcm/features/listings/meals/data/meals_providers.dart';
import 'package:lcm/features/messages/data/conversation.dart';
import 'package:lcm/features/messages/data/messages_repository.dart';

import '../../support/developer_entry.dart';
import '../../support/pump_app.dart';
import '../../support/test_container.dart';

const ServiceDraft _service = ServiceDraft(
  name: 'Dorm Laundry Fold',
  category: BusinessCategory.tailoring,
  description: 'Washes, dries and folds your laundry by Thursday night.',
  priceNote: r'$12 a load',
  hours: 'Sun–Wed drop off',
  area: 'Dorm laundry room',
);

const BountyDraft _request =
    BountyDraft(title: 'Shofar for Elul', kind: BountyKind.item, categoryId: 'other', details: "A ram's horn.", budget: '40');

/// The lamp (p2), sold by the simulated Moshe Kaplowitz (s1).
const ChatSubject _lamp = ChatSubject(kind: ChatSubjectKind.item, id: 'p2', title: 'Desk lamp', route: '/listing/p2');

Future<ProviderContainer> _as(String id) => makeContainer(stored: <String, Object>{sessionKey: id});

void main() {
  test('the two meanings: staff use only the dashboard; staff and developers may open one; a student neither', () {
    expect(AccountRole.collegeStaff.usesDashboardOnly, isTrue);
    expect(AccountRole.developer.usesDashboardOnly, isFalse);
    expect(AccountRole.student.usesDashboardOnly, isFalse);
    expect(AccountRole.collegeStaff.mayOpenDashboard, isTrue);
    expect(AccountRole.developer.mayOpenDashboard, isTrue);
    expect(AccountRole.student.mayOpenDashboard, isFalse);
  });

  test('the practice developer has what a practice student has: a college, a major and a year', () {
    expect(demoDeveloper.tenantId, demoStudent.tenantId);
    expect(demoDeveloper.major, isNotEmpty);
    expect(demoDeveloper.classYear, isNotNull);
  });

  group('the practice developer does what a student does', () {
    test('creates a service, posts a request, bookmarks, messages and gives a meal', () async {
      final ProviderContainer c = await _as(demoDeveloperId);
      expect(c.read(signedInStudentIdProvider), demoDeveloperId);
      expect(await c.read(serviceWritesProvider).create(_service), isA<Succeeded>());
      expect(c.read(myServicesProvider).map((Business b) => b.name), contains('Dorm Laundry Fold'));
      expect(c.read(bountyWritesProvider).post(_request), isA<Succeeded>());
      c.read(savedListingIdsProvider.notifier).toggle('p2');
      expect(c.read(savedListingIdsProvider), contains('p2'));
      final SendAttempt sent =
          c.read(messagesWritesProvider).send(peerId: 's1', peerName: 'Moshe Kaplowitz', subject: _lamp, text: 'Hi');
      expect(sent.conversationId, isNotNull, reason: 'not refused');
      expect(await c.read(mealsApiProvider).offer(MealType.dinner), isNot(mealsForStudents));
      expect(await c.read(myBusinessApiProvider).load(), isA<MyBusinessLoaded>());
    });

    test('and still reviews services, as a developer', () async {
      final ProviderContainer c = await _as(demoDeveloperId);
      expect(c.read(serviceWritesProvider).approve('b25'), isA<Succeeded>());
    });

    test('college staff are as before: no service, no request, no message, no meal, no business dashboard', () async {
      final ProviderContainer c = await _as(demoStaffId);
      expect(c.read(signedInStudentIdProvider), isNull);
      expect(await c.read(serviceWritesProvider).create(_service), isA<NotAllowed>());
      expect(c.read(bountyWritesProvider).post(_request), isA<NotAllowed>());
      final SendAttempt sent =
          c.read(messagesWritesProvider).send(peerId: 's1', peerName: 'Moshe Kaplowitz', subject: _lamp, text: 'Hi');
      expect(await sent.outcome, isA<NotAllowed>());
      expect(await c.read(mealsApiProvider).offer(MealType.dinner), mealsForStudents);
      final MyBusinessAnswer business = await c.read(myBusinessApiProvider).load();
      expect(business, const MyBusinessNotLoaded(demoStaffRunNoServices));
    });
  });

  testOnPhone('the developer lands on Home, and Account has the developer dashboard row, which opens it', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoDeveloperId);
    final String at = containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.path;
    expect(at, RoutePaths.home);
    expect(find.byKey(const Key('tab-home')), findsWidgets, reason: 'the student app, tabs and all');
    await openDeveloperEntry(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(titlePill('Developer dashboard'), findsOneWidget);
  });

  testOnPhone('college staff still land on the admin dashboard, and the student pages send them back to it', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, sessionId: demoStaffId);
    final ProviderContainer c = containerOf(tester);
    String at() => c.read(appRouterProvider).routerDelegate.currentConfiguration.uri.path;
    expect(at(), RoutePaths.admin);
    c.read(appRouterProvider).go(RoutePaths.bookmarks);
    await tester.pumpAndSettle();
    expect(at(), RoutePaths.admin);
  });
}
