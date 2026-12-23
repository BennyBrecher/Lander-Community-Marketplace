// College staff join only by a developer's invitation (the owner's decision of 2026-12-20). These tests check the
// practice copy's side of it: the demo stand-in's four calls and its refusals in the server's own sentences, the
// developer dashboard's College staff section in both layouts (a phone at 393 by 852, a laptop at 1280 by 800, with
// the keyboard), that college staff never see it, the role control that no longer offers staff, and the new rule.
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';
import 'package:lcm/features/admin/data/admin_models.dart';
import 'package:lcm/features/admin/data/admin_words.dart';
import 'package:lcm/features/admin/data/demo_admin_api.dart';
import 'package:lcm/features/admin/presentation/dashboard_desktop.dart';
import 'package:lcm/features/admin/presentation/dashboard_screen.dart';
import 'package:lcm/features/admin/presentation/dashboard_staff_invites.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/people.dart';
import 'package:lcm/features/auth/data/tenants.dart';

import '../../support/developer_entry.dart';
import '../../support/pump_app.dart';
import '../../support/real_font.dart';
import 'dashboard_desktop_test.dart' as desk show useWindow, go, tapKey, toastGone, press, chipWords, demoApi;
import 'dashboard_screen_test.dart' as phone show openSection, scrollAndTap, scrollTo, tapKey, toastGone, chipWords;

late DateTime now;

DemoAdminApi _api({AccountRole role = AccountRole.developer, String id = demoDeveloperId}) =>
    DemoAdminApi.as(DemoCaller(role: role, id: id), clock: () => now);

