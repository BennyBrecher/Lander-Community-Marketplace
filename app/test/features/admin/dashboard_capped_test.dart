// "Showing 50 of 213. Narrow the search to see the rest.": the one line under every list the server cuts short
// (students, listings, services, Looking For posts, the review queue, sign-ins), in both layouts. It shows only
// while more match than were sent.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_providers.dart';
import 'package:lcm/features/admin/data/admin_words.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/auth/data/account.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';

/// The demo stand-in, saying that 213 match every list (as a server with many more rows than it sends would), and
/// that Keycloak counts 213 sign-ins.
class _Many extends DemoAdminApi {
  _Many()
    : super(
        clock: () => dashNow,
        caller: () => const DemoCaller(role: AccountRole.developer),
      );

  static AdminAnswer<AdminList<T>> _of<T>(AdminAnswer<AdminList<T>> answer) => switch (answer) {
    AdminGot<AdminList<T>>(:final AdminList<T> value) => AdminGot<AdminList<T>>(
      AdminList<T>(value.rows, matching: 213),
    ),
    AdminRefused<AdminList<T>>() => answer,
  };

  @override
  Future<AdminAnswer<AdminList<StudentRow>>> findStudents({String? query, String? collegeId}) async =>
      _of(await super.findStudents(query: query, collegeId: collegeId));

  @override
  Future<AdminAnswer<AdminList<ListingRow>>> findListings({String? query, String? collegeId, bool? listed}) async =>
      _of(await super.findListings(query: query, collegeId: collegeId, listed: listed));

  @override
  Future<AdminAnswer<AdminList<RequestRow>>> findRequests({
    String? query,
    String? collegeId,
    RequestState? state,
  }) async => _of(await super.findRequests(query: query, collegeId: collegeId, state: state));

  @override
  Future<AdminAnswer<AdminList<ReviewService>>> reviewQueue({String? collegeId}) async =>
      _of(await super.reviewQueue(collegeId: collegeId));

  @override
  Future<AdminAnswer<LoginsList>> logins({String? query}) async {
    final LoginsList list = (await super.logins(query: query)).valueOrNull!;
    return AdminGot<LoginsList>(LoginsList(configured: true, logins: list.logins, total: 213));
  }
}

List<Override> many() => <Override>[adminApiProvider.overrideWith((Ref ref) => _Many())];

void main() {
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  test('the words', () {
    expect(cappedListWords(50, 213), 'Showing 50 of 213. Narrow the search to see the rest.');
    expect(cappedListWords(50, 1213), 'Showing 50 of 1,213. Narrow the search to see the rest.');
    expect(listCountWords(17, 17, 'student'), '17 students');
    expect(listCountWords(1, 1, 'student'), '1 student');
    expect(listCountWords(50, 66, 'service'), '50 of 66 services');
    expect(listCountWords(3, 213, 'category', 'categories'), '3 of 213 categories');
  });

  group('in a laptop window', () {
    testOnDesktop('Services: more match than the 50 sent, so the line is under the table; a narrower search drops it', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester);
      await go(tester, DeskSection.services);
      expect(find.text('50 of 66 services'), findsOneWidget, reason: 'the count at the top says it too');
      await Scrollable.ensureVisible(
        tester.element(find.byKey(const Key('dash-services-capped'), skipOffstage: false)),
      );
      await tester.pumpAndSettle();
      expect(textOf(tester, 'dash-services-capped'), 'Showing 50 of 66. Narrow the search to see the rest.');

      await typeIn(tester, 'dash-services-search', 'haircuts');
      await click(tester, 'dash-services-search-go');
      expect(find.byKey(const Key('dash-services-capped'), skipOffstage: false), findsNothing);
      expect(find.text('3 services'), findsOneWidget);
    });

    testOnDesktop('a list that holds every match has no such line', (WidgetTester tester) async {
      await openDeveloperDesktop(tester);
      for (final (DeskSection page, String prefix) in <(DeskSection, String)>[
        (DeskSection.students, 'dash-students'),
        (DeskSection.listings, 'dash-listings'),
        (DeskSection.requests, 'dash-requests'),
        (DeskSection.review, 'dash-review'),
        (DeskSection.logins, 'dash-logins'),
      ]) {
        await go(tester, page);
        expect(find.byKey(Key('$prefix-capped'), skipOffstage: false), findsNothing, reason: prefix);
      }
    });

    testOnDesktop('every capped list says how many it shows of how many match, in the same words', (
      WidgetTester tester,
    ) async {
      await openDeveloperDesktop(tester, overrides: many());
      for (final (DeskSection page, String prefix, int rows) in <(DeskSection, String, int)>[
        (DeskSection.students, 'dash-students', 17),
        (DeskSection.listings, 'dash-listings', 13),
        (DeskSection.requests, 'dash-requests', 22),
        (DeskSection.review, 'dash-review', 3),
        (DeskSection.logins, 'dash-logins', 19),
      ]) {
        await go(tester, page);
        await Scrollable.ensureVisible(tester.element(find.byKey(Key('$prefix-capped'), skipOffstage: false)));
        await tester.pumpAndSettle();
        expect(
          textOf(tester, '$prefix-capped'),
          'Showing $rows of 213. Narrow the search to see the rest.',
          reason: prefix,
        );
      }
      // The number of services waiting, beside the review queue in the rail, is how many wait in all.
      expect(chipWords(tester, 'dash-nav-review-count'), '213');
    });
  });

  group('on a phone', () {
    testOnPhone('Services: the line comes once every row the server sent is on the screen', (
      WidgetTester tester,
    ) async {
      await openDeveloperPhone(tester);
      await openSection(tester, DashSection.services);
      expect(find.text('Show 42 more'), findsOneWidget);
      expect(find.byKey(const Key('dash-services-capped'), skipOffstage: false), findsNothing);
      await scrollTo(tester, find.text('Show 42 more'));
      await tester.tap(find.text('Show 42 more'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byKey(const Key('dash-services-capped')));
      expect(textOf(tester, 'dash-services-capped'), 'Showing 50 of 66. Narrow the search to see the rest.');
    });

    testOnPhone('the same line on the other lists, and on the review queue staff use', (WidgetTester tester) async {
      await openDeveloperPhone(tester, overrides: many());
      for (final (DashSection section, String prefix, int rows) in <(DashSection, String, int)>[
        (DashSection.students, 'dash-students', 17),
        (DashSection.listings, 'dash-listings', 13),
        (DashSection.requests, 'dash-requests', 22),
        (DashSection.logins, 'dash-logins', 19),
      ]) {
        await openSection(tester, section);
        final Finder more = find.textContaining(RegExp(r'^Show \d+ more$'));
        await scrollTo(tester, more);
        await tester.tap(more);
        await tester.pumpAndSettle();
        await scrollTo(tester, find.byKey(Key('$prefix-capped')));
        expect(
          textOf(tester, '$prefix-capped'),
          'Showing $rows of 213. Narrow the search to see the rest.',
          reason: prefix,
        );
      }
      await openSection(tester, DashSection.review);
      await scrollTo(tester, find.byKey(const Key('dash-review-capped')));
      expect(textOf(tester, 'dash-review-capped'), 'Showing 3 of 213. Narrow the search to see the rest.');
    });
  });
}
