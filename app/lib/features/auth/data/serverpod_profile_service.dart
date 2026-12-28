// The real [ProfileService]: the Accounts calls the app makes, through the generated Serverpod client
// (server build only; server_session.dart explains where they fit).
import 'package:lcm_client/lcm_client.dart' as api;

import '../../../core/backend/server_outcome.dart';
import '../../../core/backend/sign_in_gateway.dart';
import '../../../core/demo/outcome.dart';
import 'account.dart';
import 'majors.dart';
import 'ratings.dart';
import 'server_session.dart';
import 'tenants.dart';

class ServerpodProfileService implements ProfileService {
  const ServerpodProfileService(this._client);

  final api.Client _client;

  @override
  Future<ProfileAnswer> me(SignedIn who) async {
    final api.AccountResult result;
    try {
      // The first call for a new Keycloak user is what makes their LCM profile, and only for a verified school
      // email; anyone else is answered "forbidden" with the sentence to show.
      result = await _client.account.getMe();
    } on Object catch (error) {
      return ProfileUnavailable(failureFromError(error));
    }
    final api.AccountView? view = result.account;
    switch (outcomeFrom(result.outcome)) {
      case Succeeded():
        if (view == null) return const ProfileUnavailable(Failed(FailureReason.serviceDown));
        return ProfileFound(
          account: accountFromView(view, who),
          onboarded: view.onboardingCompletedAt != null,
          collegeName: view.collegeName,
          viewingCollegeName: view.viewingCollegeName,
          rating: RatingSummary.fromTotals(view.ratingSum, view.ratingCount),
        );
      case NotAllowed(:final String reason):
        return ProfileRefused(reason);
      case Invalid(:final Map<String, String> problems):
        return ProfileRefused(problems.values.first);
      case final Failed failed:
        return ProfileUnavailable(failed);
    }
  }

  @override
  Future<Outcome> completeOnboarding({required String major}) async {
    try {
      final api.AccountResult result = await _client.account.completeOnboarding(major);
      return outcomeFrom(result.outcome);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<Outcome> changeMajor(String major) async {
    try {
      final api.AccountResult result = await _client.account.updateMyProfile(major: major, removeAvatar: false);
      return outcomeFrom(result.outcome);
    } on Object catch (error) {
      return failureFromError(error);
    }
  }

  @override
  Future<List<Major>?> majors() async {
    try {
      final api.MajorsResult result = await _client.account.listMajors();
      if (!outcomeFrom(result.outcome).succeeded) return null;
      return <Major>[
        for (final api.MajorView m in result.majors) Major(m.name, formerNames: m.formerNames, retired: m.retired),
      ];
    } on Object {
      return null;
    }
  }
}

/// The id the app files a server college under ("college-1"). The app's own ids ("lander") name the demo's colleges.
String tenantIdForCollege(int collegeId) => 'college-$collegeId';

/// The app's [Account] for Serverpod's profile [view]. The first and last name come from Keycloak's token ([who]):
/// LCM's own table keeps the username, not the name (SDD 5.3, student). It also notes the college, so the Account
/// page can show its full name.
Account accountFromView(api.AccountView view, SignedIn who) {
  final String tenantId = tenantIdForCollege(view.collegeId);
  final int at = view.email.lastIndexOf('@');
  rememberTenant(
    Tenant(
      id: tenantId,
      name: view.collegeName,
      shortName: view.collegeName,
      emailDomains: <String>[if (at >= 0) view.email.substring(at + 1)],
    ),
  );
  final String name = <String>[
    if ((who.firstName ?? '').trim().isNotEmpty) who.firstName!.trim(),
    if ((who.lastName ?? '').trim().isNotEmpty) who.lastName!.trim(),
  ].join(' ');
  return Account(
    id: '${view.id}',
    username: view.username,
    tenantId: tenantId,
    email: view.email,
    // Empty until the wizard's Major screen is answered.
    major: view.major ?? '',
    name: name.isEmpty ? null : name,
    // College staff (who join only by a developer's invitation, 2026-12-20) use the staff dashboard INSTEAD of the
    // student app, as the practice copy's staff persona does. A developer is a student here, with the dashboard row
    // on Account (2026-12-17): the server answers what they may open (admin.getAccess).
    role: view.role == api.StudentRole.college_staff ? AccountRole.collegeStaff : AccountRole.student,
  );
}
