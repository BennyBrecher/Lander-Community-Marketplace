// The real sign-in gateway: OpenID Connect against Keycloak, through the `oidc` package (SDD 4.1; SDD 9.4 lists the
// package as a bought component).
//
// Words used here:
// - OpenID Connect (OIDC): the standard way for an app to let a separate sign-in server do the signing in. The app
//   never sees the password.
// - authorization-code flow with PKCE: the exchange the standard prescribes for an app that cannot keep a secret,
//   such as a web page. The browser goes to Keycloak, the student signs in THERE, Keycloak sends the browser back
//   with a one-time code, and the app swaps that code for tokens. PKCE ("pixie") is a one-time secret the app makes
//   up before leaving and proves on return, so a stolen code is useless to anyone else.
// - access token: the short-lived signed note the app sends to Serverpod with every request.
// - refresh token: a longer-lived note the app uses to fetch a new access token without asking the student to sign
//   in again. The package renews the access token by itself shortly before it runs out.
//
// In a browser the whole page leaves LCM for Keycloak and comes back to web/redirect.html, a small page the package
// supplies. It notes the answer in the browser's storage and sends the browser on to where it was; the app then
// starts afresh and start() below finishes the exchange.
import 'package:flutter/foundation.dart';
import 'package:oidc/oidc.dart';
import 'package:oidc_default_store/oidc_default_store.dart';

import 'sign_in_gateway.dart';

class OidcSignInGateway implements SignInGateway {
  /// [issuer] is Keycloak's address for LCM's realm and [clientId] the name Keycloak knows this app by (both from
  /// core/backend/backend.dart). [redirectPage] is the full address of web/redirect.html on the site this app is
  /// served from; Keycloak only sends a browser back to addresses registered for the client.
  OidcSignInGateway({required Uri issuer, required String clientId, required Uri redirectPage})
      : _manager = OidcUserManager.lazy(
          discoveryDocumentUri: OidcUtils.getOpenIdConfigWellKnownUri(issuer),
          // A public client: a web page cannot keep a secret, so it has none, and PKCE protects the exchange.
          clientCredentials: OidcClientAuthentication.none(clientId: clientId),
          store: OidcDefaultStore(),
          settings: OidcUserManagerSettings(
            redirectUri: redirectPage,
            postLogoutRedirectUri: redirectPage,
            // What the app asks to be told: that a person signed in (openid), their names and username (profile),
            // their email and whether it is verified (email).
            scope: const <String>['openid', 'profile', 'email'],
            options: _options,
          ),
        );

  final OidcUserManager _manager;

  /// In a browser the sign-in happens in the SAME page (the page leaves and comes back). A pop-up window is blocked
  /// by many phones, and a second tab is confusing in an installed web app.
  static const OidcPlatformSpecificOptions _options = OidcPlatformSpecificOptions(
    web: OidcPlatformSpecificOptions_Web(navigationMode: OidcPlatformSpecificOptions_Web_NavigationMode.samePage),
  );

  /// The address of web/redirect.html for the site the app is running on right now, so the same build works on
  /// lcmarketplace.com and on a developer's own machine. Only meaningful in a browser.
  static Uri redirectPageHere() => Uri.parse('${Uri.base.origin}/redirect.html');

  static SignedIn? _from(OidcUser? user) {
    final String? subject = user?.uid;
    if (user == null || subject == null) return null;
    final Map<String, dynamic> claims = user.aggregatedClaims;
    return SignedIn(
      subject: subject,
      email: claims['email'] as String?,
      emailVerified: claims['email_verified'] == true,
      username: claims['preferred_username'] as String?,
      firstName: claims['given_name'] as String?,
      lastName: claims['family_name'] as String?,
    );
  }

  @override
  Future<SignedIn?> start() async {
    try {
      await _manager.init();
    } on Object catch (error) {
      if (kDebugMode) debugPrint('LCM sign-in: could not start ($error)');
      throw const SignInFailure("LCM can't reach its sign-in server from this network.");
    }
    return _from(_manager.currentUser);
  }

  @override
  Stream<SignedIn?> get changes => _manager.userChanges().map(_from).distinct();

  @override
  Future<void> signIn({bool createAccount = false, Uri? returnTo}) async {
    try {
      await _manager.loginAuthorizationCodeFlow(
        originalUri: returnTo ?? Uri.base,
        // "prompt=create" is the standard's way to ask for the sign-up page instead of the login page. A sign-in
        // server that does not know it shows its login page, which links to sign-up.
        promptOverride: createAccount ? const <String>['create'] : null,
        options: _options,
      );
    } on Object catch (error) {
      if (kDebugMode) debugPrint('LCM sign-in: could not open the sign-in page ($error)');
      throw const SignInFailure("LCM can't open its sign-in page from this network.");
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _manager.logout(originalUri: Uri.parse('${Uri.base.origin}/'), options: _options);
    } on Object catch (error) {
      // Keycloak could not be reached to end its own session; forget the session in this browser all the same, so
      // the student is signed out here.
      if (kDebugMode) debugPrint('LCM sign-out: Keycloak did not answer ($error)');
      await _manager.forgetUser();
    }
  }

  /// Keycloak's access token lasts five minutes and the session behind it ends after thirty minutes without use
  /// (the realm's settings). The package renews the token by itself shortly before it runs out, and this method
  /// renews it first when it is within half a minute of running out.
  @override
  Future<String?> accessToken({bool forceRenew = false}) async {
    if (_manager.currentUser == null) return null;
    try {
      return await _manager.getAccessToken(forceRefresh: forceRenew);
    } on OidcException catch (error) {
      if (kDebugMode) debugPrint('LCM sign-in: the token could not be renewed ($error)');
      if (error is OidcInteractionRequiredException || error.kind == OidcTokenRefreshFailureKind.terminal) {
        // The session is over (it ended at Keycloak, or sat unused past its limit) and only signing in again can
        // start a new one. Forgetting it here tells the app through [changes], and the sign-in screen takes over.
        await _manager.forgetUser();
      }
      // Otherwise Keycloak just could not be reached this time: the session is kept, and this one request goes
      // without a token and fails as "did not get through".
      return null;
    }
  }
}
