// The server build's routing rule (core/router/server_gate.dart), checked case by case: who is sent where
// (SDD 4.1, "redirects to sign-in, and to onboarding until it is done"; SDD 7.4).
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/router/route_paths.dart';
import 'package:lcm/core/router/server_gate.dart';
import 'package:lcm/features/auth/data/server_session.dart';

void main() {
  final String wizardAtMajor = RoutePaths.onboarding('major');

  String? go(SignInStep step, String at, {String? wanted}) =>
      serverRedirect(step: step, at: at, resume: wizardAtMajor, wanted: wanted);

  test('nobody signed in, or LCM still finding out, or refused: only the sign-in screen opens', () {
    for (final SignInStep step in <SignInStep>[
      SignInStep.starting,
      SignInStep.loading,
      SignInStep.signedOut,
      SignInStep.refused,
      SignInStep.unreachable,
    ]) {
      expect(go(step, RoutePaths.home), RoutePaths.login, reason: '$step, Home');
      expect(go(step, RoutePaths.chat('7')), RoutePaths.login, reason: '$step, a chat');
      expect(go(step, RoutePaths.onboarding('college')), RoutePaths.login, reason: '$step, the wizard');
      expect(go(step, RoutePaths.login), isNull, reason: '$step, already on the sign-in screen');
    }
  });

  test('signed in but not onboarded: every page leads to the wizard, at the screen they left', () {
    expect(go(SignInStep.onboarding, RoutePaths.home), wizardAtMajor);
    expect(go(SignInStep.onboarding, RoutePaths.postListing), wizardAtMajor);
    expect(go(SignInStep.onboarding, RoutePaths.login), wizardAtMajor);
    expect(go(SignInStep.onboarding, RoutePaths.onboarding('college')), isNull, reason: 'inside the wizard they move freely');
    expect(go(SignInStep.onboarding, RoutePaths.onboarding('alerts')), isNull);
  });

  test('signed in and onboarded: the app opens, and the sign-in screen and the wizard are closed', () {
    expect(go(SignInStep.ready, RoutePaths.home), isNull);
    expect(go(SignInStep.ready, RoutePaths.listing('12')), isNull);
    expect(go(SignInStep.ready, RoutePaths.chat('7')), isNull);
    expect(go(SignInStep.ready, RoutePaths.login), RoutePaths.home);
    expect(go(SignInStep.ready, RoutePaths.onboarding('alerts')), RoutePaths.home);
  });

  test('the page asked for before signing in is where they land afterwards', () {
    expect(go(SignInStep.ready, RoutePaths.login, wanted: RoutePaths.listing('12')), RoutePaths.listing('12'));
    expect(go(SignInStep.ready, RoutePaths.onboarding('alerts'), wanted: RoutePaths.chats), RoutePaths.chats);
    // Never back to the sign-in screen, the wizard, or a page that is not connected.
    expect(go(SignInStep.ready, RoutePaths.login, wanted: RoutePaths.login), RoutePaths.home);
    expect(go(SignInStep.ready, RoutePaths.login, wanted: RoutePaths.onboarding('major')), RoutePaths.home);
    expect(go(SignInStep.ready, RoutePaths.login, wanted: RoutePaths.admin), RoutePaths.home);
    // A service's page and the business dashboard are connected: a shared link to one is where they land.
    expect(go(SignInStep.ready, RoutePaths.login, wanted: RoutePaths.service('7')), RoutePaths.service('7'));
    expect(go(SignInStep.ready, RoutePaths.login, wanted: RoutePaths.business), RoutePaths.business);
    expect(go(SignInStep.ready, RoutePaths.login, wanted: RoutePaths.bounty('lf-1')), RoutePaths.home);
  });

  test('pages whose server part is not connected yet send an onboarded student Home', () {
    for (final String page in <String>[
      RoutePaths.newBounty,
      RoutePaths.bounty('lf-1'),
      RoutePaths.settleBounty('lf-1'),
      RoutePaths.editBounty('lf-1'),
      RoutePaths.admin,
    ]) {
      expect(isNotConnectedYet(page), isTrue, reason: page);
      expect(go(SignInStep.ready, page), RoutePaths.home, reason: page);
    }
    // The Bounties tab itself stays (it says "not connected yet"), and the connected pages open: the Services and
    // Bookmarks tabs, a service's page, the service form and the business dashboard among them.
    for (final String page in <String>[
      RoutePaths.services,
      RoutePaths.bounties,
      RoutePaths.bookmarks,
      RoutePaths.postListing,
      RoutePaths.newService,
      RoutePaths.service('b01'),
      RoutePaths.editService('b01'),
      RoutePaths.business,
    ]) {
      expect(isNotConnectedYet(page), isFalse, reason: page);
      expect(go(SignInStep.ready, page), isNull, reason: page);
    }
  });

  test('the public status page opens in EVERY step: it is where a stopped database is started', () {
    for (final SignInStep step in SignInStep.values) {
      expect(go(step, RoutePaths.status), isNull, reason: '$step');
    }
    // Being let through is not the same as being sent there: it is never where a sign-in lands by itself.
    expect(go(SignInStep.ready, RoutePaths.login), RoutePaths.home);
  });

  test('the staff and developer dashboards are ordinary pages to the router: the page and the server decide', () {
    for (final String page in <String>[RoutePaths.dev, RoutePaths.staff]) {
      expect(isNotConnectedYet(page), isFalse, reason: page);
      // Any signed-in, onboarded student is let through (the page then asks the server what they may open).
      expect(go(SignInStep.ready, page), isNull, reason: page);
      // Nobody else is: sign in first, finish the wizard first.
      expect(go(SignInStep.signedOut, page), RoutePaths.login, reason: page);
      expect(go(SignInStep.unreachable, page), RoutePaths.login, reason: page);
      expect(go(SignInStep.onboarding, page), wizardAtMajor, reason: page);
      // Asked for before signing in (or on the way back from "Sign in again"), it is where they land afterwards.
      expect(go(SignInStep.ready, RoutePaths.login, wanted: page), page, reason: page);
    }
    // The demo build's admin page stays closed in the server build, as before.
    expect(go(SignInStep.ready, RoutePaths.admin), RoutePaths.home);
  });
}
