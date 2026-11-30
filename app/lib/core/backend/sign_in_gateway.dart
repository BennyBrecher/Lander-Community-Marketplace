// The door to LCM's sign-in server, as the rest of the app sees it: five things it can do, and nothing about HOW.
//
// Sign-in itself is not LCM's code. Keycloak (the sign-in server) shows the sign-up, login, email-verification and
// password-reset pages, and hands the app a short-lived ACCESS TOKEN: a signed note saying "this is student X",
// which the app sends along with every request to Serverpod (SDD 4.1, "Sign-in session"; SDD 7.4).
//
// This file is only the interface (a list of what can be asked). oidc_sign_in_gateway.dart is the real one, built on
// the `oidc` package; a test hands in a fake, so the session's rules can be checked without a browser or a server.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Who Keycloak says is signed in, read from the token it issued. Nothing here is LCM's own record of the student:
/// that is the profile Serverpod keeps (features/auth/data/server_session.dart).
@immutable
class SignedIn {
  const SignedIn({
    required this.subject,
    this.email,
    this.emailVerified = false,
    this.username,
    this.firstName,
    this.lastName,
  });

  /// Keycloak's id for the person, which never changes (the token's `sub` claim).
  final String subject;

  /// The school email typed at sign-up, and whether Keycloak has seen its verification link clicked.
  final String? email;
  final bool emailVerified;

  /// The username and names typed on Keycloak's sign-up page.
  final String? username;
  final String? firstName;
  final String? lastName;

  @override
  bool operator ==(Object other) =>
      other is SignedIn &&
      other.subject == subject &&
      other.email == email &&
      other.emailVerified == emailVerified &&
      other.username == username &&
      other.firstName == firstName &&
      other.lastName == lastName;

  @override
  int get hashCode => Object.hash(subject, email, emailVerified, username, firstName, lastName);
}

/// Sign-in could not be started or finished (Keycloak unreachable, the page was closed, the answer was refused).
/// [message] is one plain sentence for the sign-in screen.
class SignInFailure implements Exception {
  const SignInFailure(this.message);

  final String message;

  @override
  String toString() => 'SignInFailure: $message';
}

abstract interface class SignInGateway {
  /// Run once when the app opens. Finishes a sign-in that is coming back from Keycloak's page, or restores the one
  /// remembered in this browser. Answers who is signed in, or null for nobody. Throws [SignInFailure] when Keycloak
  /// cannot be reached at all.
  Future<SignedIn?> start();

  /// Who is signed in, every time that changes after [start] (a sign-in, a sign-out, a token that could no longer
  /// be renewed).
  Stream<SignedIn?> get changes;

  /// Sends the browser to Keycloak's login page, or to its sign-up page when [createAccount] is true. In a browser
  /// the whole page leaves LCM and comes back, so this usually never "returns": the app starts again and [start]
  /// finishes the job. [returnTo] is the address inside LCM to come back to.
  Future<void> signIn({bool createAccount = false, Uri? returnTo});

  /// Signs out of Keycloak too, so the next person at this browser has to type a password.
  Future<void> signOut();

  /// A token Serverpod will accept right now, renewed first if it is about to run out; null when nobody is signed
  /// in. [forceRenew] asks Keycloak for a new one even if the old one looks fine (used after Serverpod refused it).
  Future<String?> accessToken({bool forceRenew = false});
}

/// The app's one gateway. The server build hands the real one in from main.dart; reading this in the demo build, or
/// in a test that forgot to hand one in, throws on purpose so the mistake is loud.
final Provider<SignInGateway> signInGatewayProvider = Provider<SignInGateway>(
  (Ref ref) => throw StateError(
    'signInGatewayProvider was not overridden. The server build passes the real gateway from main.dart; a test '
    'passes a fake.',
  ),
);
