// The SERVER build's routing rule: given where the sign-in stands and the page asked for, where to send the browser.
// A plain function with no Flutter in it, so a test can check every case without building a screen.
//
// The rule, from SDD 4.1 ("redirects to sign-in, and to onboarding until it is done") and SDD 7.4:
//   - nobody signed in, or LCM still finding out, or LCM refused them: the sign-in screen, and nothing else;
//   - signed in but the wizard is not finished: the wizard, at the screen they left, and nothing else;
//   - signed in and onboarded: the app. The sign-in screen and the wizard are closed to them, and so are the pages
//     whose server part is not connected yet ([isNotConnectedYet]).
//   - the public status page ([RoutePaths.status]) is the one exception to all three: it opens in EVERY step,
//     because it is where a stopped database is started again, and while the database is stopped nobody can sign in.
//
// The staff and developer dashboards ([RoutePaths.staff], [RoutePaths.dev]) are ordinary pages to this rule: any
// signed-in, onboarded student is let through. The page itself asks the server what they may open, and the server
// checks every call again, so the routing has nothing to protect (features/admin/presentation/dashboard_screen.dart).
import '../../features/auth/data/server_session.dart';
import 'route_paths.dart';

/// True for a page the server build does not open because nothing on the server answers for it yet: services,
/// the Bounty Board's pages and the admin dashboard. Their demo-build screens run on made-up data, and showing
/// that beside real listings would pass it off as real. (The Services, Bounties and Bookmarks TABS stay in the tab
/// bar and say "not connected yet"; these are the pages that slide in over the tabs.)
///
/// A student's business dashboard ([RoutePaths.business]) is one of them: the server answers for it already, but
/// the pages it leads to (a service's own page, the service form) are not connected, and Account has no services
/// section to reach it from. It opens the day services do.
bool isNotConnectedYet(String at) =>
    at.startsWith('/service/') ||
    at.startsWith('/bounty/') ||
    at == RoutePaths.admin ||
    at == RoutePaths.business;

/// Where to send someone who asked for [at], or null to let them through.
///
/// [resume] is the wizard address a student who has not finished onboarding belongs at. [wanted] is the page a
/// student asked for before they were signed in, if any: once they are in, they are taken there instead of Home.
String? serverRedirect({
  required SignInStep step,
  required String at,
  required String resume,
  String? wanted,
}) {
  final bool atSignIn = at == RoutePaths.login;
  final bool inWizard = at.startsWith(RoutePaths.onboardingPrefix);
  // "Is LCM up?" opens for everyone, whatever the sign-in is doing.
  if (at == RoutePaths.status) return null;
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
        final bool usable = wanted != null &&
            wanted != RoutePaths.login &&
            !wanted.startsWith(RoutePaths.onboardingPrefix) &&
            !isNotConnectedYet(wanted);
        return usable ? wanted : RoutePaths.home;
      }
      return isNotConnectedYet(at) ? RoutePaths.home : null;
  }
}
