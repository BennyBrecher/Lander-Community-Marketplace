// The server build's profile, read into the app's account (features/auth/data/serverpod_profile_service.dart): a
// college staff account becomes the app's college staff, who use the dashboard instead of the student app (the
// owner's decision of 2026-12-20). Everyone else, a developer included, is a student in the app. No server needed.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:lcm/features/auth/data/account.dart';
import 'package:lcm/features/auth/data/serverpod_profile_service.dart';
import 'package:lcm_client/lcm_client.dart' as api;

void main() {
  const SignedIn who = SignedIn(subject: 'k1', email: 'avery@example.edu', emailVerified: true, username: 'avery');

  api.AccountView view(api.StudentRole role) => api.AccountView(
    id: 5,
    collegeId: 1,
    collegeName: 'Example College',
    username: 'avery',
    email: 'avery@example.edu',
    role: role,
    onboardingCompletedAt: DateTime.utc(2026, 12, 20),
    ratingSum: 0,
    ratingCount: 0,
  );

  test('college staff become the app\'s college staff, who use the dashboard only', () {
    final Account staff = accountFromView(view(api.StudentRole.college_staff), who);
    expect(staff.role, AccountRole.collegeStaff);
    expect(staff.role.usesDashboardOnly, isTrue);
    expect(staff.role.label, 'College staff');
  });

  test('a student and a developer are students in the app (a developer adds the dashboard row on Account)', () {
    expect(accountFromView(view(api.StudentRole.student), who).role, AccountRole.student);
    expect(accountFromView(view(api.StudentRole.developer), who).role, AccountRole.student);
  });
}