/// A phone a little smaller than the tests' usual one: 393 by 852 points (an iPhone 15 or 16).
Future<void> _smallPhone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(393, 852) * phonePixelRatio;
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => now = DateTime(2026, 12, 20, 12));

  group('the practice stand-in', () {
    test('three made-up invitations, newest first, one in each state a developer meets most', () async {
      final List<StaffInviteRow> rows = (await _api().staffInvites()).valueOrNull!;
      expect(rows.map((StaffInviteRow i) => i.name), <String>['Jordan Example', 'Riley Practice', demoStaff.name!]);
      expect(rows.map((StaffInviteRow i) => i.state), <StaffInviteState>[
        StaffInviteState.waiting,
        StaffInviteState.expired,
        StaffInviteState.accepted,
      ]);
      expect(
        rows.map((StaffInviteRow i) => staffInviteStateWords(i.state)),
        <String>['Waiting', 'Expired', 'Accepted'],
      );
      expect(rows.first.email, endsWith('@example.edu'));
      expect(rows.first.maySendAgain && rows.first.mayWithdraw, isTrue);
      expect(rows.last.maySendAgain || rows.last.mayWithdraw, isFalse);
      // One college's only.
      expect((await _api().staffInvites(collegeId: sampleCollege.id)).valueOrNull!.single.name, 'Riley Practice');
    });

    test('developers only: college staff and students are refused every call', () async {
      for (final AccountRole role in <AccountRole>[AccountRole.collegeStaff, AccountRole.student]) {
        final DemoAdminApi api = _api(role: role, id: 'x');
        expect((await api.staffInvites()).problemOrNull!.kind, AdminProblemKind.notAllowed);
        expect(
          (await api.inviteStaff(collegeId: landerCollegeId, name: 'Avery Test', email: 'avery@example.edu'))
              .problemOrNull!
              .kind,
          AdminProblemKind.notAllowed,
        );
        expect((await api.resendStaffInvite('invite-3')).problemOrNull!.kind, AdminProblemKind.notAllowed);
        expect((await api.withdrawStaffInvite('invite-3')).problemOrNull!.kind, AdminProblemKind.notAllowed);
      }
    });

    test('inviting: the link lasts the Rules page\'s days, the email is "sent", and the log says so', () async {
      final DemoAdminApi api = _api();
      final StaffInviteDone done = (await api.inviteStaff(
        collegeId: landerCollegeId,
        name: '  Avery   Test ',
        email: ' Avery@Example.edu ',
      )).valueOrNull!;
      expect(done.note, isNull);
      expect(done.invite.name, 'Avery Test');
      expect(done.invite.email, 'avery@example.edu');
      expect(done.invite.state, StaffInviteState.waiting);
      expect(done.invite.expiresAt, now.add(const Duration(days: 7)));
      expect(done.invite.lastSentAt, now);
      expect(done.invite.invitedByName, 'lcm.developer');
      final AuditEntry line = (await api.auditLog()).valueOrNull!.first;
      expect(line.action, 'staff.invite');
      expect(auditActionWords(line.action), 'Invited a staff member');
      expect(line.detail, 'Invited Avery Test to be staff of Lander College.');

      // The rule moves the days.
      expect((await api.setRule('staff.invite_days', '3')).valueOrNull, isNotNull);
      final StaffInviteDone short = (await api.inviteStaff(
        collegeId: sampleCollege.id,
        name: 'Casey Test',
        email: 'casey@example.edu',
      )).valueOrNull!;
      expect(short.invite.expiresAt, now.add(const Duration(days: 3)));
      expect((await api.staffInvites()).valueOrNull!.first.name, 'Casey Test');
    });

    test('the refusals, in the server\'s own sentences', () async {
      final DemoAdminApi api = _api();
      Future<AdminProblem> refused(String name, String email, {String college = landerCollegeId}) async =>
          (await api.inviteStaff(collegeId: college, name: name, email: email)).problemOrNull!;

      AdminProblem p = await refused('A', 'a@example.edu');
      expect((p.field, p.sentence), ('name', "Give the person's name, 2 to 80 characters."));
      p = await refused('Avery Test', 'not an address');
      expect((p.field, p.sentence), ('email', 'That is not an email address.'));
      p = await refused('Avery Test', demoStudent.email);
      expect((p.field, p.sentence), ('email', 'This email already has an LCM account.'));
      p = await refused('Avery Test', 'JORDAN.example@example.edu');
      expect(
        (p.field, p.sentence),
        ('email', 'This email already has a waiting invitation. Send it again from the list instead.'),
      );
      p = await refused('Avery Test', 'riley.practice@example.edu');
      expect(
        (p.field, p.sentence),
        ('email', 'This email has an expired invitation. Send it again from the list instead.'),
      );
      p = await refused('Avery Test', 'avery@example.edu', college: 'nowhere');
      expect((p.field, p.sentence), ('collegeId', 'No such college.'));
      // The test-data college, once it exists.
      expect((await api.populateDemo()).valueOrNull, isNotNull);
      p = await refused('Avery Test', 'avery@example.edu', college: 'demo');
      expect((p.field, p.sentence), ('collegeId', 'Staff join a real college, not the demo college.'));
      expect((await api.staffInvites()).valueOrNull, hasLength(3), reason: 'nothing was added');
    });

    test('an email that did not go: the invitation is kept, and the note says so', () async {
      final DemoAdminApi api = _api()..failNextInviteEmail = true;
      final StaffInviteDone done = (await api.inviteStaff(
        collegeId: landerCollegeId,
        name: 'Avery Test',
        email: 'avery@example.edu',
      )).valueOrNull!;
      expect(done.note, 'The invitation is saved, but the email could not be sent.');
      expect(done.invite.lastSentAt, isNull);
      expect(done.invite.sendCount, 0);
      expect(staffInviteNotSentWords, 'Email not sent');
    });

    test('send again: an expired one waits again with fresh days; an accepted one is refused', () async {
      final DemoAdminApi api = _api();
      final StaffInviteDone again = (await api.resendStaffInvite('invite-2')).valueOrNull!;
      expect(again.invite.state, StaffInviteState.waiting);
      expect(again.invite.expiresAt, now.add(const Duration(days: 7)));
      expect(again.invite.sendCount, 2);
      expect((await api.auditLog()).valueOrNull!.first.action, 'staff.invite_resend');
      expect(auditActionWords('staff.invite_resend'), 'Sent a staff invitation again');
      expect(
        (await api.resendStaffInvite('invite-1')).problemOrNull!.sentence,
        'This invitation was already accepted.',
      );
      api.failNextInviteEmail = true;
      final AdminProblem failed = (await api.resendStaffInvite('invite-3')).problemOrNull!;
      expect(
        (failed.kind, failed.sentence),
        (AdminProblemKind.failed, 'The email could not be sent. Try again in a minute.'),
      );
    });

    test('withdraw: its link stops working; an accepted one is refused; twice changes nothing', () async {
      final DemoAdminApi api = _api();
      final StaffInviteDone done = (await api.withdrawStaffInvite('invite-3')).valueOrNull!;
      expect(done.invite.state, StaffInviteState.withdrawn);
      expect(done.invite.maySendAgain || done.invite.mayWithdraw, isFalse);
      expect((await api.auditLog()).valueOrNull!.first.action, 'staff.invite_withdraw');
      expect(auditActionWords('staff.invite_withdraw'), 'Withdrew a staff invitation');
      expect(auditActionWords('staff.invite_accept'), 'Accepted a staff invitation');
      expect((await api.withdrawStaffInvite('invite-3')).valueOrNull!.invite.state, StaffInviteState.withdrawn);
      expect(
        (await api.auditLog()).valueOrNull!.where((AuditEntry e) => e.action == 'staff.invite_withdraw'),
        hasLength(1),
      );
      expect(
        (await api.withdrawStaffInvite('invite-1')).problemOrNull!.sentence,
        'This invitation was accepted. Close the staff account instead.',
      );
      expect(
        (await api.resendStaffInvite('invite-3')).problemOrNull!.sentence,
        'This invitation was withdrawn. Invite the person again instead.',
      );
      // A withdrawn invitation's email may be invited afresh.
      expect(
        (await api.inviteStaff(collegeId: landerCollegeId, name: 'Jordan Example', email: 'jordan.example@example.edu'))
            .valueOrNull,
        isNotNull,
      );
    });

    test('roles: nobody is made staff, and a staff account is not changed', () async {
      final DemoAdminApi api = _api();
      expect((await api.setStudentRole('s1', AccountRole.collegeStaff))!.sentence, 'College staff join by invitation.');
      expect(
        (await api.setStudentRole(demoStaffId, AccountRole.student))!.sentence,
        'A staff account is closed, not changed.',
      );
      expect(staffJoinByInvitationWords, 'College staff join by invitation.');
      // Other changes still work.
      expect(await api.setStudentRole('s1', AccountRole.developer), isNull);
    });

    test('the Rules page has the staff rule, with the server\'s label, help, default and range', () async {
      final RuleRow rule = (await _api().rules()).valueOrNull!.firstWhere((RuleRow r) => r.key == 'staff.invite_days');
      expect(rule.group, 'Staff');
      expect(rule.label, 'How long a staff invitation lasts');
      expect(
        rule.help,
        'Days the link in a staff invitation email keeps working. After that the invitation shows as expired, and a '
        'developer can send it again, which starts the days over.',
      );
      expect((rule.value, rule.kind, rule.min, rule.max), ('7', RuleKind.days, 1.0, 30.0));
    });
  });

  group('on a phone (393 by 852)', () {
    Future<void> openStaffSection(WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
      await _smallPhone(tester);
      await openDeveloperEntry(tester);
      await phone.openSection(tester, DashSection.staff);
    }

    testOnPhone('the developer\'s College staff section: the list with its words, and each row\'s actions', (
      WidgetTester tester,
    ) async {
      await openStaffSection(tester);
      expect(find.byKey(const Key('dash-staff')), findsOneWidget);
      expect(find.text(staffInvitesLeadWords), findsOneWidget);
      expect(phone.chipWords(tester, 'dash-invite-state-invite-3'), 'Waiting');
      expect(find.text('Lander College · invited by lcm.developer'), findsWidgets);
      expect(find.text('Last sent 2 days ago'), findsOneWidget);
      expect(find.text('Expires 25 Dec'), findsOneWidget);
      // Waiting: both actions. Expired: both. Accepted: none.
      for (final String id in <String>['invite-3', 'invite-2']) {
        expect(find.byKey(Key('dash-invite-resend-$id'), skipOffstage: false), findsOneWidget);
        expect(find.byKey(Key('dash-invite-withdraw-$id'), skipOffstage: false), findsOneWidget);
      }
      expect(find.byKey(const Key('dash-invite-resend-invite-1'), skipOffstage: false), findsNothing);
      expect(find.byKey(const Key('dash-invite-withdraw-invite-1'), skipOffstage: false), findsNothing);
      await phone.scrollTo(tester, find.byKey(const Key('dash-invite-state-invite-1')));
      expect(phone.chipWords(tester, 'dash-invite-state-invite-2'), 'Expired');
      expect(phone.chipWords(tester, 'dash-invite-state-invite-1'), 'Accepted');
      expect(tester.takeException(), isNull);
    });

    testOnPhone('inviting from the sheet: each refusal under its box, then the invitation at the top of the list', (
      WidgetTester tester,
    ) async {
      await openStaffSection(tester);
      await phone.scrollAndTap(tester, 'dash-staff-invite');
      expect(find.text(inviteStaffWords), findsWidgets);
      expect(find.text(staffInviteFormNoteWords), findsOneWidget);
      // The real colleges only, the first chosen.
      expect(find.byKey(const Key('dash-invite-college-lander')), findsOneWidget);
      expect(find.byKey(const Key('dash-invite-college-sample')), findsOneWidget);
      expect(find.byKey(const Key('dash-invite-college-all')), findsNothing);

      await tester.enterText(find.byKey(const Key('dash-invite-name')), 'Avery Test');
      await tester.enterText(find.byKey(const Key('dash-invite-email')), 'jordan.example@example.edu');
      await tester.pumpAndSettle();
      await phone.tapKey(tester, 'dash-invite-submit');
      expect(
        find.text('This email already has a waiting invitation. Send it again from the list instead.'),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(const Key('dash-invite-email')), 'avery@example.edu');
      await tester.pumpAndSettle();
      await phone.tapKey(tester, 'dash-invite-college-sample');
      await phone.tapKey(tester, 'dash-invite-submit');
      expect(find.text('Invited Avery Test. The email is on its way.'), findsOneWidget);
      final StaffInviteRow made = (await desk.demoApi(tester).staffInvites()).valueOrNull!.first;
      expect((made.name, made.collegeName), ('Avery Test', sampleCollege.name));
      expect(find.byKey(Key('dash-invite-${made.id}')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testOnPhone('send again and withdraw (with its question, and "Keep it")', (WidgetTester tester) async {
      await openStaffSection(tester);
      await phone.scrollAndTap(tester, 'dash-invite-resend-invite-2');
      expect(find.text('Sent the invitation of Riley Practice again.'), findsOneWidget);
      expect(phone.chipWords(tester, 'dash-invite-state-invite-2'), 'Waiting');
      await phone.toastGone(tester);

      await phone.scrollAndTap(tester, 'dash-invite-withdraw-invite-3');
      expect(find.text('Withdraw this invitation?'), findsOneWidget);
      expect(find.text('The link in the email stops working.'), findsOneWidget);
      expect(find.text('Keep it'), findsOneWidget);
      await phone.tapKey(tester, 'dash-withdraw-invite-cancel');
      expect(phone.chipWords(tester, 'dash-invite-state-invite-3'), 'Waiting');

      await phone.scrollAndTap(tester, 'dash-invite-withdraw-invite-3');
      await phone.tapKey(tester, 'dash-withdraw-invite-confirm');
      expect(find.text('Withdrew the invitation of Jordan Example.'), findsOneWidget);
      expect(phone.chipWords(tester, 'dash-invite-state-invite-3'), 'Withdrawn');
      expect(find.byKey(const Key('dash-invite-withdraw-invite-3'), skipOffstage: false), findsNothing);
    });

    testOnPhone('the server\'s follow-up sentence shows when the email could not be sent', (WidgetTester tester) async {
      await openStaffSection(tester);
      desk.demoApi(tester).failNextInviteEmail = true;
      await phone.scrollAndTap(tester, 'dash-staff-invite');
      await tester.enterText(find.byKey(const Key('dash-invite-name')), 'Avery Test');
      await tester.enterText(find.byKey(const Key('dash-invite-email')), 'avery@example.edu');
      await tester.pumpAndSettle();
      await phone.tapKey(tester, 'dash-invite-submit');
      expect(find.text('The invitation is saved, but the email could not be sent.'), findsOneWidget);
      expect(find.text(staffInviteNotSentWords), findsOneWidget);
    });

    testOnPhone('a one-word name is refused under the Name box (2026-12-20)', (WidgetTester tester) async {
      await openStaffSection(tester);
      await phone.scrollAndTap(tester, 'dash-staff-invite');
      await tester.enterText(find.byKey(const Key('dash-invite-name')), 'Avery');
      await tester.enterText(find.byKey(const Key('dash-invite-email')), 'avery@example.edu');
      await tester.pumpAndSettle();
      await phone.tapKey(tester, 'dash-invite-submit');
      final Finder said = find.text("Give the person's first and last name.");
      expect(said, findsOneWidget);
      // Under the Name box, above the Email box.
      expect(tester.getRect(said).top, greaterThan(tester.getRect(find.byKey(const Key('dash-invite-name'))).bottom));
      expect(tester.getRect(said).bottom, lessThan(tester.getRect(find.byKey(const Key('dash-invite-email'))).top));
    });

    testOnPhone('Keycloak refusing the email: its whole sentence, after inviting and after "Send again"', (
      WidgetTester tester,
    ) async {
      const String reason = 'Invalid redirect uri';
      await openStaffSection(tester);
      desk.demoApi(tester).keycloakRefusesNextInvite = reason;
      await phone.scrollAndTap(tester, 'dash-staff-invite');
      await tester.enterText(find.byKey(const Key('dash-invite-name')), 'Avery Test');
      await tester.enterText(find.byKey(const Key('dash-invite-email')), 'avery@example.edu');
      await tester.pumpAndSettle();
      await phone.tapKey(tester, 'dash-invite-submit');
      expectWhole(tester, DemoAdminApi.keycloakInviteNote(reason));
      await phone.toastGone(tester);
      desk.demoApi(tester).keycloakRefusesNextInvite = reason;
      await phone.scrollAndTap(tester, 'dash-invite-resend-invite-2');
      expectWhole(tester, DemoAdminApi.keycloakResendRefusal(reason));
    });

    testOnPhone('college staff never see the section', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoStaffId, clock: () => now);
      await phone.tapKey(tester, 'admin-open-staff');
      expect(find.byKey(const Key('dash-review')), findsOneWidget);
      expect(find.byKey(const Key('dash-section-staff'), skipOffstage: false), findsNothing);
      expect(find.byKey(const Key('dash-staff'), skipOffstage: false), findsNothing);
      expect(find.byKey(const Key('dash-staff-invite'), skipOffstage: false), findsNothing);
    });

    testOnPhone('the role control offers no "Make college staff", none at all for a staff account, and says why', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
      await openDeveloperEntry(tester);
      await phone.openSection(tester, DashSection.students);
      expect(find.text(staffJoinByInvitationWords, skipOffstage: false), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (Widget w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('dash-student-role-collegeStaff'),
          skipOffstage: false,
        ),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate(
          (Widget w) =>
              w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('dash-student-role-developer'),
          skipOffstage: false,
        ),
        findsWidgets,
        reason: 'the other roles are still offered',
      );
      expect(find.byKey(Key('dash-student-role-student-$demoStaffId'), skipOffstage: false), findsNothing);
      expect(find.byKey(Key('dash-student-role-developer-$demoStaffId'), skipOffstage: false), findsNothing);
    });
  });

  group('in a laptop window (1280 by 800)', () {
    Future<void> openStaffPage(WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
      await desk.useWindow(tester, const Size(1280, 800));
      await openDeveloperEntry(tester);
      await desk.go(tester, DeskSection.staff);
    }

    testOnDesktopWindow('its own page in the rail: a table with every column, no overflow', (
      WidgetTester tester,
    ) async {
      await openStaffPage(tester);

      expect(find.byKey(const Key('dash-nav-staff')), findsOneWidget);
      expect(find.byType(DeskTable<StaffInviteRow>), findsOneWidget);
      for (final String heading in <String>['PERSON', 'COLLEGE', 'STATUS', 'INVITED BY', 'LAST SENT', 'EXPIRES']) {
        expect(find.textContaining(RegExp(heading, caseSensitive: false)), findsWidgets, reason: heading);
      }
      expect(find.text('Jordan Example'), findsOneWidget);
      // The email may break only after "@" and "." (zero-width marks there, C14 of round 3).
      expect(find.text(emailBreaks('jordan.example@example.edu')), findsOneWidget);
      expect(desk.chipWords(tester, 'dash-invite-state-invite-2'), 'Expired');
      expect(find.text('25 Dec'), findsOneWidget);
      expect(find.text('3 invitations'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testOnDesktopWindow('the dialog by keyboard: Tab reaches the college, both boxes and the buttons; Enter sends', (
      WidgetTester tester,
    ) async {
      await openStaffPage(tester);
      await desk.tapKey(tester, 'dash-staff-invite');
      expect(find.byType(DeskTextBox), findsNWidgets(2));
      expect(find.text(staffInviteFormNoteWords), findsOneWidget);
      // The name box has the keyboard at once.
      await tester.enterText(find.byKey(const Key('dash-invite-name')), 'Avery Test');
      await tester.pump();
      expect(_focusIsIn('dash-invite-name'), isTrue);
      await desk.press(tester, LogicalKeyboardKey.tab);
      expect(_focusIsIn('dash-invite-email'), isTrue);
      await tester.enterText(find.byKey(const Key('dash-invite-email')), 'avery@example.edu');
      await tester.pump();
      // Further Tabs reach Cancel and Send invitation, and, round again, the college menu.
      final Set<String> reached = <String>{};
      for (int i = 0; i < 6; i++) {
        await desk.press(tester, LogicalKeyboardKey.tab);
        for (final String key in <String>['dash-invite-cancel', 'dash-invite-submit', 'dash-invite-college-menu']) {
          if (_focusIsIn(key)) reached.add(key);
        }
      }
      expect(reached, <String>{'dash-invite-cancel', 'dash-invite-submit', 'dash-invite-college-menu'});
      // Back in the email box, Enter sends.
      await tester.tap(find.byKey(const Key('dash-invite-email')));
      await tester.pump();
      // Enter in a box arrives as the text field's own "done" (as in the Add a college dialog's test).
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Invited Avery Test. The email is on its way.'), findsOneWidget);
      expect(find.byType(DeskTextBox), findsNothing, reason: 'the dialog closed');
      expect(find.text('Avery Test'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testOnDesktopWindow('Send again and Withdraw from the table, with the question as a dialog', (
      WidgetTester tester,
    ) async {
      await openStaffPage(tester);
      await desk.tapKey(tester, 'dash-invite-resend-invite-2');
      expect(find.text('Sent the invitation of Riley Practice again.'), findsOneWidget);
      expect(desk.chipWords(tester, 'dash-invite-state-invite-2'), 'Waiting');
      await desk.toastGone(tester);
      await desk.tapKey(tester, 'dash-invite-withdraw-invite-3');
      expect(find.text('Withdraw this invitation?'), findsOneWidget);
      expect(find.text('Keep it'), findsOneWidget);
      await desk.tapKey(tester, 'dash-withdraw-invite-confirm');
      expect(desk.chipWords(tester, 'dash-invite-state-invite-3'), 'Withdrawn');
    });

    testOnDesktopWindow('a one-word name is refused under the Name box in the dialog (2026-12-20)', (
      WidgetTester tester,
    ) async {
      await openStaffPage(tester);
      await desk.tapKey(tester, 'dash-staff-invite');
      await tester.enterText(find.byKey(const Key('dash-invite-name')), 'Avery');
      await tester.enterText(find.byKey(const Key('dash-invite-email')), 'avery@example.edu');
      await tester.pump();
      await desk.tapKey(tester, 'dash-invite-submit');
      final Finder said = find.text("Give the person's first and last name.");
      expect(said, findsOneWidget);
      expect(tester.getRect(said).top, greaterThan(tester.getRect(find.byKey(const Key('dash-invite-name'))).bottom));
      expect(tester.getRect(said).bottom, lessThan(tester.getRect(find.byKey(const Key('dash-invite-email'))).top));
    });

    testOnDesktopWindow('the boxes are announced by their labels, not by their grey examples', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openStaffPage(tester);
      await desk.tapKey(tester, 'dash-staff-invite');
      for (final (String key, String label) in <(String, String)>[
        ('dash-invite-name', 'Name'),
        ('dash-invite-email', 'Email'),
      ]) {
        final SemanticsNode node = tester.getSemantics(
          find.descendant(of: find.byKey(Key(key)), matching: find.byType(EditableText)),
        );
        expect(node.label, label, reason: key);
        expect(node.flagsCollection.isTextField, isTrue, reason: key);
      }
      handle.dispose();
    });

    testOnDesktopWindow('the College column shows a college\'s whole name, on two lines when it needs them', (
      WidgetTester tester,
    ) async {
      // Measured in the browser build's font, not the tests' square stand-in.
      await tester.runAsync(loadRealFont);
      await openStaffPage(tester);
      final Finder names = find.byWidgetPredicate(
        (Widget w) => w is Text && w.key.toString().contains('dash-invite-college-name-'),
      );
      expect(names, findsWidgets);
      for (final Element e in find.descendant(of: names, matching: find.byType(RichText)).evaluate()) {
        final RenderParagraph text = e.renderObject! as RenderParagraph;
        expect(text.didExceedMaxLines, isFalse, reason: text.text.toPlainText());
      }
      expect(tester.takeException(), isNull);
    });

    testOnDesktopWindow('college staff have no such page in their rail', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoStaffId, clock: () => now);
      await desk.useWindow(tester, const Size(1280, 800));
      await desk.tapKey(tester, 'admin-open-staff');
      expect(find.byKey(const Key('dash-nav-review')), findsOneWidget);
      expect(find.byKey(const Key('dash-nav-staff')), findsNothing);
      expect(find.byKey(const Key('dash-staff'), skipOffstage: false), findsNothing);
    });

    testOnDesktopWindow('the Rules page shows the staff rule', (WidgetTester tester) async {
      await pumpApp(tester, sessionId: demoDeveloperId, clock: () => now);
      await desk.useWindow(tester, const Size(1280, 800));
      await openDeveloperEntry(tester);
      await desk.go(tester, DeskSection.rules);
      expect(find.text('How long a staff invitation lasts', skipOffstage: false), findsOneWidget);
      expect(find.text('Staff', skipOffstage: false), findsWidgets);
    });
  });
}

/// A widget test that runs as if in a browser on a Mac.
void testOnDesktopWindow(String description, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(description, body, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

/// True when the keyboard is on the thing with [key] or inside it.
bool _focusIsIn(String key) {
  final BuildContext? at = FocusManager.instance.primaryFocus?.context;
  if (at == null) return false;
  if (at.widget.key == Key(key)) return true;
  bool inside = false;
  at.visitAncestorElements((Element e) {
    inside = e.widget.key == Key(key);
    return !inside;
  });
  return inside;
}

/// [words] is shown whole: on screen, and no line of it cut.
void expectWhole(WidgetTester tester, String words) {
  final Finder found = find.text(words);
  expect(found, findsOneWidget);
  final RenderParagraph text = tester.renderObject<RenderParagraph>(
    find.descendant(of: found, matching: find.byType(RichText)),
  );
  expect(text.didExceedMaxLines, isFalse, reason: words);
}
