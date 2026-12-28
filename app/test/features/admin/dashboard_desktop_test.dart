// Widget tests of the DESKTOP layout of the developer and staff dashboards and of the status page: what a laptop
// or desktop browser gets from 1024 points wide (features/admin/presentation/dashboard_desktop.dart). Driven the way
// a person would with a mouse and a keyboard, against the demo build's in-memory stand-in. No server is involved.
//
// The phone layout's tests are in dashboard_screen_test.dart. The two layouts share their data, their words and
// their actions, so what is checked HERE is what differs: the rail and its pages, the tables, the dialogs and the
// keyboard, and that nothing on the phone is missing here (and nothing here is missing on the phone).
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/brand_spinner.dart';
import 'package:lcm/core/demo/demo_network.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/util/words.dart' show keepLastTwo;
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_shell.dart' show DeskRailItem;
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/admin/presentation/dashboard_system.dart';
import 'package:lcm/features/admin/presentation/status_screen.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';

import '../../support/developer_entry.dart';
import '../../support/pump_app.dart';

/// The moment every test here starts at.
late DateTime now;

/// The four windows the layout is checked at: a small laptop (or a tablet on its side), two common laptops, and a
/// desktop monitor.
const List<Size> windows = <Size>[Size(1024, 768), Size(1280, 800), Size(1440, 900), Size(1920, 1080)];
const Size laptop = Size(1440, 900);

/// A widget test that runs as if in a browser on a Mac.
void testOnDesktop(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, body, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}

/// Makes the pretend screen a browser window of [size], with no notch and no home bar. Called after pumpApp, which
/// sets the phone's.
Future<void> useWindow(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = FakeViewPadding.zero;
  tester.view.viewPadding = FakeViewPadding.zero;
  await tester.pumpAndSettle();
}

/// Taps the thing with [key], bringing it to the middle of whatever list it is in first (a row far down a table,
/// a rail item in a short window), so the tap lands on it and not on something drawn over where it was.
Future<void> tapKey(WidgetTester tester, String key) async {
  final Finder target = find.byKey(Key(key), skipOffstage: false);
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Signs in as the demo developer in a window of [size] and opens the developer dashboard. [before] runs once the
/// app is up and before the dashboard opens: where a test changes the stand-in's made-up data.
Future<void> openDeveloperDesktop(
  WidgetTester tester, {
  Size size = laptop,
  List<Object> overrides = const <Object>[],
  Future<void> Function()? before,
  bool byAddress = false,
}) async {
  await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now, overrides: overrides.cast());
  await useWindow(tester, size);
  await before?.call();
  // [byAddress] types its address instead: for a test whose "server" refuses, so Account shows no row.
  await (byAddress ? openDeveloperByAddress(tester) : openDeveloperEntry(tester));
}

/// Opens a page from the rail.
Future<void> go(WidgetTester tester, DeskSection section) => tapKey(tester, 'dash-nav-${section.name}');

DemoAdminApi demoApi(WidgetTester tester) => containerOf(tester).read(demoAdminApiProvider);

/// Goes to [location] the way a typed address would.
Future<void> goTo(WidgetTester tester, String location) async {
  containerOf(tester).read(appRouterProvider).go(location);
  await tester.pumpAndSettle();
}

/// Lets a toast leave (it stays four seconds).
Future<void> toastGone(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

/// The page's title, in its header.
String pageTitle(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('desk-page-title'))).data!;

bool buttonIsOn(WidgetTester tester, String key) => tester.widget<DeskButton>(find.byKey(Key(key))).onTap != null;

String chipWords(WidgetTester tester, String key) => tester.widget<DashChip>(find.byKey(Key(key))).words;

/// Every key on the screen (drawn or scrolled out of view) that starts with [prefix], except those holding one of
/// [without]: the names two layouts are compared by.
Set<String> keysStarting(WidgetTester tester, String prefix, {List<String> without = const <String>[]}) => <String>{
  for (final Element e
      in find.byWidgetPredicate((Widget w) => w.key is ValueKey<String>, skipOffstage: false).evaluate())
    if ((e.widget.key! as ValueKey<String>).value case final String name
        when name.startsWith(prefix) && !without.any(name.contains))
      name,
};

/// The made-up data both layouts are compared on: a closed account, an unlisted listing, the test-data college loaded
/// (so its made-up sellers are among the students), and so a few lines in the log.
Future<void> stirTheData(WidgetTester tester) async {
  final DemoAdminApi api = demoApi(tester);
  expect(await api.setStudentClosed('s1', closed: true), isNull);
  expect(await api.setListingListed('item-2', listed: false, reason: 'The photos are not of this item.'), isNull);
  expect((await api.populateDemo()).valueOrNull, isNotNull);
}

/// The demo stand-in, noting the name of every call made to it.
class _Noting extends DemoAdminApi {
  _Noting({required super.clock, required super.caller});

  final List<String> calls = <String>[];

  @override
  Future<AdminAnswer<AdminAccess>> access() {
    calls.add('access');
    return super.access();
  }

  @override
  Future<AdminAnswer<CloudOverview>> cloudOverview({bool refresh = false}) {
    calls.add('cloudOverview');
    return super.cloudOverview(refresh: refresh);
  }

  @override
  Future<AdminAnswer<MonthCost>> monthCost({required bool refresh}) {
    calls.add('monthCost');
    return super.monthCost(refresh: refresh);
  }

  @override
  Future<AdminAnswer<SystemHealth>> health() {
    calls.add('health');
    return super.health();
  }

  @override
  Future<AdminAnswer<List<CollegeRow>>> colleges() {
    calls.add('colleges');
    return super.colleges();
  }

  @override
  Future<AdminAnswer<CollegeSummary>> collegeSummary({String? collegeId}) {
    calls.add('collegeSummary');
    return super.collegeSummary(collegeId: collegeId);
  }

  @override
  Future<AdminAnswer<AdminList<StudentRow>>> findStudents({String? query, String? collegeId}) {
    calls.add('findStudents');
    return super.findStudents(query: query, collegeId: collegeId);
  }

  @override
  Future<AdminAnswer<AdminList<ListingRow>>> findListings({String? query, String? collegeId, bool? listed}) {
    calls.add('findListings');
    return super.findListings(query: query, collegeId: collegeId, listed: listed);
  }

  @override
  Future<AdminAnswer<AdminList<ReviewService>>> reviewQueue({String? collegeId}) {
    calls.add('reviewQueue');
    return super.reviewQueue(collegeId: collegeId);
  }

  @override
  Future<AdminAnswer<LoginsList>> logins({String? query}) {
    calls.add('logins');
    return super.logins(query: query);
  }

  @override
  Future<AdminAnswer<DemoCollegeStatus>> demoStatus() {
    calls.add('demoStatus');
    return super.demoStatus();
  }

  @override
  Future<AdminAnswer<List<AuditEntry>>> auditLog({String? beforeId}) {
    calls.add('auditLog');
    return super.auditLog(beforeId: beforeId);
  }
}

/// The demo stand-in, holding back "what may I open?" and the students until the test lets them go, so the
/// "loading" states can be looked at.
class _Held extends DemoAdminApi {
  _Held({required super.clock, required super.caller});

  final Completer<void> mayAnswerAccess = Completer<void>();
  final Completer<void> mayAnswerStudents = Completer<void>();

  @override
  Future<AdminAnswer<AdminAccess>> access() async {
    await mayAnswerAccess.future;
    return super.access();
  }

  @override
  Future<AdminAnswer<AdminList<StudentRow>>> findStudents({String? query, String? collegeId}) async {
    await mayAnswerStudents.future;
    return super.findStudents(query: query, collegeId: collegeId);
  }
}

