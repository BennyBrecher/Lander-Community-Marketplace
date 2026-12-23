// Test helper: the way a developer opens the developer dashboard in the practice copy. Since the owner's decision of
// 2026-12-17 ("developer accounts should be full regular student capabilities PLUS dev stuff") a developer lands on
// Home like any student, and Account has the row that opens their dashboard, as in the server build. The dashboard
// tests used to press the button on the admin page the developer landed on; they open it this way now.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';

import 'pump_app.dart';

/// The row on Account that opens the developer dashboard.
final Finder developerEntry = find.byKey(const Key('account-dashboard-dev'), skipOffstage: false);

/// Opens Account and brings its developer dashboard row into view, without pressing it.
Future<void> showDeveloperEntry(WidgetTester tester) async {
  unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.account));
  await tester.pumpAndSettle();
  await Scrollable.ensureVisible(tester.element(developerEntry), alignment: 0.5);
  await tester.pumpAndSettle();
}

/// Opens Account and presses its developer dashboard row. [settle] false leaves the frames to the test (a page that
/// is still loading never settles).
Future<void> openDeveloperEntry(WidgetTester tester, {bool settle = true}) async {
  await showDeveloperEntry(tester);
  await tester.tap(developerEntry);
  if (settle) await tester.pumpAndSettle();
}

/// Opens the developer dashboard by its address, as if typed: for a test where Account shows no row (the server says
/// this is not a developer, or the connection is off) and the dashboard's own answer to that is what is checked.
Future<void> openDeveloperByAddress(WidgetTester tester) async {
  unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.dev));
  await tester.pumpAndSettle();
}
