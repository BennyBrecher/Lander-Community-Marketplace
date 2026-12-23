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
//
// WHEN STARTING FAILS (2026-12-21). It is not always the network. The package reads what it saved in this browser
// before anything else, and one of those things can stop every start until it is gone: a sign-in the server answered
// with an ERROR (its page was left open too long: "authentication_expired"). The package keeps that answer and meets
// it again on every visit. So start() asks whether the sign-in server answers; if it does, the fault is in what this
// browser saved, and that is forgotten and the start tried once more. Only a server that does not answer is called a
// network fault.
//
// NOBODY GOES ROUND (2026-12-22). The package keeps what it saves on "shelves" ([OidcStoreNamespace]), each with a list
// of what is on it, and can use none of a shelf whose list cannot be read. With the list of the shelf that holds the
// sign-in server's own pages and keys unreadable, every sign-in failed on the way BACK from Keycloak, its answer was
// forgotten, and the card said "Sign in" again, for good. So before the package reads anything, every shelf's list is
// checked and an unreadable one made anew from what is on the shelf ([_mendLists]), and a return from Keycloak that
// still ends with nobody signed in says so. (web/redirect.html, the first stop on the way back, checks the lists too.)
import 'package:flutter/foundation.dart';
import 'package:oidc/oidc.dart';
import 'package:oidc_default_store/oidc_default_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sign_in_gateway.dart';

class OidcSignInGateway implements SignInGateway {
  /// [issuer] is Keycloak's address for LCM's realm and [clientId] the name Keycloak knows this app by (both from
  /// core/backend/backend.dart). [redirectPage] is the full address of web/redirect.html on the site this app is
  /// served from; Keycloak only sends a browser back to addresses registered for the client. [openStore] opens where
  /// the package keeps what it saves (a test hands in its own).
  OidcSignInGateway({
    required Uri issuer,
    required this._clientId,
    required this._redirectPage,
    this._openStore = OidcDefaultStore.new,
  }) : _discovery = OidcUtils.getOpenIdConfigWellKnownUri(issuer);

  /// The sign-in server's own page about itself, which the package reads first.
  final Uri _discovery;
  final String _clientId;
  final Uri _redirectPage;
  final OidcStore Function() _openStore;

  late OidcUserManager _manager = _newManager();

  OidcUserManager _newManager() => OidcUserManager.lazy(
        discoveryDocumentUri: _discovery,
        // A public client: a web page cannot keep a secret, so it has none, and PKCE protects the exchange.
        clientCredentials: OidcClientAuthentication.none(clientId: _clientId),
        store: _openStore(),
        settings: OidcUserManagerSettings(
          redirectUri: _redirectPage,
          postLogoutRedirectUri: _redirectPage,
          // What the app asks to be told: that a person signed in (openid), their names and username (profile),
          // their email and whether it is verified (email).
          scope: const <String>['openid', 'profile', 'email'],
          options: _options,
        ),
      );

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

  /// The sentence when the sign-in server does not answer, and the one when it does but this browser still cannot
  /// start.
  static const String unreachableWords = "LCM can't reach its sign-in server from this network.";
  static const String brokenHereWords = "LCM could not start sign-in in this browser. Try again, or clear this site's "
      "saved data in the browser's settings.";

  @override
  Future<SignedIn?> start() async {
    bool cameBack = false;
    bool forgotten = false;
    try {
      cameBack = await _mendLists();
      await _init();
    } on Object catch (error) {
      _tell('could not start', error);
      if (!await _serverAnswers()) throw const SignInFailure(unreachableWords);
      try {
        await _forgetSaved();
        forgotten = true;
        await _init();
      } on Object catch (again) {
        _tell('could not start after forgetting what was saved', again);
        throw const SignInFailure(brokenHereWords);
      }
    }
    final SignedIn? who = _from(_manager.currentUser);
    if (who == null && cameBack) {
      // Back from Keycloak and still nobody: said once, and what came back is not kept to be met again.
      if (!forgotten) {
        try {
          await _forgetSaved();
        } on Object catch (error) {
          _tell('could not forget what came back', error);
        }
      }
      throw const SignInFailure(brokenHereWords);
    }
    return who;
  }

  /// Makes the list of every shelf readable, and answers whether the browser is just back from Keycloak with an answer
  /// to a sign-in (not to a sign-out). The shelves are the package's own list of them, so a later version of it cannot
  /// add one that is left out.
  Future<bool> _mendLists() async {
    final OidcStore store = _openStore();
    await store.init();
    for (final OidcStoreNamespace shelf in OidcStoreNamespace.values) {
      try {
        await store.getAllKeys(shelf);
      } on Object catch (error) {
        _tell('the list "${shelf.value}" could not be read and was made anew', error);
        await _dropList(shelf);
        final Map<String, String> there = await store.getMany(shelf, keys: await _namesOn(shelf, store));
        // Putting each thing back where it is writes it on the new list.
        if (there.isNotEmpty) await store.setMany(shelf, values: there);
      }
    }
    for (final ({String stateData, String stateResponse}) back in (await store.getStatesWithResponses()).values) {
      try {
        if (OidcState.fromStorageString(back.stateData) is! OidcEndSessionState) return true;
      } on Object {
        return true;
      }
    }
    return false;
  }

