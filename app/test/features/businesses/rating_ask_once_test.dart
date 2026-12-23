// The ask to rate a service opens its page with the rating sheet ("/service/<id>?rate=1"). Found in the browser runs
// of 2026-12-17: after Save the sheet came back as "Change your rating..." and stayed on top, even on the Service Hub.
// The address's ask opens the sheet once per opening of the page: never again once it was saved or closed.
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/businesses/presentation/rate_service_sheet.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);

Future<void> saveFourStars(WidgetTester tester) async {
  expect(find.byType(RateServiceSheet), findsOneWidget, reason: 'the ask opens the sheet');
  await tapInSheet(tester, 'rate-star-4');
  await tapInSheet(tester, 'rate-save');
  await toastGone(tester);
}

Future<void> askedThenSaved(WidgetTester tester, {required bool laptop}) async {
  await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
  if (laptop) await useWindow(tester, laptopWindow);
  final GoRouter router = containerOf(tester).read(appRouterProvider);
  // Pasted into the address bar, as the browser run did.
  router.go(RoutePaths.rateService('b01'));
  await tester.pumpAndSettle();
  await saveFourStars(tester);
  expect(find.byType(RateServiceSheet), findsNothing, reason: 'saved: the ask is used up');
  expect(keyed('flyer-rate-mine'), findsOneWidget);
  // Anything that makes the page draw itself again does not bring the sheet back.
  await useWindow(tester, laptop ? const Size(1300, 900) : const Size(800, 900));
  await tester.pumpAndSettle();
  expect(find.byType(RateServiceSheet), findsNothing);
  router.go(RoutePaths.services);
  await tester.pumpAndSettle();
  expect(find.byType(RateServiceSheet), findsNothing, reason: 'nothing of it on the Service Hub');
}

void main() {
  testOnPhone('on a phone: Save, and the ask in the address does not open the sheet again', (
    WidgetTester tester,
  ) async {
    await askedThenSaved(tester, laptop: false);
  });

  testOnDesktop('in a laptop window: Save, and the ask in the address does not open the sheet again', (
    WidgetTester tester,
  ) async {
    await askedThenSaved(tester, laptop: true);
  });

  testOnDesktop('closed without saving: the ask does not open it again either', (WidgetTester tester) async {
    await pumpApp(tester, sessionId: demoOwnerId, clock: () => dashNow);
    await useWindow(tester, laptopWindow);
    containerOf(tester).read(appRouterProvider).go(RoutePaths.rateService('b01'));
    await tester.pumpAndSettle();
    expect(find.byType(RateServiceSheet), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(RateServiceSheet), findsNothing);
    await useWindow(tester, const Size(1300, 900));
    await tester.pumpAndSettle();
    expect(find.byType(RateServiceSheet), findsNothing);
  });
}
