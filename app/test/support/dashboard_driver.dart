// Test helper for the dashboards' newer pages: opens the developer or staff dashboard (or a student's business
// dashboard) on a pretend phone or in a pretend laptop window, goes to a section, and taps things the way a person
// would. The older dashboard tests
// (test/features/admin/dashboard_screen_test.dart and dashboard_desktop_test.dart) keep their own copies of these;
// the tests written since share this one.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/main_button.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/businesses/presentation/business_dashboard_cards.dart';
import 'package:lcm/features/businesses/presentation/business_dashboard_screen.dart';

import 'developer_entry.dart';
import 'pump_app.dart';

/// The moment a dashboard test starts at. A test that needs time to pass moves it.
DateTime dashNow = DateTime(2026, 12, 2, 12);

/// A laptop's browser window.
const Size laptopWindow = Size(1440, 900);

/// A widget test that runs as if in a browser on a Mac.
void testOnDesktop(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, body, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}

DemoAdminApi demoApi(WidgetTester tester) => containerOf(tester).read(demoAdminApiProvider);

ProviderContainer appContainer(WidgetTester tester) => containerOf(tester);

/// Lets a toast leave (it stays four seconds), so it is not in the way of the next tap.
Future<void> toastGone(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

String? textOf(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data;

String chipWords(WidgetTester tester, String key) => tester.widget<DashChip>(find.byKey(Key(key))).words;

/// What is typed in the box with [key].
String typedIn(WidgetTester tester, String key) => tester
    .widget<EditableText>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(EditableText)))
    .controller
    .text;

Future<void> typeIn(WidgetTester tester, String key, String words) async {
  await tester.enterText(find.byKey(Key(key)), words);
  await tester.pumpAndSettle();
}

// ─── On a phone ───────────────────────────────────────────────────────────────────────────────────────────────────

/// The phone page's own scrolling area, on whichever dashboard is open: the staff or developer one, or a student's
/// business dashboard.
Finder _pageScroll() => find
    .descendant(
      of: find.byWidgetPredicate((Widget w) => w is DashboardScreen || w is BusinessDashboardScreen),
      matching: find.byType(Scrollable),
    )
    .first;

/// Taps the thing with [key] where it is.
Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Scrolls the dashboard until [target] is on the screen, clear of the glass header at the top and of the bottom edge.
Future<void> scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 200, scrollable: _pageScroll());
  await tester.pumpAndSettle();
  final double top = tester.getRect(find.byKey(const Key('title-pill'))).bottom + 16;
  final double floor = tester.view.physicalSize.height / tester.view.devicePixelRatio - phoneSafeBottom - 24;
  final Rect rect = tester.getRect(target);
  double nudge = 0;
  if (rect.bottom > floor) nudge = floor - rect.bottom - 24;
  if (rect.top < top) nudge = top - rect.top + 24;
  if (nudge != 0) {
    await tester.drag(_pageScroll(), Offset(0, nudge), warnIfMissed: false);
    await tester.pumpAndSettle();
  }
}

/// Scrolls to the thing with [key] and taps it.
Future<void> scrollAndTap(WidgetTester tester, String key) async {
  await scrollTo(tester, find.byKey(Key(key)));
  await tapKey(tester, key);
}

/// Brings a button of an open sheet into view (a tall sheet scrolls) and taps it.
Future<void> tapInSheet(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tapKey(tester, key);
}

/// Signs in as the demo developer on the phone and opens the developer dashboard (from Account: developer_entry.dart).
Future<void> openDeveloperPhone(WidgetTester tester, {List<Override> overrides = const <Override>[]}) async {
  await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow, overrides: overrides);
  await openDeveloperEntry(tester);
}

/// Signs in as the demo college staff on the phone and opens the staff dashboard.
Future<void> openStaffPhone(WidgetTester tester) async {
  await pumpApp(tester, sessionId: demoStaffId, clock: () => dashNow);
  await tapKey(tester, 'admin-open-staff');
}

/// Shows one section of the developer dashboard on the phone (it shows one at a time).
Future<void> openSection(WidgetTester tester, DashSection section) async {
  await tester.drag(_pageScroll(), const Offset(0, 20000), warnIfMissed: false);
  await tester.pumpAndSettle();
  await scrollAndTap(tester, 'dash-section-${section.name}');
}

bool mainButtonIsOn(WidgetTester tester, String key) =>
    tester.widget<MainButton>(find.byKey(Key(key))).onPressed != null;

// ─── In a laptop's window ─────────────────────────────────────────────────────────────────────────────────────────