  /// Deletes the list of what is on [shelf]. It is kept under this name (OidcDefaultStore, prefix "oidc").
  static Future<void> _dropList(OidcStoreNamespace shelf) =>
      SharedPreferencesAsync().remove('oidc.keys.${shelf.value}');

  /// The names of what is on [shelf], found without its list: by the names in the browser's storage ("oidc.state." and
  /// its id).
  /// An answer from Keycloak is an address, which this way of looking does not show, so those are asked for by the
  /// names of the sign-ins that were begun; the tokens by the names they always have.
  static Future<Set<String>> _namesOn(OidcStoreNamespace shelf, OidcStore store) async {
    final Set<String> all = await SharedPreferencesAsync().getKeys();
    Set<String> under(OidcStoreNamespace shelf) {
      final String start = 'oidc.${shelf.value}.';
      return <String>{
        for (final String name in all)
          if (name.startsWith(start)) name.substring(start.length),
      };
    }

    return <String>{
      ...under(shelf),
      if (shelf == OidcStoreNamespace.stateResponse) ...under(OidcStoreNamespace.state),
      if (shelf == OidcStoreNamespace.secureTokens) ..._tokenNames,
    };
  }

  static const Set<String> _tokenNames = <String>{
    OidcConstants_Store.currentToken,
    OidcConstants_Store.currentUserInfo,
    OidcConstants_Store.currentUserAttributes,
  };

  /// Starts the package. It starts a manager only once and repeats a failed start's answer ever after, so a second
  /// start ("Try again", or the one after [_forgetSaved]) gets a new manager.
  Future<void> _init() async {
    if (_manager.didInit) {
      final OidcUserManager old = _manager;
      _manager = _newManager();
      try {
        await old.dispose();
      } on Object catch (error) {
        _tell('could not close the failed start', error);
      }
    }
    await _manager.init();
  }

  /// Whether the sign-in server's own page about itself can be read right now.
  Future<bool> _serverAnswers() async {
    try {
      await OidcEndpoints.getProviderMetadata(_discovery).timeout(const Duration(seconds: 10));
      return true;
    } on Object {
      return false;
    }
  }

  /// Forgets everything the package saved about signing in, in this browser. The package's own [forgetUser] deletes
  /// the tokens only and leaves a half-finished sign-in where it is, so its other shelves are emptied here, through
  /// the package's own store.
  Future<void> _forgetSaved() async {
    final OidcStore store = _openStore();
    await store.init();
    for (final OidcStoreNamespace shelf in OidcStoreNamespace.values) {
      Set<String> keys;
      try {
        keys = await store.getAllKeys(shelf);
      } on Object {
        // The shelf's own list of what is on it cannot be read, and the package can neither add to the shelf nor
        // clear it until that list is gone.
        await _dropList(shelf);
        keys = await _namesOn(shelf, store);
      }
      if (shelf == OidcStoreNamespace.secureTokens) {
        // Read by name whatever the list says, so deleted by name too.
        keys = <String>{...keys, ..._tokenNames};
      }
      if (keys.isNotEmpty) await store.removeMany(shelf, keys: keys);
    }
  }

  /// One short line in the browser's console, in every build, so the cause can be read where it happened.
  static void _tell(String what, Object error) => debugPrint('LCM sign-in: $what (${tellable(error)})');

  /// [error] in a few words that are safe to print: its kind and its message, never a token, nor an address's query or
  /// fragment (where a sign-in code travels).
  static String tellable(Object error) {
    final String words = switch (error) {
      OidcException(:final String message, :final OidcErrorResponse? errorResponse, :final Object? internalException) =>
        <String>[
          'OidcException: $message',
          ?errorResponse?.error,
          ?errorResponse?.errorDescription,
          if (internalException != null) tellable(internalException),
        ].join('; '),
      // Its message and source can quote the very text that could not be read.
      FormatException() => 'FormatException: saved data that cannot be read',
      _ => '${error.runtimeType}: $error',
    };
    final String safe = words
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[?#][^\s;)]*'), '')
        .replaceAll(RegExp(r'[A-Za-z0-9_\-.+/=]*[A-Za-z0-9_\-]{32,}[A-Za-z0-9_\-.+/=]*'), '[hidden]');
    return safe.length <= 300 ? safe : '${safe.substring(0, 300)}…';
  }

  @override
  Stream<SignedIn?> get changes => _manager.userChanges().map(_from).distinct();

  @override
  Future<void> signIn({bool createAccount = false, Uri? returnTo}) async {
    try {
      // Leaving writes on the shelves too, and their lists may have been spoiled since the app started.
      await _mendLists();
      await _manager.loginAuthorizationCodeFlow(
        originalUri: returnTo ?? Uri.base,
        // "prompt=create" is the standard's way to ask for the sign-up page instead of the login page. A sign-in
        // server that does not know it shows its login page, which links to sign-up.
        promptOverride: createAccount ? const <String>['create'] : null,
        options: _options,
      );
    } on Object catch (error) {
      _tell('could not open the sign-in page', error);
      throw SignInFailure(
        await _serverAnswers() ? brokenHereWords : "LCM can't open its sign-in page from this network.",
      );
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
