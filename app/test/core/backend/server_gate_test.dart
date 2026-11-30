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
  });

  test('pages whose server part is not connected yet send an onboarded student Home', () {
    for (final String page in <String>[
      RoutePaths.newService,
      RoutePaths.service('b01'),
      RoutePaths.editService('b01'),
      RoutePaths.newBounty,
      RoutePaths.bounty('lf-1'),
      RoutePaths.settleBounty('lf-1'),
      RoutePaths.admin,
    ]) {
      expect(isNotConnectedYet(page), isTrue, reason: page);
      expect(go(SignInStep.ready, page), RoutePaths.home, reason: page);
    }
    // The tabs themselves stay (each says "not connected yet"), and so do the connected pages.
    for (final String page in <String>[RoutePaths.services, RoutePaths.bounties, RoutePaths.bookmarks, RoutePaths.postListing]) {
      expect(isNotConnectedYet(page), isFalse, reason: page);
    }
  });
}