/// Makes the pretend screen a browser window of [size], with no notch and no home bar. Called after pumpApp, which
/// sets the phone's.
Future<void> useWindow(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = FakeViewPadding.zero;
  tester.view.viewPadding = FakeViewPadding.zero;
  await tester.pumpAndSettle();
}

/// Clicks the thing with [key], bringing it to the middle of whatever list it is in first (a row far down a table).
Future<void> click(WidgetTester tester, String key) async {
  final Finder target = find.byKey(Key(key), skipOffstage: false);
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Signs in as the demo developer in a window of [size] and opens the developer dashboard.
Future<void> openDeveloperDesktop(
  WidgetTester tester, {
  Size size = laptopWindow,
  List<Override> overrides = const <Override>[],
}) async {
  await pumpApp(tester, sessionId: demoDeveloperId, clock: () => dashNow, overrides: overrides);
  await useWindow(tester, size);
  await openDeveloperEntry(tester);
}

/// Signs in as the demo college staff in a laptop's window and opens the staff dashboard.
Future<void> openStaffDesktop(WidgetTester tester, {Size size = laptopWindow}) async {
  await pumpApp(tester, sessionId: demoStaffId, clock: () => dashNow);
  await useWindow(tester, size);
  await click(tester, 'admin-open-staff');
}

/// Opens a page from the rail.
Future<void> go(WidgetTester tester, DeskSection section) => click(tester, 'dash-nav-${section.name}');

/// The page's title, in its header.
String pageTitle(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('desk-page-title'))).data!;

bool deskButtonIsOn(WidgetTester tester, String key) => tester.widget<DeskButton>(find.byKey(Key(key))).onTap != null;

/// The keys of the rows of the table or list showing whose key starts with [prefix] followed by an id, top to
/// bottom, with the prefix cut off. Rows scrolled out of view count too.
List<String> rowIds(WidgetTester tester, String prefix, {List<String> without = const <String>[]}) {
  final List<(double, String)> found = <(double, String)>[];
  for (final Element e
      in find.byWidgetPredicate((Widget w) => w.key is ValueKey<String>, skipOffstage: false).evaluate()) {
    final String name = (e.widget.key! as ValueKey<String>).value;
    if (!name.startsWith(prefix) || without.any(name.contains)) continue;
    final RenderObject? box = e.renderObject;
    if (box is! RenderBox || !box.attached) continue;
    found.add((box.localToGlobal(Offset.zero).dy, name.substring(prefix.length)));
  }
  found.sort(((double, String) a, (double, String) b) => a.$1.compareTo(b.$1));
  return <String>[for (final (double, String) f in found) f.$2];
}

// ─── A student's business dashboard ───────────────────────────────────────────────────────────────────────────────

/// Goes to [address] the way a link would: pushed over the page that is showing.
Future<void> openAddress(WidgetTester tester, String address) async {
  // Not awaited: the push's future only finishes when the page is closed again.
  // ignore: unawaited_futures
  containerOf(tester).read(appRouterProvider).push(address);
  await tester.pumpAndSettle();
}

/// Signs in as [accountId] (the demo business owner unless a test names another) on the phone and opens the
/// business dashboard.
Future<void> openBusinessPhone(
  WidgetTester tester, {
  String accountId = demoOwnerId,
  List<Override> overrides = const <Override>[],
  Future<void> Function()? before,
}) async {
  await pumpApp(tester, sessionId: accountId, clock: () => dashNow, overrides: overrides);
  await before?.call();
  await openAddress(tester, RoutePaths.business);
}

/// The same in a laptop's window of [size].
Future<void> openBusinessDesktop(
  WidgetTester tester, {
  String accountId = demoOwnerId,
  Size size = laptopWindow,
  List<Override> overrides = const <Override>[],
  Future<void> Function()? before,
}) async {
  await pumpApp(tester, sessionId: accountId, clock: () => dashNow, overrides: overrides);
  await useWindow(tester, size);
  await before?.call();
  await openAddress(tester, RoutePaths.business);
}

/// Shows one section of the business dashboard on the phone (it shows one at a time).
Future<void> openBizSection(WidgetTester tester, BizSection section) async {
  await tester.drag(_pageScroll(), const Offset(0, 20000), warnIfMissed: false);
  await tester.pumpAndSettle();
  await scrollAndTap(tester, 'biz-section-${section.name}');
}

/// Opens a page of the business dashboard from the rail.
Future<void> goBiz(WidgetTester tester, BizSection section) => click(tester, 'biz-nav-${section.name}');
