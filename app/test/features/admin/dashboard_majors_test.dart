// The developer dashboard's Majors page (export F's additions, spec-addendum.md A3.6), in both layouts, against the
// practice copy's own list: the rows with their counts, every action with what it says first, every refusal, the log
// lines, and that a change reaches the app's own screens at once.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/app_router.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_parts.dart';
import 'package:lcm/core/widgets/error_line.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/major_providers.dart';
import 'package:lcm/features/auth/data/majors.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/session.dart';

import '../../support/dashboard_driver.dart';
import '../../support/pump_app.dart';
import '../../support/test_container.dart';

MajorCatalog _catalog(WidgetTester tester) => appContainer(tester).read(majorCatalogProvider);

List<String> _shown(WidgetTester tester) => rowIds(tester, 'dash-major:');

/// The ids of the practice list: the nine in order. (An id stays with its major when the name changes.)
const String _biology = '2';
const String _computerScience = '3';
const String _finance = '5';
const String _merged = '6';
const String _mathematics = '7';

void main() {
  setUp(() => dashNow = DateTime(2026, 12, 2, 12));

  /// Presses the thing with [key], on the page or in an open sheet, in either layout.
  Future<void> press(WidgetTester tester, bool laptop, String key) =>
      laptop ? click(tester, key) : scrollAndTap(tester, key);
  Future<void> pressInSheet(WidgetTester tester, bool laptop, String key) =>
      laptop ? click(tester, key) : tapInSheet(tester, key);

  /// The same test on a phone and in a laptop's window, on the Majors page.
  void onBoth(String description, Future<void> Function(WidgetTester tester, bool laptop) body) {
    for (final bool laptop in <bool>[false, true]) {
      (laptop ? testOnDesktop : testOnPhone)('$description, ${laptop ? 'laptop' : 'phone'}', (
        WidgetTester tester,
      ) async {
        if (laptop) {
          await openDeveloperDesktop(tester);
          await go(tester, DeskSection.majors);
        } else {
          await openDeveloperPhone(tester);
          await openSection(tester, DashSection.majors);
        }
        await body(tester, laptop);
        expect(tester.takeException(), isNull);
      });
    }
  }

  onBoth('MA A3.6: the page lists the nine in order, each with its students and listings', (
    WidgetTester tester,
    bool laptop,
  ) async {
    expect(_shown(tester), <String>[for (int i = 1; i <= 9; i++) '$i']);
    // Noam, Yaakov and Zev study it; the two textbooks t2 and t5 are marked with it.
    if (laptop) {
      expect(find.byType(DeskTable<MajorRow>), findsOneWidget);
      expect(find.text('9 majors'), findsOneWidget);
      final Finder row = find.byKey(const Key('dash-major:$_merged'));
      expect(find.descendant(of: row, matching: find.text('Management/Marketing')), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text('3')), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text('2')), findsOneWidget);
      // Beside Categories, in the Marketplace group.
      expect(DeskSection.of(DashSection.majors).group, 'Marketplace');
    } else {
      expect(textOf(tester, 'dash-major-counts:$_merged'), '3 students · 2 listings');
    }
  });

  onBoth('MA A3.6: adding and renaming: the sheet says what it means, a refusal is under the name', (
    WidgetTester tester,
    bool laptop,
  ) async {
    await press(tester, laptop, 'dash-majors-add');
    expect(textOf(tester, 'dash-major-form-title'), 'Add a major');
    await typeIn(tester, 'dash-major-name', 'x');
    await pressInSheet(tester, laptop, 'dash-major-submit');
    expect(find.widgetWithText(ErrorLine, 'Use 2 to 60 characters for the name.'), findsOneWidget);
    await typeIn(tester, 'dash-major-name', 'biology');
    await pressInSheet(tester, laptop, 'dash-major-submit');
    expect(find.widgetWithText(ErrorLine, 'A major already has that name.'), findsOneWidget);
    expect(typedIn(tester, 'dash-major-name'), 'biology');
    await typeIn(tester, 'dash-major-name', '!!!');
    await pressInSheet(tester, laptop, 'dash-major-submit');
    expect(find.widgetWithText(ErrorLine, 'A major name needs a letter or a digit.'), findsOneWidget);
    await typeIn(tester, 'dash-major-name', 'Nursing');
    await pressInSheet(tester, laptop, 'dash-major-submit');
    expect(_shown(tester).last, '10');
    expect(_catalog(tester).open.last, 'Nursing');
    await toastGone(tester);

    await press(tester, laptop, 'dash-major-edit:$_computerScience');
    expect(textOf(tester, 'dash-major-form-title'), 'Edit "Computer Science"');
    expect(textOf(tester, 'dash-major-form-words'), 'Every student and listing that has it gets the new name.');
    expect(typedIn(tester, 'dash-major-name'), 'Computer Science');
    await typeIn(tester, 'dash-major-name', 'Computing');
    await pressInSheet(tester, laptop, 'dash-major-submit');
    expect(find.text('Computing'), findsWidgets);
    // The developer studies it himself.
    expect(appContainer(tester).read(currentAccountProvider)!.major, 'Computing');
    await toastGone(tester);
  });

  onBoth('MA A3.6: moving, retiring and bringing back', (WidgetTester tester, bool laptop) async {
    bool canMove(String key) => laptop
        ? tester.widget<DeskIconButton>(find.byKey(Key(key))).onTap != null
        : tester.widget<DashAction>(find.byKey(Key(key))).onTap != null;
    expect(canMove('dash-major-up:1'), isFalse);
    await press(tester, laptop, 'dash-major-down:1');
    expect(_shown(tester).take(2), <String>[_biology, '1']);
    expect(_catalog(tester).open.first, 'Biology');

    await press(tester, laptop, 'dash-major-retire:$_biology');
    expect(find.text('Retire "Biology"?'), findsOneWidget);
    expect(find.text('Nobody is offered it any more. Students and listings that have it keep it.'), findsOneWidget);
    await pressInSheet(tester, laptop, 'dash-retire-major-confirm');
    expect(chipWords(tester, 'dash-major-retired:$_biology'), 'Retired');
    expect(_catalog(tester).offers('Biology'), isFalse);
    if (laptop) expect(find.text('9 majors, 1 retired'), findsOneWidget);
    await toastGone(tester);
    await press(tester, laptop, 'dash-major-reopen:$_biology');
    expect(find.byKey(const Key('dash-major-retired:$_biology')), findsNothing);
    expect(_catalog(tester).offers('Biology'), isTrue);
    await toastGone(tester);
  });

  onBoth('MA A3.6: "Merge into…" asks which major, says what happens, and moves everyone', (
    WidgetTester tester,
    bool laptop,
  ) async {
    bool mayMerge() => laptop
        ? deskButtonIsOn(tester, 'dash-merge-major-confirm')
        : mainButtonIsOn(tester, 'dash-merge-major-confirm');
    await press(tester, laptop, 'dash-major-merge:$_finance');
    expect(find.byKey(const Key('dash-merge-major-into:$_finance')), findsNothing, reason: 'not into itself');
    expect(find.byKey(const Key('dash-merge-major-words')), findsNothing);
    expect(mayMerge(), isFalse);
    await pressInSheet(tester, laptop, 'dash-merge-major-into:$_merged');
    expect(
      textOf(tester, 'dash-merge-major-words'),
      'Every student and listing under Finance moves to Management/Marketing. Finance leaves the list. '
      'This cannot be undone.',
    );
    expect(mayMerge(), isTrue);
    await pressInSheet(tester, laptop, 'dash-merge-major-confirm');
    expect(_shown(tester), isNot(contains(_finance)));
    expect(_catalog(tester).open, isNot(contains('Finance')));
    expect(_catalog(tester).nowCalled('Finance'), 'Management/Marketing');
    expect(find.text('Merged "Finance" into "Management/Marketing".'), findsOneWidget);
    await toastGone(tester);

    // Its line, and every other change's, in the activity log.
    if (laptop) {
      await go(tester, DeskSection.log);
    } else {
      await openSection(tester, DashSection.log);
    }
    expect(find.text('Merged two majors'), findsOneWidget);
  });

  onBoth('MA A3.6: a retired major is not offered to merge into, and the last open one is not retired', (
    WidgetTester tester,
    bool laptop,
  ) async {
    final DemoAdminApi api = demoApi(tester);
    for (int i = 1; i <= 9; i++) {
      if ('$i' != _mathematics) await api.setMajorRetired('$i', retired: true);
    }
    // Read afresh, as a page opened now.
    if (laptop) {
      await go(tester, DeskSection.categories);
      await go(tester, DeskSection.majors);
    } else {
      await openSection(tester, DashSection.categories);
      await openSection(tester, DashSection.majors);
    }
    await press(tester, laptop, 'dash-major-retire:$_mathematics');
    await pressInSheet(tester, laptop, 'dash-retire-major-confirm');
    expect(find.text('This is the last open major. Add or reopen another before retiring\u00A0it.'), findsOneWidget);
    await pressInSheet(tester, laptop, 'dash-retire-major-cancel');
    // Nothing open is left to merge it into; a retired one can still go into it.
    final Finder merge = find.byKey(const Key('dash-major-merge:$_mathematics'));
    expect(
      laptop ? tester.widget<DeskButton>(merge).onTap : tester.widget<DashAction>(merge).onTap,
      isNull,
    );
    await press(tester, laptop, 'dash-major-merge:$_biology');
    expect(rowIds(tester, 'dash-merge-major-into:'), <String>[_mathematics]);
  });

  testOnDesktop('MA A3.6: the table fits a small laptop window', (WidgetTester tester) async {
    await openDeveloperDesktop(tester, size: const Size(1024, 768));
    await go(tester, DeskSection.majors);
    await demoApi(tester).setMajorRetired(_merged, retired: true);
    await go(tester, DeskSection.categories);
    await go(tester, DeskSection.majors);
    expect(tester.takeException(), isNull);
    final Rect row = tester.getRect(find.byKey(const Key('dash-major:$_merged')));
    expect(tester.getRect(find.byKey(const Key('dash-major-reopen:$_merged'))).right, lessThanOrEqualTo(row.right));
  });

  testOnPhone('MA A3.6: the card and the merge sheet fit the smallest phone, with the longest name', (
    WidgetTester tester,
  ) async {
    await openDeveloperPhone(tester);
    await demoApi(tester).updateMajor(_merged, name: 'Management and Marketing for Small Businesses and Nonprofits');
    tester.view.physicalSize = const Size(320, 568) * phonePixelRatio;
    await tester.pumpAndSettle();
    await openSection(tester, DashSection.majors);
    expect(tester.takeException(), isNull);
    await scrollAndTap(tester, 'dash-major-merge:$_finance');
    await tapInSheet(tester, 'dash-merge-major-into:$_merged');
    await tapInSheet(tester, 'dash-merge-major-cancel');
    expect(tester.takeException(), isNull);
  });

  group('MA A3.6: the practice calls', () {
    late ProviderContainer c;

    Future<DemoAdminApi> api({AccountRole role = AccountRole.developer}) async {
      c = await makeContainer(signedIn: true);
      final DemoCaller who = DemoCaller(role: role, id: demoDeveloperId, username: 'lcm.developer');
      return DemoAdminApi.as(who, clock: () => dashNow)..majorPort = DemoMajorDesk(c.read);
    }

    test('each change writes the server\'s line in the log, and one that changes nothing writes none', () async {
      final DemoAdminApi admin = await api();
      Future<String> last() async {
        final AuditEntry line = (await admin.auditLog()).valueOrNull!.first;
        return '${line.action}: ${line.detail}';
      }

      await admin.addMajor('Nursing');
      expect(await last(), 'major.add: Added the major "Nursing".');
      await admin.updateMajor(_merged, name: 'Business');
      expect(
        await last(),
        'major.update: Renamed the major "Management/Marketing" to "Business": 3 students and 2 listings rewritten.',
      );
      await admin.updateMajor(_merged, name: 'Business');
      await admin.setMajorRetired(_merged, retired: false);
      expect((await admin.auditLog()).valueOrNull, hasLength(2));
      await admin.setMajorRetired(_merged, retired: true);
      expect(await last(), 'major.retire: Retired the major "Business".');
      await admin.setMajorRetired(_merged, retired: false);
      expect(await last(), 'major.reopen: Offered again the major "Business".');
      final List<MajorRow> rows = (await admin.mergeMajor('10', intoId: _merged)).valueOrNull!;
      expect(
        await last(),
        'major.merge: Merged the major "Nursing" into "Business": 0 students and 0 listings rewritten.',
      );
      await admin.reorderMajors(<String>[for (final MajorRow m in rows.reversed) m.id]);
      expect(await last(), startsWith('major.reorder: Reordered 9 majors: Psychology, Political Science,'));
    });

    test('a refusal names the entry at fault and writes nothing; staff are refused', () async {
      final DemoAdminApi admin = await api();
      AdminProblem p = (await admin.addMajor('finance')).problemOrNull!;
      expect((p.kind, p.field, p.sentence), (AdminProblemKind.invalid, 'name', 'A major already has that name.'));
      p = (await admin.mergeMajor(_biology, intoId: _biology)).problemOrNull!;
      expect((p.field, p.sentence), ('intoId', 'A major cannot be merged into itself. Pick another one.'));
      p = (await admin.updateMajor('99', name: 'Nursing')).problemOrNull!;
      expect((p.kind, p.sentence), (AdminProblemKind.notAllowed, 'No such major.'));
      expect((await admin.auditLog()).valueOrNull, isEmpty);
      final DemoAdminApi staff = await api(role: AccountRole.collegeStaff);
      expect((await staff.majors()).problemOrNull!.kind, AdminProblemKind.notAllowed);
      expect((await staff.addMajor('Nursing')).problemOrNull!.kind, AdminProblemKind.notAllowed);
    });

    test('a student deleted on the dashboard no longer counts under their major', () async {
      final DemoAdminApi admin = await api();
      Future<int> students() async =>
          (await admin.majors()).valueOrNull!.firstWhere((MajorRow m) => m.id == _merged).students;
      expect(await students(), 3);
      admin.signInIsStale = false;
      expect((await admin.deleteStudent('s4', 'yaakov.hersh')).problemOrNull, isNull);
      expect(await students(), 2);
    });
  });
}
