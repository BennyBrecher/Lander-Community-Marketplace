// Starting sign-in when something is wrong (round 6 G3, 2026-12-21), with the REAL `oidc` package, its real store and
// a small sign-in server of the test's own on this machine. The owner's Safari said "LCM can't reach its sign-in
// server from this network." on every visit while Chrome signed in: the sentence was said for any failure at all.
//
// Which saved data stops a start, as the package behaves today (each is a case below):
//   - a sign-in the server answered with an error, kept by the package: throws OidcException, on EVERY start;
//   - the store's own list of what it holds cannot be read: throws (a TypeError here, a FormatException in a browser);
//   - storage that is not available: throws whatever the browser throws;
//   - a saved token that cannot be read, or that has run out and cannot be renewed: throws nothing; nobody is
//     signed in.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/backend/oidc_sign_in_gateway.dart';
import 'package:lcm/core/backend/sign_in_gateway.dart';
import 'package:oidc/oidc.dart';
import 'package:oidc_default_store/oidc_default_store.dart';
// The in-memory storage the plugin's own tests use; it comes with shared_preferences.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// A sign-in server that only describes itself. Its port is whichever is free.
class _Server {
  _Server(this._http) {
    _http.listen((HttpRequest request) async {
      asked.add(request.uri.path);
      request.response.headers.contentType = ContentType.json;
      if (request.uri.path.endsWith('/.well-known/openid-configuration')) {
        request.response.write(jsonEncode(<String, Object>{
          'issuer': '$issuer',
          'authorization_endpoint': '$issuer/auth',
          'token_endpoint': '$issuer/token',
          'jwks_uri': '$issuer/certs',
        }));
      } else if (request.uri.path.endsWith('/certs')) {
        request.response.write(jsonEncode(<String, Object>{
          'keys': <Object>[
            <String, dynamic>{...key.toJson()}..remove('d'),
          ],
        }));
      } else if (signsIn && !spent) {
        // A code is good once, as at Keycloak.
        spent = true;
        final int now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final JsonWebSignatureBuilder token = JsonWebSignatureBuilder()
          ..jsonContent = <String, Object>{
            'iss': '$issuer',
            'sub': 'student-1',
            'aud': 'lcm-app',
            'nonce': 'n1',
            'iat': now,
            'exp': now + 300,
          }
          ..addRecipient(key, algorithm: 'ES256');
        request.response.write(jsonEncode(<String, Object>{
          'access_token': 'a',
          'refresh_token': 'r',
          'token_type': 'Bearer',
          'expires_in': 300,
          'id_token': token.build().toCompactSerialization(),
        }));
      } else {
        request.response.statusCode = 400;
        request.response.write(jsonEncode(<String, Object>{'error': 'invalid_grant'}));
      }
      await request.response.close();
    });
  }

