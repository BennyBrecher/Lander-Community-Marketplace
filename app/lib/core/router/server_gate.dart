// The SERVER build's routing rule: given where the sign-in stands and the page asked for, where to send the browser.
// A plain function with no Flutter in it, so a test can check every case without building a screen.
//
// The rule, from SDD 4.1 ("redirects to sign-in, and to onboarding until it is done") and SDD 7.4:
//   - nobody signed in, or LCM still finding out, or LCM refused them: the sign-in screen, and nothing else;
//   - signed in but the wizard is not finished: the wizard, at the screen they left, and nothing else;
//   - signed in and onboarded: the app. The sign-in screen and the wizard are closed to them, and so are the pages
//     whose server part is not connected yet ([isNotConnectedYet]).
//   - signed in as college staff (who join by a developer's invitation, 2026-12-20): the staff dashboard, Settings
//     and a service's page, and nothing else; never the wizard ([isStaffPage]);
//   - the public status page ([RoutePaths.status]) is the one exception to all of these: it opens in EVERY step,
//     because it is where a stopped database is started again, and while the database is stopped nobody can sign in.
//
// The staff and developer dashboards ([RoutePaths.staff], [RoutePaths.dev]) are ordinary pages to this rule: any
// signed-in, onboarded student is let through. The page itself asks the server what they may open, and the server
// checks every call again, so the routing has nothing to protect (features/admin/presentation/dashboard_screen.dart).
import '../../features/auth/data/server_session.dart';
import 'route_paths.dart';

/// True for a page the server build does not open because nothing on the server answers for it: the practice admin
/// dashboard ([RoutePaths.admin]), whose screens run on made-up data; showing that beside real listings would pass it
/// off as real. The staff and developer dashboards are the server build's own ([RoutePaths.staff], [RoutePaths.dev]).
///
/// Services and a student's business dashboard ([RoutePaths.business]) opened once the server answered for every page
/// they lead to: a service's own page, the service form, the hub and bookmarks. The Bounty Board's pages
/// (`/bounty/...`) opened on 2026-12-15, once the server answered for the board, a request's page, the request form,
/// settling and Account's requests (features/bounties/data/server_bounties.dart).
bool isNotConnectedYet(String at) => at == RoutePaths.admin;

/// True for a page a college staff account may open in the server build: its dashboard, Settings, and a service's
/// own page (the review queue's preview). Staff use the dashboard INSTEAD of the student app (SRS 2.3 C; the owner's
/// decision of 2026-12-20), as the practice copy's staff persona does.
bool isStaffPage(String at) =>
    at == RoutePaths.staff ||
    at == RoutePaths.settings ||
    (at.startsWith('/service/') && at != RoutePaths.newService && !at.endsWith('/edit'));

/// Where to send someone who asked for [at], or null to let them through.
///
/// [resume] is the wizard address a student who has not finished onboarding belongs at. [wanted] is the page a
/// student asked for before they were signed in, if any: once they are in, they are taken there instead of Home.
/// [dashboardOnly] is true for a college staff account: it never sees the wizard or the student app, and every
/// address but its own pages ([isStaffPage]) goes to the staff dashboard.
String? serverRedirect({
  required SignInStep step,
  required String at,
  required String resume,
  String? wanted,
  bool dashboardOnly = false,
}) {
  final bool atSignIn = at == RoutePaths.login;
  final bool inWizard = at.startsWith(RoutePaths.onboardingPrefix);
  // "Is LCM up?" opens for everyone, whatever the sign-in is doing.
  if (at == RoutePaths.status) return null;
  if (step == SignInStep.ready && dashboardOnly) {
    if (atSignIn || inWizard) {
      final bool usable = wanted != null && isAddressInsideApp(wanted) && isStaffPage(Uri.parse(wanted).path);
      return usable ? wanted : RoutePaths.staff;
    }
    return isStaffPage(at) ? null : RoutePaths.staff;
  }
  switch (step) {
    case SignInStep.starting:
    case SignInStep.loading:
    case SignInStep.signedOut:
    case SignInStep.refused:
    case SignInStep.unreachable:
      return atSignIn ? null : RoutePaths.login;
    case SignInStep.onboarding:
      return inWizard ? null : resume;
    case SignInStep.ready:
      if (atSignIn || inWizard) {
        // Only a page of this app, and never the sign-in screen, the wizard or a page that is not connected.
        final bool usable = wanted != null &&
            isAddressInsideApp(wanted) &&
            wanted != RoutePaths.login &&
            !wanted.startsWith(RoutePaths.onboardingPrefix) &&
            !isNotConnectedYet(wanted);
        return usable ? wanted : RoutePaths.home;
      }
      return isNotConnectedYet(at) ? RoutePaths.home : null;
  }
}