void main() {
  setUp(() => now = DateTime(2026, 12, 2, 12));

  group('the rail and its pages', () {
    testOnDesktop('every section the phone has is a page of the rail, and the rail says who is looking', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      // Not the phone's pushed page: no glass header, no strip of section chips.
      expect(find.byKey(const Key('title-pill')), findsNothing);
      expect(find.byKey(const Key('dash-sections')), findsNothing);
      final Rect rail = tester.getRect(find.byKey(const Key('dash-rail')));
      expect(rail.left, 0);
      expect(rail.width, AppDesk.railWide);
      // Fixed down the whole left side, under the strip that says this is a practice copy.
      final Rect strip = tester.getRect(find.byKey(const Key('dash-practice-strip')));
      expect(strip.top, 0);
      expect(strip.width, laptop.width);
      expect(rail.top, strip.bottom);
      expect(rail.bottom, laptop.height);

      // Who is looking, in words (SRS 4.1.4), under the same keys as on the phone.
      expect(tester.widget<Text>(find.byKey(const Key('dash-title'))).data, 'Developer dashboard');
      expect(
        find.descendant(of: find.byKey(const Key('dash-context')), matching: find.text('Developer · All colleges')),
        findsOneWidget,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('dash-scope'))).data,
        'Everything here is checked again by the server. The dangerous actions ask twice.',
      );
      expect(find.byKey(const Key('dash-status-link')), findsOneWidget);
      expect(find.byKey(const Key('page-back')), findsOneWidget);
      // The number of services waiting, beside the review queue.
      expect(chipWords(tester, 'dash-nav-review-count'), '3');

      // The landing page.
      expect(pageTitle(tester), 'Overview');
      expect(find.byKey(const Key('dash-overview')), findsOneWidget);

      // One page per phone section, under the phone section's own name, each showing that section's content.
      const Map<DashSection, List<String>> shows = <DashSection, List<String>>{
        DashSection.health: <String>['dash-health', 'dash-health-build', 'dash-health-database', 'dash-health-refresh'],
        DashSection.aws: <String>[
          'dash-database',
          'dash-email',
          'dash-machine',
          'dash-alarms',
          'dash-storage',
          'dash-cost',
          'dash-database-refresh',
        ],
        DashSection.colleges: <String>['dash-colleges', 'dash-figures', 'dash-colleges-add', 'dash-college-lander'],
        DashSection.students: <String>['dash-students', 'dash-students-search', 'dash-students-search-go'],
        DashSection.listings: <String>['dash-listings', 'dash-listings-search', 'dash-listings-any'],
        DashSection.services: <String>['dash-services', 'dash-services-search', 'dash-services-kind-menu'],
        DashSection.requests: <String>['dash-requests', 'dash-requests-search', 'dash-requests-any'],
        DashSection.review: <String>['dash-review', 'dash-review-svc-1', 'dash-review-svc-3'],
        DashSection.ratings: <String>['dash-ratings', 'dash-ratings-all', 'dash-ratings-college-menu'],
        DashSection.logins: <String>['dash-logins', 'dash-logins-search'],
        DashSection.staff: <String>['dash-staff', 'dash-staff-invite', 'dash-invite-invite-3'],
        DashSection.categories: <String>['dash-categories', 'dash-categories-add', 'dash-categories-board-item'],
        DashSection.rules: <String>[
          'dash-rules',
          'dash-rule:interest.view_points',
          'dash-rule:retention.unlisted_days',
        ],
        DashSection.demo: <String>['dash-demo', 'dash-demo-none', 'dash-demo-load'],
        DashSection.log: <String>['dash-log', 'dash-log-empty', 'dash-log-refresh'],
        DashSection.mealMenu: <String>['dash-meal-menu'],
        DashSection.majors: <String>['dash-majors', 'dash-majors-add', 'dash-major:6'],
      };
      for (final DashSection section in DashSection.values) {
        await go(tester, DeskSection.of(section));
        expect(pageTitle(tester), section.label, reason: section.name);
        for (final String key in shows[section]!) {
          expect(find.byKey(Key(key), skipOffstage: false), findsOneWidget, reason: '${section.name}: $key');
        }
      }
      // One page at a time: the last one opened is the only one there.
      expect(find.byKey(const Key('dash-health')), findsNothing);
      expect(find.byKey(const Key('dash-students')), findsNothing);
    });

    testOnDesktop('the same facts as the phone: Health in three panels, AWS in six', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.health);
      expect(find.text('Up to date (4f1c2a9)'), findsOneWidget);
      expect(find.text('Answering in 4 ms'), findsOneWidget);
      expect(find.text('PostgreSQL 18.3'), findsOneWidget);
      expect(find.textContaining('Runs out in 88 days'), findsOneWidget);
      // Three panels, side by side.
      final List<Rect> panels = <Rect>[
        for (final String title in <String>['Server', 'Database', 'Sign-in and HTTPS'])
          tester.getRect(find.ancestor(of: find.text(title), matching: find.byType(DeskPanel)).first),
      ];
      expect(panels[0].top, panels[1].top);
      expect(panels[1].top, panels[2].top);
      expect(panels[0].right, lessThan(panels[1].left));
      expect(panels[1].right, lessThan(panels[2].left));

      await go(tester, DeskSection.aws);
      expect(chipWords(tester, 'dash-database-status'), 'Available');
      expect(find.text('17.2 GB free of 20 GB'), findsOneWidget);
      expect(find.text('Sandbox: mail reaches confirmed addresses only.'), findsOneWidget);
      expect(find.text('2.1 %'), findsOneWidget);
      expect(find.text('In alarm'), findsOneWidget);
      expect(find.text('48.3 MB'), findsOneWidget);
      // Three columns of panels at this width: database, email and machine start level.
      final Rect database = tester.getRect(find.byKey(const Key('dash-database')));
      final Rect email = tester.getRect(find.byKey(const Key('dash-email')));
      final Rect machine = tester.getRect(find.byKey(const Key('dash-machine')));
      expect(database.top, email.top);
      expect(email.top, machine.top);
      expect(database.right, lessThan(email.left));
      expect(email.right, lessThan(machine.left));
      // The dangerous action is apart from the soft one, on a row of its own below it, and it is the red one.
      final Rect snapshot = tester.getRect(find.byKey(const Key('dash-database-snapshot')));
      final Rect stop = tester.getRect(find.byKey(const Key('dash-database-stop')));
      expect(stop.top, greaterThan(snapshot.bottom));
      expect(
        tester
            .widget<DeskButton>(
              find.descendant(of: find.byKey(const Key('dash-database-stop')), matching: find.byType(DeskButton)),
            )
            .colour,
        AppColors.danger,
      );
    });

    testOnDesktop('college staff get the same shell with their three pages, and see only their own college', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoStaffId, clock: () => now);
      await useWindow(tester, laptop);
      await tapKey(tester, 'admin-open-staff');

      expect(find.byKey(const Key('dash-rail')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('dash-title'))).data, 'Staff dashboard');
      expect(
        find.descendant(
          of: find.byKey(const Key('dash-context')),
          matching: find.text('College staff · Lander College'),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('dash-scope'))).data,
        "You see Lander College's services, ratings and figures only.",
      );
      // Three pages (the ratings since 2026-12-14), and none of a developer's.
      expect(keysStarting(tester, 'dash-nav-', without: <String>['count']), <String>{
        'dash-nav-review',
        'dash-nav-ratings',
        'dash-nav-figures',
      });
      expect(find.byKey(const Key('dash-status-link')), findsNothing);

      // It lands on the review queue: Lander's waiting services only.
      expect(pageTitle(tester), 'Review queue');
      expect(find.byKey(const Key('dash-review-svc-1')), findsOneWidget);
      expect(find.byKey(const Key('dash-review-svc-2')), findsOneWidget);
      expect(find.byKey(const Key('dash-review-svc-3')), findsNothing, reason: "another college's service");
      expect(chipWords(tester, 'dash-nav-review-count'), '2');

      // Approving moves the count in the rail.
      await tapKey(tester, 'dash-review-approve-svc-1');
      expect(find.text('Approved. Weekend Bike Repair is on the Lander College Service Hub.'), findsOneWidget);
      expect(find.byKey(const Key('dash-review-svc-1')), findsNothing);
      expect(chipWords(tester, 'dash-nav-review-count'), '1');
      await toastGone(tester);
      await tapKey(tester, 'dash-review-approve-svc-2');
      expect(find.byKey(const Key('dash-review-empty')), findsOneWidget);
      expect(find.byKey(const Key('dash-nav-review-count')), findsNothing, reason: 'nothing is waiting');
      await toastGone(tester);

      // Their own college's figures, with no way to choose another.
      await tapKey(tester, 'dash-nav-figures');
      expect(pageTitle(tester), 'College figures');
      expect(tester.widget<Text>(find.byKey(const Key('dash-figures-college'))).data, 'Lander College');
      expect(find.byKey(const Key('dash-figures-college-menu')), findsNothing);
      expect(tester.widget<DeskBarChart>(find.byKey(const Key('dash-figures-listings'))).values, hasLength(14));
      for (final String card in <String>['health', 'database', 'cost', 'colleges', 'students', 'listings', 'logins']) {
        expect(find.byKey(Key('dash-$card'), skipOffstage: false), findsNothing, reason: card);
      }
    });

    testOnDesktop('in a window narrower than 1200 the rail is icons only, each with its name in a tooltip, and who '
        'is looking moves to the top of the page', (WidgetTester tester) async {
      await openDeveloperDesktop(tester, size: const Size(1024, 768));
      expect(tester.getRect(find.byKey(const Key('dash-rail'))).width, AppDesk.railNarrow);
      expect(find.byKey(const Key('dash-title')), findsNothing);
      // Still said, across the top of the page, clear of the rail.
      final Rect context = tester.getRect(find.byKey(const Key('dash-context')));
      expect(context.left, greaterThan(AppDesk.railNarrow));
      expect(find.byKey(const Key('dash-scope')), findsOneWidget);
      // Every page is still there, and named.
      for (final DashSection section in DashSection.values) {
        expect(
          find.descendant(
            of: find.byKey(Key('dash-nav-${section.name}')),
            // The review queue's tooltip carries its count too, and so does Ratings' (its open reports).
            matching: find.byTooltip(switch (section) {
              DashSection.review => 'Review queue, 3 waiting',
              DashSection.ratings => 'Ratings, 1 waiting',
              _ => section.label,
            }),
          ),
          findsOneWidget,
          reason: section.label,
        );
      }
      await go(tester, DeskSection.students);
      expect(pageTitle(tester), 'Students');
    });

    // Export F's look, P20: with "Majors" added the entries no longer fit a window this short.
    for (final double height in <double>[800, 720]) {
      testOnDesktop('at 1280 by ${height.round()} the rail\'s pages scroll above its foot, and each can be pressed', (
        WidgetTester tester,
      ) async {
        await openDeveloperDesktop(tester, size: Size(1280, height));
        Finder keyed(String key) => find.byKey(Key(key), skipOffstage: false);
        Finder entry(DeskSection s) => keyed('dash-nav-${s.name}');
        final Finder area = find.ancestor(of: entry(DeskSection.overview), matching: find.byType(Scrollable)).first;
        final ScrollableState list = tester.state<ScrollableState>(area);
        final Rect room = tester.getRect(area);
        final Rect foot = tester
            .getRect(keyed('dash-status-link'))
            .expandToInclude(tester.getRect(find.byKey(const Key('page-back'))));
        expect(room.bottom, lessThanOrEqualTo(foot.top));
        expect(foot.bottom, lessThanOrEqualTo(height));
        expect(list.position.maxScrollExtent, greaterThan(0), reason: 'the entries do not all fit');

        /// What shows of an entry: the list cuts off the rest.
        Rect shows(DeskSection s) => tester.getRect(entry(s)).intersect(room);
        for (final double at in <double>[0, list.position.maxScrollExtent / 2, list.position.maxScrollExtent]) {
          list.position.jumpTo(at);
          await tester.pumpAndSettle();
          for (final DeskSection s in DeskSection.forDevelopers) {
            if (shows(s).height > 0) expect(shows(s).overlaps(foot), isFalse, reason: '${s.name} at $at');
          }
        }
        for (final DeskSection s in DeskSection.forDevelopers.reversed) {
          await Scrollable.ensureVisible(tester.element(entry(s)), alignment: 0.5);
          await tester.pumpAndSettle();
          expect(shows(s), tester.getRect(entry(s)), reason: '${s.name} is wholly in view');
          await tester.tapAt(tester.getCenter(entry(s)));
          await tester.pumpAndSettle();
          expect(tester.widget<DeskRailItem>(entry(s)).entry.selected, isTrue, reason: '${s.name} opened');
        }
        expect(tester.takeException(), isNull);
      });
    }

    testOnDesktop('nothing overflows or is cut on any page at 1024, 1280, 1440 and 1920 wide', (
      WidgetTester tester,
    ) async {
      // A widget that does not fit throws in a test, so walking every page at every width is the check.
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
      await useWindow(tester, windows.first);
      await stirTheData(tester);
      await openDeveloperEntry(tester);
      for (final Size window in windows) {
        await useWindow(tester, window);
        for (final DeskSection section in DeskSection.forDevelopers) {
          await go(tester, section);
          expect(tester.takeException(), isNull, reason: '${section.name} at ${window.width}');
          // The page keeps to the window: nothing is laid out past its right edge.
          final Rect page = tester.getRect(find.byKey(const Key('desk-page-title')));
          expect(page.right, lessThanOrEqualTo(window.width));
        }
        // And the content never grows wider than its limit, however wide the window.
        await go(tester, DeskSection.students);
        final Rect table = tester.getRect(find.byKey(const Key('dash-students')));
        expect(table.width, lessThanOrEqualTo(AppDesk.maxContent));
        expect(table.right, lessThanOrEqualTo(window.width - AppDesk.gutter));
      }
    });
  });

  group('the Overview', () {
    testOnDesktop('re-presents what the sections show, each tile opens its section, and it reads nothing the phone '
        'waits for a tap to read (above all not the month\'s cost)', (WidgetTester tester) async {
      late final _Noting api;
      await openDeveloperDesktop(
        tester,
        overrides: <Object>[
          adminApiProvider.overrideWith(
            (Ref ref) => api = _Noting(
              clock: () => now,
              caller: () => const DemoCaller(role: AccountRole.developer),
            ),
          ),
        ],
      );
      expect(pageTitle(tester), 'Overview');
      String valueOf(String tile) => tester.widget<DeskTile>(find.byKey(Key('dash-overview-$tile'))).value;
      String? detailOf(String tile) => tester.widget<DeskTile>(find.byKey(Key('dash-overview-$tile'))).detail;
      expect(valueOf('server'), 'Up to date');
      expect(detailOf('server'), 'Server started 2 days ago');
      expect(valueOf('database'), 'Available');
      expect(detailOf('database'), '17.2 GB free of 20 GB');
      expect(valueOf('email'), '14 of 200');
      expect(valueOf('alarms'), '1 in alarm');
      expect(detailOf('alarms'), 'of 3 alarms');
      expect(valueOf('review'), '3 waiting');
      expect(valueOf('records'), '17 students');
      expect(detailOf('records'), '13 listings in 2 colleges');
      // The three daily charts, side by side, and the newest lines of the log (none yet).
      final Rect signUps = tester.getRect(find.byKey(const Key('dash-overview-signups')));
      final Rect listings = tester.getRect(find.byKey(const Key('dash-overview-listings')));
      final Rect messages = tester.getRect(find.byKey(const Key('dash-overview-messages')));
      expect(signUps.top, listings.top);
      expect(listings.top, messages.top);
      expect(signUps.right, lessThan(listings.left));
      expect(listings.right, lessThan(messages.left));
      expect(tester.widget<DeskBarChart>(find.byKey(const Key('dash-overview-listings'))).values, hasLength(14));
      expect(find.byKey(const Key('dash-overview-log-empty'), skipOffstage: false), findsOneWidget);

      // NOT ONE CALL the dashboard did not already make when it opened, and never the cost.
      const Set<String> opening = <String>{
        'access',
        'cloudOverview',
        'colleges',
        'reviewQueue',
        'health',
        'collegeSummary',
        'auditLog',
      };
      expect(api.calls.toSet(), opening);
      expect(api.calls, isNot(contains('monthCost')));
      expect(api.costReadings, 0);

      // "Refresh" reads the same things again, and still not the cost.
      await tapKey(tester, 'dash-overview-refresh');
      expect(api.calls.toSet(), opening);
      expect(api.calls.where((String c) => c == 'health'), hasLength(2));
      expect(api.costReadings, 0);

      // Each tile opens its section.
      const Map<String, String> opens = <String, String>{
        'server': 'Health',
        'database': 'AWS',
        'email': 'AWS',
        'alarms': 'AWS',
        'review': 'Review queue',
        'records': 'Colleges',
      };
      for (final MapEntry<String, String> tile in opens.entries) {
        await go(tester, DeskSection.overview);
        await tapKey(tester, 'dash-overview-${tile.key}');
        expect(pageTitle(tester), tile.value, reason: tile.key);
      }
      // Even on the AWS page the cost waits for its own button.
      await go(tester, DeskSection.aws);
      expect(find.byKey(const Key('dash-cost-unread'), skipOffstage: false), findsOneWidget);
      expect(api.calls, isNot(contains('monthCost')));
      await tapKey(tester, 'dash-cost-read');
      expect(api.costReadings, 1);
      expect(
        find.descendant(of: find.byKey(const Key('dash-cost-amount')), matching: find.text(r'$3.41')),
        findsOneWidget,
      );
    });

    testOnDesktop('a change made on another page shows in the newest activity, and on a server with no AWS settings '
        'one calm tile stands in for the three AWS tiles', (WidgetTester tester) async {
      await openDeveloperDesktop(
        tester,
        before: () async {
          demoApi(tester).awsConfigured = false;
          await stirTheData(tester);
        },
      );
      expect(find.byKey(const Key('dash-overview-aws-off')), findsOneWidget);
      expect(find.text(cloudNotConfiguredWords), findsOneWidget);
      for (final String tile in <String>['database', 'email', 'alarms']) {
        expect(find.byKey(Key('dash-overview-$tile')), findsNothing, reason: tile);
      }
      expect(find.byType(ErrorLine), findsNothing, reason: 'calm, not an error');
      // The three changes made before the dashboard opened, newest first.
      expect(find.text('Loaded the test-data college'), findsOneWidget);
      expect(find.text('Unlisted a listing'), findsOneWidget);
      expect(find.text('Closed an account'), findsOneWidget);
      // The AWS page says the same, in one panel.
      await go(tester, DeskSection.aws);
      expect(find.byKey(const Key('dash-aws-off')), findsOneWidget);
      expect(find.byKey(const Key('dash-database')), findsNothing);
      expect(find.byKey(const Key('dash-database-refresh')), findsNothing);
    });
  });

  group('parity with the phone: the same rows and the same actions for the same made-up data', () {
    /// What the PHONE shows of one section: every key starting with [prefix], with every "Show more" pressed.
    Future<Set<String>> onPhone(WidgetTester tester, DashSection section, String prefix) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
      await stirTheData(tester);
      await openDeveloperEntry(tester);
      await tester.tap(find.byKey(Key('dash-section-${section.name}')));
      await tester.pumpAndSettle();
      final Finder more = find.textContaining(RegExp(r'^Show \d+ more$'), skipOffstage: false);
      if (more.evaluate().isNotEmpty) {
        await tester.ensureVisible(more);
        await tester.pumpAndSettle();
        await tester.tap(more);
        await tester.pumpAndSettle();
      }
      return keysStarting(tester, prefix);
    }

    /// What the DESKTOP layout shows of the same section. [menus] are the keys of the menus to open first, whose
    /// lines carry keys the phone has as chips or words.
    Future<Set<String>> onDesktop(
      WidgetTester tester,
      DashSection section,
      String prefix, {
      bool Function(String key)? isMenu,
      List<String> without = const <String>[],
    }) async {
      // Take the phone's app down first, so this one starts from the same made-up data and not from what was done.
      await tester.pumpWidget(const SizedBox.shrink());
      await openDeveloperDesktop(tester, before: () => stirTheData(tester));
      await go(tester, DeskSection.of(section));
      final Set<String> found = keysStarting(tester, prefix, without: without);
      if (isMenu != null) {
        // Open each menu in turn and collect what its lines are called.
        for (final String menu in keysStarting(tester, prefix).where(isMenu).toList()) {
          await tapKey(tester, menu);
          found.addAll(keysStarting(tester, prefix, without: without));
          await press(tester, LogicalKeyboardKey.escape);
        }
      }
      return found;
    }

    testOnDesktop('students: every row, every chip, every role, close or reopen, and delete', (
      WidgetTester tester,
    ) async {
      final Set<String> phone = await onPhone(tester, DashSection.students, 'dash-student-');
      final Set<String> desktop = await onDesktop(
        tester,
        DashSection.students,
        'dash-student-',
        isMenu: (String key) => key.contains('-role-menu-'),
        without: <String>['-role-menu-'],
      );
      expect(desktop, phone);
      // The data is what was stirred: 17 people and 4 made-up sellers, one account closed.
      expect(phone, contains('dash-student-reopen-s1'));
      expect(phone, contains('dash-student-closed-s1'));
      expect(phone.where((String k) => k.startsWith('dash-student-seed-seed-')), hasLength(4), reason: 'the chips');
      expect(phone, contains('dash-student-role-developer-s2'));
      expect(phone, isNot(contains('dash-student-role-developer-seed-1')), reason: 'a made-up seller gets no role');
      expect(phone.where((String k) => k.startsWith('dash-student-delete-')), hasLength(21));
    });

    testOnDesktop('students: the search and the college filter are the same controls', (WidgetTester tester) async {
      final Set<String> phone = await onPhone(tester, DashSection.students, 'dash-students-');
      final Set<String> desktop = await onDesktop(
        tester,
        DashSection.students,
        'dash-students-',
        isMenu: (String key) => key.endsWith('-college-menu'),
        without: <String>['-college-menu'],
      );
      expect(desktop, phone);
      expect(
        phone,
        containsAll(<String>['dash-students-search', 'dash-students-search-go', 'dash-students-college-all']),
      );
    });

    testOnDesktop('listings: every row, its state, unlist or put back, and delete; and the same filters', (
      WidgetTester tester,
    ) async {
      final Set<String> phoneRows = await onPhone(tester, DashSection.listings, 'dash-listing-');
      final Set<String> phoneFilters = keysStarting(tester, 'dash-listings-');
      final Set<String> desktopRows = await onDesktop(tester, DashSection.listings, 'dash-listing-');
      expect(desktopRows, phoneRows);
      expect(phoneRows, contains('dash-listing-restore-item-2'));
      expect(
        phoneRows.where((String k) => k.startsWith('dash-listing-delete-')),
        hasLength(24),
        reason: '13 and 8 invented, 3 real',
      );
      final Set<String> desktopFilters = keysStarting(tester, 'dash-listings-', without: <String>['-college-menu']);
      await tapKey(tester, 'dash-listings-college-menu');
      desktopFilters.addAll(keysStarting(tester, 'dash-listings-', without: <String>['-college-menu']));
      expect(desktopFilters, phoneFilters);
      expect(phoneFilters, containsAll(<String>['dash-listings-any', 'dash-listings-up', 'dash-listings-unlisted']));
    });

    testOnDesktop('sign-ins, the review queue, the colleges and the activity log', (WidgetTester tester) async {
      for (final (DashSection section, String prefix) in <(DashSection, String)>[
        (DashSection.logins, 'dash-login-'),
        (DashSection.logins, 'dash-logins-'),
        (DashSection.review, 'dash-review-'),
        (DashSection.colleges, 'dash-college-'),
        (DashSection.colleges, 'dash-colleges-'),
        (DashSection.log, 'dash-log-'),
        (DashSection.demo, 'dash-demo-'),
      ]) {
        final Set<String> phone = await onPhone(tester, section, prefix);
        final Set<String> desktop = await onDesktop(tester, section, prefix);
        expect(desktop, phone, reason: prefix);
        expect(phone, isNotEmpty, reason: prefix);
      }
    });

    testOnDesktop('a college\'s figures: the same six figures, the same three charts, the same chooser', (
      WidgetTester tester,
    ) async {
      final Set<String> phone = await onPhone(tester, DashSection.colleges, 'dash-figures-');
      final List<String> phoneFacts = <String>[
        for (final DashFact f in tester.widgetList<DashFact>(
          find.descendant(
            of: find.byKey(const Key('dash-figures')),
            matching: find.byType(DashFact, skipOffstage: false),
            skipOffstage: false,
          ),
        ))
          '${f.label}: ${f.value}',
      ];
      final List<int> phoneBars = tester
          .widget<DashBars>(find.byKey(const Key('dash-figures-messages'), skipOffstage: false))
          .values;

      final Set<String> desktop = await onDesktop(
        tester,
        DashSection.colleges,
        'dash-figures-',
        isMenu: (String key) => key.endsWith('-college-menu'),
        without: <String>['-college-menu'],
      );
      expect(desktop, phone);
      final List<String> desktopFacts = <String>[
        for (final DashFact f in tester.widgetList<DashFact>(
          find.descendant(
            of: find.byKey(const Key('dash-figures')),
            matching: find.byType(DashFact, skipOffstage: false),
            skipOffstage: false,
          ),
        ))
          '${f.label}: ${f.value}',
      ];
      // The same six, read row by row; in the panel they are laid out in columns, so only their order in the tree
      // differs.
      expect(desktopFacts, unorderedEquals(phoneFacts));
      expect(desktopFacts, hasLength(6));
      expect(
        tester.widget<DeskBarChart>(find.byKey(const Key('dash-figures-messages'), skipOffstage: false)).values,
        phoneBars,
      );
    });

    testOnDesktop('Health and AWS: fact for fact the phone\'s cards', (WidgetTester tester) async {
      Future<List<String>> facts(WidgetTester tester) async => <String>[
        for (final DashFact f in tester.widgetList<DashFact>(find.byType(DashFact, skipOffstage: false)))
          '${f.label}: ${f.value}',
      ];

      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
      await openDeveloperEntry(tester);
      final List<String> phoneHealth = await facts(tester);
      await tester.tap(find.byKey(const Key('dash-section-aws')));
      await tester.pumpAndSettle();
      final List<String> phoneAws = await facts(tester);
      final Set<String> phoneAwsKeys = keysStarting(
        tester,
        'dash-',
        without: <String>['dash-section', 'dash-context', 'dash-scope', 'dash-status-link'],
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.health);
      expect(await facts(tester), phoneHealth);
      // Health's own eight, and the two of the Matching card that shares the section since 2026-12-17 (the embedder
      // and its model; dashboard_matching_test.dart).
      expect(phoneHealth, hasLength(10));
      await go(tester, DeskSection.aws);
      expect(await facts(tester), phoneAws);
      expect(phoneAws.length, greaterThan(15));
      expect(
        keysStarting(
          tester,
          'dash-',
          without: <String>['dash-nav', 'dash-context', 'dash-scope', 'dash-status-link', 'dash-rail', 'dash-title'],
        ),
        phoneAwsKeys,
      );
    });
  });

  group('the tables', () {
    testOnDesktop('students: a row is short, its actions are at its end with the red one last and apart, the header '
        'stays put while the rows scroll, and the count follows the search', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.students);
      expect(find.text('17 students'), findsOneWidget);
      // Every row the server answered with, not eight and "Show more".
      expect(find.textContaining('Show'), findsNothing);
      expect(keysStarting(tester, 'dash-student-delete-'), hasLength(17));

      final Finder firstRow = find.byKey(const Key('dash-student-s2'));
      final Rect row = tester.getRect(firstRow);
      expect(row.height, inInclusiveRange(44, 52), reason: 'a dense row');
      // Soft action, then the red one, at the row's right end.
      final Rect close = tester.getRect(find.byKey(const Key('dash-student-close-s2')));
      final Rect delete = tester.getRect(find.byKey(const Key('dash-student-delete-s2')));
      expect(close.left, greaterThan(row.center.dx));
      expect(delete.left, greaterThan(close.right + 8), reason: 'a gap and a line between them');
      expect(delete.right, lessThanOrEqualTo(row.right));
      expect(tester.widget<DeskIconButton>(find.byKey(const Key('dash-student-delete-s2'))).colour, AppColors.danger);
      expect(
        find.descendant(
          of: find.byKey(const Key('dash-student-delete-s2')),
          matching: find.byTooltip('Delete for good…'),
        ),
        findsOneWidget,
      );

      // The header row stays where it is while the rows scroll under it.
      final Finder heading = find.text('STUDENT');
      final double headingTop = tester.getRect(heading).top;
      final double rowTop = row.top;
      await tester.drag(firstRow, const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.getRect(heading).top, headingTop);
      expect(tester.getRect(find.byKey(const Key('dash-student-s2'), skipOffstage: false)).top, lessThan(rowTop));

      // The mouse over a row tints it.
      final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      final Finder third = find.byKey(const Key('dash-student-s4'));
      Color tintOf(Finder row) =>
          tester.widget<ColoredBox>(find.descendant(of: row, matching: find.byType(ColoredBox)).first).color;
      expect(tintOf(third), AppColors.transparent);
      await mouse.moveTo(tester.getRect(third).centerLeft + const Offset(40, 0));
      await tester.pumpAndSettle();
      expect(tintOf(third), AppColors.rowHover);
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(tintOf(third), AppColors.transparent);

      // A search: Enter in the box runs it, and the count and the rows follow.
      await tester.enterText(find.byKey(const Key('dash-students-search')), 'kaplowitz');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('1 student'), findsOneWidget);
      expect(find.byKey(const Key('dash-student-s1')), findsOneWidget);
      expect(find.byKey(const Key('dash-student-s2')), findsNothing);
      // A search that finds nothing says so, in the list's own sentence.
      await tester.enterText(find.byKey(const Key('dash-students-search')), 'nobody at all');
      await tapKey(tester, 'dash-students-search-go');
      expect(find.byKey(const Key('dash-students-empty')), findsOneWidget);
      expect(find.text('No student matches.'), findsOneWidget);
      expect(find.text('0 students'), findsOneWidget);
    });

    testOnDesktop('a role is changed from the menu in its column; a made-up seller is offered none', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester, before: () => stirTheData(tester));
      await go(tester, DeskSection.students);
      await tester.enterText(find.byKey(const Key('dash-students-search')), 'dov.brenner');
      await tapKey(tester, 'dash-students-search-go');
      expect(find.byKey(const Key('dash-student-role-developer-s2')), findsNothing, reason: 'inside the closed menu');
      await tapKey(tester, 'dash-student-role-menu-s2');
      // College staff join only by invitation (2026-12-20): the menu never offers it.
      expect(find.text('Make college staff'), findsNothing);
      expect(find.text('Make a developer'), findsOneWidget);
      expect(find.text('Make a student'), findsNothing, reason: 'the role they hold is not offered');
      await tapKey(tester, 'dash-student-role-developer-s2');
      expect(find.text('Make dov.brenner a developer?'), findsOneWidget);
      expect(find.text('They are a student now.'), findsOneWidget);
      await tapKey(tester, 'dash-role-confirm');
      expect(find.text('dov.brenner is now a developer.'), findsOneWidget);
      expect(tester.widget<DeskMenuButton>(find.byKey(const Key('dash-student-role-menu-s2'))).label, 'Developer');
      await toastGone(tester);

      // A made-up seller of the test-data college: marked, and no menu.
      await tester.enterText(find.byKey(const Key('dash-students-search')), 'seed.lcm.invalid');
      await tapKey(tester, 'dash-students-search-go');
      expect(keysStarting(tester, 'dash-student-seed-seed-'), hasLength(4), reason: 'each is marked');
      expect(keysStarting(tester, 'dash-student-role-menu-'), isEmpty);
    });

    testOnDesktop('listings: unlist, put back and delete from the row; the filters narrow the list', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.listings);
      expect(find.text('16 listings'), findsOneWidget);
      await tapKey(tester, 'dash-listings-unlisted');
      expect(find.text('1 listing'), findsOneWidget);
      expect(chipWords(tester, 'dash-listing-status-item-9'), 'Unlisted');
      expect(find.textContaining('unlisted 3 days ago'), findsOneWidget);
      await tapKey(tester, 'dash-listings-any');
      await tapKey(tester, 'dash-listings-college-menu');
      await tapKey(tester, 'dash-listings-college-sample');
      expect(find.text('2 listings'), findsOneWidget);
      await tapKey(tester, 'dash-listings-college-menu');
      await tapKey(tester, 'dash-listings-college-all');

      await tester.enterText(find.byKey(const Key('dash-listings-search')), 'desk lamp');
      await tapKey(tester, 'dash-listings-search-go');
      await tapKey(tester, 'dash-listing-unlist-item-2');
      expect(find.text('Unlist "Desk lamp with a USB port"?'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('dash-unlist-reason')), 'The photos are not of this lamp.');
      await tester.pumpAndSettle();
      await tapKey(tester, 'dash-unlist-confirm');
      expect(chipWords(tester, 'dash-listing-status-item-2'), 'Unlisted');
      await toastGone(tester);
      await tapKey(tester, 'dash-listing-restore-item-2');
      expect(chipWords(tester, 'dash-listing-status-item-2'), 'Up');
      await toastGone(tester);
      await tapKey(tester, 'dash-listing-delete-item-2');
      expect(find.text('This would remove 6 messages, 1 conversation, 4 listing views and 1 listing.'), findsOneWidget);
      expect(buttonIsOn(tester, 'dash-delete-listing-confirm'), isFalse);
      await tester.enterText(find.byKey(const Key('dash-delete-listing-reason')), 'The photos are not of this lamp.');
      await tester.enterText(find.byKey(const Key('dash-delete-listing-typed')), 'Desk lamp with a USB port');
      await tester.pumpAndSettle();
      await tapKey(tester, 'dash-delete-listing-confirm');
      expect(find.text('Removed 6 messages, 1 conversation, 4 listing views and 1 listing.'), findsOneWidget);
      await tapKey(tester, 'dash-delete-listing-done');
      expect(find.byKey(const Key('dash-listings-empty')), findsOneWidget);
    });

    testOnDesktop('the colleges page: the table, "Add a college" in the header, and the figures follow the college '
        'chosen', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.colleges);
      expect(find.byKey(const Key('dash-college-lander')), findsOneWidget);
      expect(find.byKey(const Key('dash-college-sample')), findsOneWidget);
      expect(find.text('student.touro.edu, touro.edu'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('dash-figures-college'))).data, 'Lander College');
      // The three charts side by side, under the figures.
      final Rect a = tester.getRect(find.byKey(const Key('dash-figures-signups')));
      final Rect b = tester.getRect(find.byKey(const Key('dash-figures-listings')));
      final Rect c = tester.getRect(find.byKey(const Key('dash-figures-messages')));
      expect(a.top, b.top);
      expect(b.top, c.top);
      expect(a.right, lessThan(b.left));
      expect(b.right, lessThan(c.left));

      await tapKey(tester, 'dash-college-figures-sample');
      expect(tester.widget<Text>(find.byKey(const Key('dash-figures-college'))).data, 'Sample College (demo)');
      expect(buttonIsOn(tester, 'dash-college-figures-sample'), isFalse, reason: 'it is the one showing');
      await tapKey(tester, 'dash-figures-college-menu');
      await tapKey(tester, 'dash-figures-college-lander');
      expect(tester.widget<Text>(find.byKey(const Key('dash-figures-college'))).data, 'Lander College');

      // "Add a college" is the page's own button, at the top right.
      final Rect add = tester.getRect(find.byKey(const Key('dash-colleges-add')));
      expect(add.top, lessThan(tester.getRect(find.byKey(const Key('dash-colleges'))).top));
      expect(add.right, greaterThan(laptop.width - 200));
    });

    testOnDesktop('a server with no Keycloak admin login says so calmly in the sign-ins table; and a table whose '
        'request fails keeps the page, with the sentence and Try again inside it', (WidgetTester tester) async {
      await openDeveloperDesktop(tester, before: () async => demoApi(tester).keycloakConfigured = false);
      await go(tester, DeskSection.logins);
      expect(find.byKey(const Key('dash-logins-unconfigured')), findsOneWidget);
      expect(find.textContaining('That is normal on a laptop.'), findsOneWidget);
      expect(find.byType(ErrorLine), findsNothing);

      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.filtered);
      await go(tester, DeskSection.students);
      expect(find.byKey(const Key('dash-students-problem')), findsOneWidget);
      expect(find.byKey(const Key('dash-rail')), findsOneWidget, reason: 'the page is kept');
      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      await tapKey(tester, 'dash-students-retry');
      expect(find.byKey(const Key('dash-students-problem')), findsNothing);
      expect(find.text('17 students'), findsOneWidget);
    });

    testOnDesktop('the activity log is a table of when, who, what and which college, with older lines on request', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester, before: () => stirTheData(tester));
      await go(tester, DeskSection.log);
      for (final String heading in <String>['WHEN', 'WHO', 'WHAT', 'COLLEGE']) {
        expect(find.text(heading), findsOneWidget);
      }
      expect(keysStarting(tester, 'dash-log-', without: <String>['refresh']), hasLength(3));
      expect(find.text('Closed an account'), findsOneWidget);
      expect(find.text('lcm.developer'), findsNWidgets(3));
      expect(find.text('2 Dec 2026, 12:00 PM'), findsNWidgets(3));
      expect(find.byKey(const Key('dash-log-older')), findsNothing, reason: 'fewer than a page of lines');
      // Refresh is the page's button.
      await tapKey(tester, 'dash-log-refresh');
      expect(keysStarting(tester, 'dash-log-', without: <String>['refresh']), hasLength(3));
    });
  });

  group('dialogs and the keyboard', () {
    testOnDesktop('a confirmation is a dialog in the middle of the window, with the phone sheet\'s words and keys; '
        'the box has the keyboard, Enter confirms only once the words match, and Escape cancels', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.aws);
      await tapKey(tester, 'dash-database-stop');

      // The same words as the phone's sheet.
      expect(find.text('Stop the database?'), findsOneWidget);
      expect(find.text('This stops the database server $demoDatabaseName.'), findsOneWidget);
      expect(
        find.text('While it is stopped, nobody can sign in to LCM or use it, and this dashboard cannot load.'),
        findsOneWidget,
      );
      expect(
        find.text('To start it again, open the public status page and type the start passphrase.'),
        findsOneWidget,
      );
      expect(find.text('AWS starts a stopped database by itself after 7 days.'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('dash-stop-type-this'))).data, demoDatabaseName);

      // In the middle of the window, not along its bottom edge, and no wider than a dialog.
      final Rect title = tester.getRect(find.byKey(const Key('dash-stop-title')));
      final Rect confirm = tester.getRect(find.byKey(const Key('dash-stop-confirm')));
      final Rect cancel = tester.getRect(find.byKey(const Key('dash-stop-cancel')));
      expect(title.left, greaterThan(laptop.width / 2 - 320));
      expect(confirm.right, lessThan(laptop.width / 2 + 320));
      expect((title.top + confirm.bottom) / 2, moreOrLessEquals(laptop.height / 2, epsilon: 60));
      expect(confirm.bottom, lessThan(laptop.height - 120), reason: 'not a sheet at the bottom edge');
      // The two buttons side by side at its foot: Cancel, then the main one.
      expect(cancel.center.dy, moreOrLessEquals(confirm.center.dy, epsilon: 1));
      expect(cancel.right, lessThan(confirm.left));

      // The box has the keyboard from the start.
      EditableText box() => tester.widget<EditableText>(
        find.descendant(of: find.byKey(const Key('dash-stop-typed')), matching: find.byType(EditableText)),
      );
      expect(box().focusNode.hasFocus, isTrue);

      // Enter with nothing typed, and with nearly the name: nothing happens, the dialog stays.
      expect(buttonIsOn(tester, 'dash-stop-confirm'), isFalse);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Stop the database?'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('dash-stop-typed')), 'lcm-demo');
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Stop the database?'), findsOneWidget);
      expect(demoApi(tester).databaseStatus, 'available');

      // Escape cancels: nothing was stopped.
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.text('Stop the database?'), findsNothing);
      expect(demoApi(tester).databaseStatus, 'available');

      // Open again, type the name, press Enter: it confirms.
      await tapKey(tester, 'dash-database-stop');
      expect(box().focusNode.hasFocus, isTrue);
      await tester.enterText(find.byKey(const Key('dash-stop-typed')), demoDatabaseName);
      await tester.pumpAndSettle();
      expect(buttonIsOn(tester, 'dash-stop-confirm'), isTrue);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Stop the database?'), findsNothing, reason: 'the dialog closed');
      expect(demoApi(tester).databaseStatus, 'stopping');
      expect(chipWords(tester, 'dash-database-status'), 'Stopping');
      expect(find.byKey(const Key('dash-database-stop')), findsNothing);
      expect(find.byKey(const Key('dash-database-stop-note')), findsOneWidget);
      expect(find.byKey(const Key('dash-database-open-status')), findsOneWidget);
      // The toast is a short pill in the middle of the window's foot, not one as wide as the window.
      final Rect toast = tester.getRect(find.byKey(const Key('toast')));
      expect(toast.width, lessThanOrEqualTo(dashToastDeskWidth));
      expect(toast.center.dx, moreOrLessEquals(laptop.width / 2, epsilon: 1));

      // The panel follows AWS by itself while the database is between two states.
      now = now.add(demoStopTakes);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(chipWords(tester, 'dash-database-status'), 'Stopped');
    });

    testOnDesktop('a dialog with nothing to type: Enter confirms, Escape cancels, Enter on "Cancel" cancels, and a '
        'click outside closes it', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.students);
      await tester.enterText(find.byKey(const Key('dash-students-search')), 'kaplowitz');
      await tapKey(tester, 'dash-students-search-go');

      // Escape.
      await tapKey(tester, 'dash-student-close-s1');
      expect(find.text('Close the account of moshe.kaplowitz?'), findsOneWidget);
      expect(find.textContaining('Nothing else of theirs is removed'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.text('Close the account of moshe.kaplowitz?'), findsNothing);
      expect(find.byKey(const Key('dash-student-close-s1')), findsOneWidget, reason: 'still open');

      // A click outside.
      await tapKey(tester, 'dash-student-close-s1');
      await tester.tapAt(const Offset(40, 40));
      await tester.pumpAndSettle();
      expect(find.text('Close the account of moshe.kaplowitz?'), findsNothing);
      expect(find.byKey(const Key('dash-student-close-s1')), findsOneWidget);

      // Tab reaches Cancel first, then the main button; Enter on Cancel cancels.
      await tapKey(tester, 'dash-student-close-s1');
      await press(tester, LogicalKeyboardKey.tab);
      expect(
        Focus.of(
          tester.element(find.descendant(of: find.byKey(const Key('dash-close-cancel')), matching: find.byType(Text))),
        ).hasFocus,
        isTrue,
      );
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Close the account of moshe.kaplowitz?'), findsNothing);
      expect(find.byKey(const Key('dash-student-close-s1')), findsOneWidget, reason: 'cancelled, not closed');

      // Enter with the keyboard on no button: the main button.
      await tapKey(tester, 'dash-student-close-s1');
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Closed the account of moshe.kaplowitz.'), findsOneWidget);
      expect(find.byKey(const Key('dash-student-closed-s1')), findsOneWidget);
      expect(find.byKey(const Key('dash-student-reopen-s1')), findsOneWidget);
    });

    testOnDesktop('deleting a student: the preview, the typed username, what was removed, and Enter on "Done"', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.students);
      await tester.enterText(find.byKey(const Key('dash-students-search')), 'kaplowitz');
      await tapKey(tester, 'dash-students-search-go');
      await tapKey(tester, 'dash-student-delete-s1');
      expect(find.text('Delete moshe.kaplowitz for good?'), findsOneWidget);
      expect(find.byKey(const Key('dash-delete-student-permanent')), findsOneWidget);
      expect(
        find.text(
          'This would remove 8 listing views, 2 listings, 12 messages, 2 conversations, 2 requests, 1 notification setting '
          'and 1 student.',
        ),
        findsOneWidget,
      );
      expect(buttonIsOn(tester, 'dash-delete-student-confirm'), isFalse);
      await tester.enterText(find.byKey(const Key('dash-delete-student-typed')), 'moshe.kaplowitz');
      await tester.pumpAndSettle();
      // Enter in the box presses the button.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dash-delete-student-done-title')), findsOneWidget);
      expect(
        find.text(
          'Removed 8 listing views, 2 listings, 12 messages, 2 conversations, 2 requests, 1 notification setting and '
          '1 student.',
        ),
        findsOneWidget,
      );
      expect(find.text('Their sign-in was removed too.'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byKey(const Key('dash-delete-student-done-title')), findsNothing);
      expect(find.byKey(const Key('dash-students-empty')), findsOneWidget);
    });

    testOnDesktop('an action that needs a fresh sign-in shows the server\'s reason and "Sign in again" in the dialog', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester, before: () async => demoApi(tester).signInIsStale = true);
      await go(tester, DeskSection.aws);
      await tapKey(tester, 'dash-database-stop');
      await tester.enterText(find.byKey(const Key('dash-stop-typed')), demoDatabaseName);
      await tester.pumpAndSettle();
      await tapKey(tester, 'dash-stop-confirm');
      expect(find.text(keepLastTwo(freshSignInSentence)), findsOneWidget);
      expect(find.byKey(const Key('dash-stop-sign-in-again')), findsOneWidget);
      expect(
        find.byKey(const Key('dash-stop-confirm')),
        findsNothing,
        reason: 'the one main button is now Sign in again',
      );
      expect(demoApi(tester).databaseStatus, 'available');
      await tapKey(tester, 'dash-stop-sign-in-again');
      expect(find.byKey(const Key('dash-stop-signed-in-again')), findsOneWidget);
      expect(buttonIsOn(tester, 'dash-stop-confirm'), isTrue, reason: 'what was typed is kept');
      await tapKey(tester, 'dash-stop-confirm');
      expect(demoApi(tester).databaseStatus, 'stopping');
    });

    testOnDesktop('adding a college: a dialog with the first box ready, the server\'s sentence under the entry it is '
        'about, and Enter sends the form', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.colleges);
      await tapKey(tester, 'dash-colleges-add');
      expect(
        tester
            .widget<EditableText>(
              find.descendant(of: find.byKey(const Key('dash-college-name')), matching: find.byType(EditableText)),
            )
            .focusNode
            .hasFocus,
        isTrue,
      );
      await tester.enterText(find.byKey(const Key('dash-college-name')), 'Yeshiva University');
      await tester.enterText(find.byKey(const Key('dash-college-short')), 'yu');
      await tester.enterText(find.byKey(const Key('dash-college-domains')), 'yu.com');
      await tester.pumpAndSettle();
      await tapKey(tester, 'dash-college-submit');
      expect(find.text('"yu.com" is not a school email ending. It must end in .edu.'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('dash-college-domains')), 'yu.edu, mail.yu.edu');
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dash-college-submit')), findsNothing, reason: 'the dialog closed');
      expect(find.text('mail.yu.edu, yu.edu'), findsOneWidget);
      expect(find.text('College added. Students with its email endings can now sign up.'), findsOneWidget);
      // And "Cancel" is there for a change of mind.
      await toastGone(tester);
      await tapKey(tester, 'dash-colleges-add');
      await tapKey(tester, 'dash-college-cancel');
      expect(find.byKey(const Key('dash-college-submit')), findsNothing);
    });

    testOnDesktop('the keyboard goes through the rail first, then the page; Enter and Space press what it is on; and '
        'what the keyboard is on is outlined', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);

      /// The key of the rail item (or page control) the keyboard is on.
      String? focused() {
        final BuildContext? at = FocusManager.instance.primaryFocus?.context;
        if (at == null) return null;
        String? name;
        at.visitAncestorElements((Element e) {
          final Key? key = e.widget.key;
          if (key is ValueKey<String> && (key.value.startsWith('dash-') || key.value == 'page-back')) {
            name = key.value;
            return false;
          }
          return true;
        });
        return name;
      }

      // Tab: every rail item in order, top to bottom, before anything on the page.
      // The rail holds every page and, at its foot, the status page and the way back.
      // The logo comes first: it goes Home (2026-12-20).
      final int inRail = DeskSection.forDevelopers.length + 3;
      final List<String> order = <String>[];
      for (int i = 0; i < inRail + 1; i++) {
        await press(tester, LogicalKeyboardKey.tab);
        order.add(focused() ?? '');
      }
      expect(order.sublist(0, inRail), <String>[
        'dash-rail-home',
        for (final DeskSection s in DeskSection.forDevelopers) 'dash-nav-${s.name}',
        'dash-status-link',
        'page-back',
      ]);
      expect(order[inRail], 'dash-overview-refresh', reason: 'then the page, from its header');

      // Shift+Tab back into the rail, to Health, and Enter opens it.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      for (int i = 0; i < inRail - 2; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(focused(), 'dash-nav-health');
      await press(tester, LogicalKeyboardKey.enter);
      expect(pageTitle(tester), 'Health');
      // Space presses too.
      await press(tester, LogicalKeyboardKey.tab);
      expect(focused(), 'dash-nav-aws');
      await press(tester, LogicalKeyboardKey.space);
      expect(pageTitle(tester), 'AWS');

      // What the keyboard is on is outlined; a click takes the keyboard too but leaves no outline behind.
      bool ringOn(String key) => tester
          .widgetList<CustomPaint>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(CustomPaint)))
          .any((CustomPaint p) => p.foregroundPainter is DeskFocusRing && (p.foregroundPainter! as DeskFocusRing).show);
      expect(ringOn('dash-nav-aws'), isTrue);
      expect(ringOn('dash-nav-health'), isFalse);
      await go(tester, DeskSection.students);
      expect(focused(), 'dash-nav-students', reason: 'a click takes the keyboard');
      expect(ringOn('dash-nav-students'), isFalse, reason: 'and leaves no ring');

      // On a table page: the rest of the rail, then the toolbar, then the table row by row. (The text on the page can
      // be selected with the mouse, but that is not a stop for Tab.)
      final List<String> restOfRail = <String>[
        for (final DeskSection s
            in DeskSection.forDevelopers.skipWhile((DeskSection s) => s != DeskSection.students).skip(1))
          'dash-nav-${s.name}',
      ];
      final List<String> onStudents = <String>[];
      for (int i = 0; i < restOfRail.length + 8; i++) {
        await press(tester, LogicalKeyboardKey.tab);
        onStudents.add(focused() ?? '');
      }
      expect(onStudents, <String>[
        ...restOfRail,
        'dash-status-link',
        'page-back',
        'dash-students-search',
        'dash-students-search-go',
        'dash-students-college-menu',
        'dash-student-role-menu-s2',
        'dash-student-close-s2',
        'dash-student-delete-s2',
      ]);
      expect(ringOn('dash-student-delete-s2'), isTrue);

      // The role menu by keyboard: back two stops to it, Enter opens it, the down arrow goes into it, Enter chooses,
      // and Escape leaves the dialog that opened. Tab away from an open menu closes it.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(focused(), 'dash-student-role-menu-s2');
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Make a developer'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Make dov.brenner a developer?'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.text('Make dov.brenner a developer?'), findsNothing);
      expect(focused(), 'dash-student-role-menu-s2', reason: 'the keyboard is back where it was');
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Make a developer'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.tab);
      expect(find.text('Make a developer'), findsNothing, reason: 'Tab left the menu, which closed');
      await press(tester, LogicalKeyboardKey.tab);
      expect(focused(), 'dash-student-delete-s2');

      // Enter on the focused red button opens its dialog, and Escape closes it.
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Delete dov.brenner for good?'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.text('Delete dov.brenner for good?'), findsNothing);

      // On the AWS page Tab finishes one panel before the next, wherever the panels sit.
      await go(tester, DeskSection.aws);
      // The rest of the rail after AWS comes first, then the rail's two links, then the page.
      final int beforeThePage =
          DeskSection.forDevelopers.length - DeskSection.forDevelopers.indexOf(DeskSection.aws) - 1 + 2;
      final List<String> onAws = <String>[];
      for (int i = 0; i < beforeThePage + 6; i++) {
        await press(tester, LogicalKeyboardKey.tab);
        onAws.add(focused() ?? '');
      }
      // (The Queues panel has no buttons. Since it joined the page the cost panel sits higher than the foot of the
      // email panel, so its button comes before the email panel's two.)
      expect(onAws.sublist(beforeThePage), <String>[
        'dash-database-refresh',
        'dash-database-snapshot',
        'dash-database-stop',
        'dash-cost-read',
        'dash-email-address',
        'dash-email-add',
      ]);
    });
  });

  group('when the dashboard cannot open', () {
    testOnDesktop('an account the server says is a plain student gets one plain sentence and a way Home, and no '
        'data', (WidgetTester tester) async {
      await openDeveloperDesktop(
        tester,
        byAddress: true,
        overrides: <Object>[
          adminApiProvider.overrideWith(
            (Ref ref) => DemoAdminApi.as(
              const DemoCaller(role: AccountRole.student, id: 'someone', username: 'someone'),
              clock: () => now,
            ),
          ),
        ],
      );
      expect(find.byKey(const Key('dash-rail')), findsOneWidget, reason: 'still the desktop page');
      expect(find.byKey(const Key('dash-not-for-you')), findsOneWidget);
      expect(find.text("This page is for LCM's developers"), findsOneWidget);
      expect(
        find.text('It holds the tools that run LCM. Your account cannot open it, and nothing was loaded.'),
        findsOneWidget,
      );
      expect(keysStarting(tester, 'dash-nav-'), isEmpty, reason: 'no pages to go to');
      expect(find.byKey(const Key('dash-overview')), findsNothing);
      expect(find.byKey(const Key('dash-open-staff')), findsNothing);
      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();
      // The demo developer is a student with the dashboard added (2026-12-17): their home is Home.
      expect(containerOf(tester).read(appRouterProvider).routerDelegate.currentConfiguration.uri.path, RoutePaths.home);
    });

    testOnDesktop('college staff who ask for the developer dashboard are pointed at their own', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoStaffId, clock: () => now);
      await useWindow(tester, laptop);
      await goTo(tester, RoutePaths.dev);
      expect(find.text("This page is for LCM's developers"), findsOneWidget);
      expect(find.byKey(const Key('dash-overview')), findsNothing);
      await tapKey(tester, 'dash-open-staff');
      expect(tester.widget<Text>(find.byKey(const Key('dash-title'))).data, 'Staff dashboard');
      expect(find.byKey(const Key('dash-review')), findsOneWidget);
    });

    testOnDesktop('with no connection it says so and offers Try again and the status page', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
      await useWindow(tester, laptop);
      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.none);
      // Typed as an address: with no connection Account cannot learn that this is a developer, so it shows no row.
      await openDeveloperByAddress(tester);
      expect(find.byKey(const Key('dash-unreachable')), findsOneWidget);
      expect(find.text('The dashboard could not load'), findsOneWidget);
      expect(find.text("LCM can't reach its server from this network. Try again."), findsOneWidget);
      expect(find.byKey(const Key('dash-open-status')), findsOneWidget);
      // In the middle of the page beside the rail.
      final Rect notice = tester.getRect(find.byKey(const Key('dash-unreachable')));
      expect(notice.center.dx, moreOrLessEquals((AppDesk.railWide + laptop.width) / 2, epsilon: 2));

      containerOf(tester).read(demoConnectionProvider.notifier).choose(DemoConnection.normal);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dash-overview')), findsOneWidget);
      expect(chipWords(tester, 'dash-nav-review-count'), '3', reason: 'read once the dashboard opened');
    });
  });

  group('while an answer is on its way', () {
    testOnDesktop('the page says it is checking what may be opened, then a table says it is loading', (
      WidgetTester tester,
    ) async {
      late final _Held api;
      await pumpApp(
        tester,
        sessionId: demoDeveloperId,
        clock: () => now,
        overrides: <Object>[
          adminApiProvider.overrideWith(
            (Ref ref) => api = _Held(
              clock: () => now,
              caller: () => const DemoCaller(role: AccountRole.developer),
            ),
          ),
        ].cast(),
      );
      await useWindow(tester, laptop);
      // Typed as an address: Account's row waits for the same answer this test holds back, so it is not drawn yet.
      unawaited(containerOf(tester).read(appRouterProvider).push(RoutePaths.dev));
      // Not pumpAndSettle: the spinner never settles.
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const Key('dash-rail')), findsOneWidget);
      expect(find.byKey(const Key('dash-checking')), findsOneWidget);
      expect(find.text('Checking what you may open…'), findsOneWidget);
      // The mark and the words together are in the middle of the page beside the rail (round 9 F3: they stood 180
      // points left of it, because the row was in the middle and the words were at the row's start).
      final double rail = tester.getRect(find.byKey(const Key('dash-rail'))).right;
      final double start = tester.getRect(find.byType(BrandSpinner)).left;
      final double end = tester.getRect(find.text('Checking what you may open…')).right;
      expect((start + end) / 2, closeTo((rail + laptop.width) / 2, 1));
      expect(keysStarting(tester, 'dash-nav-'), isEmpty, reason: 'nothing to go to until the server has answered');
      expect(find.byKey(const Key('dash-overview')), findsNothing);

      api.mayAnswerAccess.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dash-checking')), findsNothing);
      expect(find.byKey(const Key('dash-overview')), findsOneWidget);

      await tester.tap(find.byKey(const Key('dash-nav-students')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(pageTitle(tester), 'Students');
      expect(find.byKey(const Key('dash-students-loading')), findsOneWidget);
      expect(find.byKey(const Key('dash-students-search')), findsOneWidget, reason: 'the toolbar is there already');
      expect(find.textContaining('students'), findsNothing, reason: 'no count until there is an answer');
      api.mayAnswerStudents.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dash-students-loading')), findsNothing);
      expect(find.text('17 students'), findsOneWidget);
    });
  });

  group('the status page on a desktop', () {
    testOnDesktop('signed out: a page of its own with the answer at the left and "Right now" at the right', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, clock: () => now);
      await useWindow(tester, laptop);
      await tapKey(tester, 'login-status');
      expect(find.byKey(const Key('title-pill')), findsNothing, reason: 'not the phone\'s pushed page');
      expect(tester.widget<Text>(find.byKey(const Key('status-title'))).data, 'IS LCM UP?');
      expect(find.text('LCM is up'), findsOneWidget);
      expect(find.text('The server and its database both answer.'), findsOneWidget);
      expect(find.text('You can sign in now.'), findsOneWidget);
      String rowWords(String key) =>
          tester.widget<DashChip>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(DashChip))).words;
      expect(rowWords('status-server'), 'Answering');
      expect(rowWords('status-database'), 'Answering');
      // Side by side.
      final Rect answer = tester.getRect(find.byKey(const Key('status-up')));
      final Rect card = tester.getRect(find.byKey(const Key('status-card')));
      expect(answer.right, lessThanOrEqualTo(card.left));
      expect(card.right - answer.left, lessThanOrEqualTo(AppDesk.statusWidth));
      expect(find.byKey(const Key('status-passphrase')), findsNothing, reason: 'nothing to start');
      await tapKey(tester, 'status-leave');
      expect(find.byKey(const Key('sign-in-card')), findsOneWidget);
    });

    testOnDesktop('the database is stopped: the passphrase box has the keyboard, Enter starts, and the page says '
        'when it answers again', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
      await useWindow(tester, laptop);
      expect((await demoApi(tester).stopDatabase(demoDatabaseName)).valueOrNull, 'stopping');
      now = now.add(demoStopTakes);
      containerOf(tester).read(sessionProvider.notifier).signOut();
      await tester.pumpAndSettle();
      await tapKey(tester, 'login-status');

      expect(find.text('The database is not answering'), findsOneWidget);
      expect(find.text('Nobody can sign in or use LCM while it is off.'), findsOneWidget);
      expect(find.text('A developer can start it here with the start passphrase.'), findsOneWidget);
      final EditableText box = tester.widget<EditableText>(
        find.descendant(of: find.byKey(const Key('status-passphrase')), matching: find.byType(EditableText)),
      );
      expect(box.obscureText, isTrue);
      expect(box.focusNode.hasFocus, isTrue);
      expect(buttonIsOn(tester, 'status-start'), isFalse);

      // A wrong passphrase: the server's sentence, and the box is emptied.
      await tester.enterText(find.byKey(const Key('status-passphrase')), 'open sesame');
      await tester.pumpAndSettle();
      expect(buttonIsOn(tester, 'status-start'), isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('That passphrase is not right.'), findsOneWidget);
      expect(demoApi(tester).databaseStatus, 'stopped');

      // The right one, by its button.
      await tester.enterText(find.byKey(const Key('status-passphrase')), demoStartPassphrase);
      await tester.pumpAndSettle();
      await tapKey(tester, 'status-start');
      expect(find.textContaining('AWS says the database is starting.'), findsOneWidget);
      expect(find.byKey(const Key('status-passphrase')), findsNothing);

      now = now.add(demoStartTakes);
      await tester.pump(statusCheckEvery);
      await tester.pumpAndSettle();
      expect(find.text('LCM is up'), findsOneWidget);
      expect(find.text('The database is answering again.'), findsOneWidget);
    });

    testOnDesktop('it lays out at every window size, and below 1024 it is the phone\'s page again', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, clock: () => now);
      for (final Size window in windows) {
        await useWindow(tester, window);
        if (window == windows.first) await tapKey(tester, 'login-status');
        expect(tester.takeException(), isNull, reason: '${window.width}');
        expect(find.byKey(const Key('status-title')), findsOneWidget, reason: '${window.width}');
      }
      await useWindow(tester, const Size(800, 900));
      expect(find.byKey(const Key('status-title')), findsNothing);
      expect(titlePill('Is LCM up?'), findsOneWidget);
    });
  });
}