  static Future<_Server> open() async => _Server(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _http;
  final List<String> asked = <String>[];

  /// True: it swaps a sign-in's one-time code for tokens, once.
  bool signsIn = false;
  bool spent = false;
  static final JsonWebKey key = JsonWebKey.fromJson(<String, dynamic>{
    ...JsonWebKey.generate('ES256').toJson(),
    'kid': 'k1',
  })!;

  Uri get issuer => Uri.parse('http://${_http.address.address}:${_http.port}/realms/lcm');
  Future<void> close() => _http.close(force: true);
}

/// A browser that lets nothing be stored.
class _NoStorage extends OidcMemoryStore {
  @override
  Future<void> init() => throw StateError('The operation is insecure.');
}

void main() {
  late _Server server;
  late List<String> printed;
  late DebugPrintCallback print;

  /// What the browser has saved, by the names the package gives it.
  void saved(Map<String, Object> data) =>
      SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.withData(data);

  OidcSignInGateway gateway({OidcStore Function()? store}) => OidcSignInGateway(
        issuer: server.issuer,
        clientId: 'lcm-app',
        redirectPage: Uri.parse('http://app.test/redirect.html'),
        openStore: store ?? OidcDefaultStore.new,
      );

  Matcher failsWith(String words) =>
      throwsA(isA<SignInFailure>().having((SignInFailure f) => f.message, 'message', words));

  /// A sign-in begun a minute ago that came back with [query] in its address.
  Map<String, Object> cameBack(String query) => <String, Object>{
        'oidc.keys.state': <String>['s1'],
        'oidc.keys.response.state': <String>['s1'],
        'oidc.state.s1': OidcAuthorizeState(
          id: 's1',
          redirectUri: Uri.parse('http://app.test/redirect.html'),
          clientId: 'lcm-app',
          nonce: 'n1',
          codeChallenge: null,
          originalUri: null,
          managerId: null,
          options: null,
          extraTokenHeaders: null,
          extraTokenParams: null,
        ).toStorageString(),
        'oidc.response.state.s1': 'http://app.test/redirect.html?$query&state=s1',
      };

  setUp(() async {
    server = await _Server.open();
    printed = <String>[];
    print = debugPrint;
    debugPrint = (String? words, {int? wrapWidth}) => printed.add(words ?? '');
    saved(<String, Object>{});
  });
  tearDown(() async {
    debugPrint = print;
    await server.close();
  });

  test('nothing saved: nobody is signed in, nothing is printed', () async {
    expect(await gateway().start(), isNull);
    expect(printed, isEmpty);
  });

  test('the sign-in server does not answer: the network sentence, and "Try again" works once it does', () async {
    final Uri issuer = server.issuer;
    final OidcSignInGateway it = gateway();
    await server.close();
    await expectLater(it.start(), failsWith("LCM can't reach its sign-in server from this network."));
    expect(printed, hasLength(1));
    expect(printed.single, startsWith('LCM sign-in: could not start (OidcException'));
    // The network is back.
    server = _Server(await HttpServer.bind(InternetAddress.loopbackIPv4, issuer.port));
    expect(await it.start(), isNull);
  });

  test('the network is down: what is saved is kept', () async {
    saved(<String, Object>{
      'oidc.keys.secureTokens': <String>['currentToken'],
      'oidc.secureTokens.currentToken': 'kept',
    });
    final OidcSignInGateway it = gateway();
    await server.close();
    await expectLater(it.start(), failsWith(OidcSignInGateway.unreachableWords));
    final OidcDefaultStore store = OidcDefaultStore();
    await store.init();
    expect(await store.getAllKeys(OidcStoreNamespace.secureTokens), contains('currentToken'));
  });

  test('a sign-in the server answered with an error stops the package on every start; the app recovers', () async {
    saved(cameBack('error=temporarily_unavailable&error_description=authentication_expired'));
    // The package alone: it throws, and a new start over the same storage throws again.
    for (int visit = 0; visit < 2; visit++) {
      final OidcUserManager alone = OidcUserManager.lazy(
        discoveryDocumentUri: OidcUtils.getOpenIdConfigWellKnownUri(server.issuer),
        clientCredentials: const OidcClientAuthentication.none(clientId: 'lcm-app'),
        store: OidcDefaultStore(),
        settings: OidcUserManagerSettings(redirectUri: Uri.parse('http://app.test/redirect.html')),
      );
      await expectLater(alone.init(), throwsA(isA<OidcException>()), reason: 'visit $visit');
      // Its own way of forgetting a user does not clear it.
      await alone.forgetUser();
    }
    printed.clear();
    // Back from Keycloak with nobody signed in: said, not silent (round 9).
    await expectLater(gateway().start(), failsWith(OidcSignInGateway.brokenHereWords));
    expect(printed, hasLength(1));
    expect(printed.single, contains('authentication_expired'));
    // And the next visit starts clean.
    printed.clear();
    expect(await gateway().start(), isNull);
    expect(printed, isEmpty);
  });

  // Round 9 F1 (2026-12-22): with the list of the "discoveryDocument" shelf unreadable a student went round for good.
  // Every shelf the package has, by its own list of them.
  for (final OidcStoreNamespace shelf in OidcStoreNamespace.values) {
    test('the list "${shelf.value}" cannot be read, before leaving: mended, and every shelf can be used', () async {
      saved(<String, Object>{'oidc.keys.${shelf.value}': 'not a list'});
      expect(await gateway().start(), isNull);
      expect(printed, hasLength(1));
      expect(printed.single, contains('"${shelf.value}"'));
      // What leaving for Keycloak and coming back do: write on the shelves, and take off them.
      final OidcDefaultStore store = OidcDefaultStore();
      await store.init();
      for (final OidcStoreNamespace each in OidcStoreNamespace.values) {
        await store.set(each, key: 'x', value: '1');
        expect(await store.getAllKeys(each), contains('x'));
        await store.remove(each, key: 'x');
      }
      printed.clear();
      expect(await gateway().start(), isNull);
      expect(printed, isEmpty);
    });

    test('the list "${shelf.value}" cannot be read, on the way back: the student is signed in all the same', () async {
      server.signsIn = true;
      saved(<String, Object>{...cameBack('code=c1'), 'oidc.keys.${shelf.value}': 'not a list'});
      final SignedIn? who = await gateway().start();
      expect(who?.subject, 'student-1', reason: '$printed ${server.asked}');
      expect(printed, hasLength(1));
      // And stays signed in on the next visit.
      printed.clear();
      expect((await gateway().start())?.subject, 'student-1');
      expect(printed, isEmpty);
    });
  }

  test('back from Keycloak with nothing wrong: signed in', () async {
    server.signsIn = true;
    saved(cameBack('code=c1'));
    expect((await gateway().start())?.subject, 'student-1');
    expect(printed, isEmpty);
  });

  test('every list is unreadable at once: signed in all the same', () async {
    server.signsIn = true;
    saved(<String, Object>{
      ...cameBack('code=c1'),
      for (final OidcStoreNamespace shelf in OidcStoreNamespace.values) 'oidc.keys.${shelf.value}': 'not a list',
    });
    expect((await gateway().start())?.subject, 'student-1');
  });

  test('back from Keycloak and it cannot be finished: the card is told so once, then "Sign in" works again', () async {
    // The server refuses the code; and the note of the sign-in itself cannot be read.
    for (final Map<String, Object> back in <Map<String, Object>>[
      cameBack('code=c1'),
      <String, Object>{...cameBack('code=c1'), 'oidc.state.s1': '{"half'},
    ]) {
      saved(back);
      final OidcSignInGateway it = gateway();
      await expectLater(it.start(), failsWith(OidcSignInGateway.brokenHereWords));
      expect(await it.start(), isNull);
      expect(await gateway().start(), isNull);
    }
  });

  test('the page Keycloak sends a browser back to clears unreadable lists before the package writes on them', () {
    final String page = File('web/redirect.html').readAsStringSync();
    final int check = page.indexOf("name.indexOf('oidc.keys.')");
    expect(check, greaterThan(0));
    expect(check, lessThan(page.indexOf('setLocalStorage(')));
  });

  test('a saved token that cannot be read, half deleted or not: nobody is signed in, and no failure', () async {
    for (final String token in <String>['{"access_', 'null', '{"idToken":"a.b.c","refreshToken":"r"}']) {
      saved(<String, Object>{
        'oidc.keys.secureTokens': <String>['currentToken', 'currentUserInfo'],
        'oidc.secureTokens.currentToken': token,
      });
      expect(await gateway().start(), isNull, reason: token);
      expect(printed, isEmpty, reason: token);
    }
  });

  test('a saved session the server now refuses: nobody is signed in, and no failure', () async {
    String part(Map<String, Object> json) => base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
    final DateTime then = DateTime.now().toUtc().subtract(const Duration(days: 2));
    final int seconds = then.millisecondsSinceEpoch ~/ 1000;
    final String idToken = <String>[
      part(<String, Object>{'alg': 'RS256', 'typ': 'JWT', 'kid': 'k1'}),
      part(<String, Object>{
        'iss': '${server.issuer}',
        'sub': 'student-1',
        'aud': 'lcm-app',
        'iat': seconds,
        'exp': seconds + 300,
      }),
      'c2ln',
    ].join('.');
    final OidcToken token = OidcToken(
      creationTime: then,
      idToken: idToken,
      accessToken: 'old',
      refreshToken: 'ended',
      tokenType: 'Bearer',
      expiresIn: const Duration(minutes: 5),
    );
    saved(<String, Object>{
      'oidc.keys.secureTokens': <String>['currentToken'],
      'oidc.secureTokens.currentToken': jsonEncode(token.toJson()),
    });
    expect(await gateway().start(), isNull);
    expect(printed, isEmpty);
    // It did ask the server, which refused.
    expect(server.asked.any((String path) => path.endsWith('/token') || path.endsWith('/certs')), isTrue,
        reason: '${server.asked}');
  });

  test('storage is not available: the second failure says what to do, and is printed too', () async {
    final OidcSignInGateway it = gateway(store: _NoStorage.new);
    await expectLater(
      it.start(),
      failsWith("LCM could not start sign-in in this browser. Try again, or clear this site's saved data in the "
          "browser's settings."),
    );
    expect(printed, hasLength(2));
    expect(printed.last, contains('The operation is insecure.'));
  });

  test('the printed line never holds a token, a code or the text that could not be read', () {
    final String token = 'eyJhbGciOiJSUzI1NiJ9.${'eyJzdWIiOiIxMiJ9' * 3}.c2ln';
    for (final Object error in <Object>[
      OidcException('Refused at https://auth.test/cb?code=SECRETCODE&state=s1#id_token=SECRETCODE'),
      OidcException('No', internalException: StateError('token $token')),
      FormatException('Unexpected end', '{"access_token":"SECRETCODE'),
    ]) {
      final String told = OidcSignInGateway.tellable(error);
      expect(told, isNot(contains('SECRETCODE')));
      expect(told, isNot(contains('eyJ')));
    }
    expect(OidcSignInGateway.tellable(StateError('x' * 20 + ' ' * 3 + 'y ' * 400)).length, lessThanOrEqualTo(301));
  });
}
