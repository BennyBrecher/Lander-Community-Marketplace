// The one connection to Serverpod, LCM's own server program (server build only).
//
// `Client` is the class Serverpod's generator wrote into the lcm_client package from the server's own code (SDD
// 6.1): `client.chat.sendMessage(...)` here calls the server's `ChatEndpoint.sendMessage`. Nobody at LCM writes the
// request, the JSON or the reply parsing.
//
// Every call carries the signed-in student's ACCESS TOKEN, the short-lived note from Keycloak that says who they
// are. [_KeycloakToken] hands the client a current one before each call. When Serverpod still refuses it (HTTP 401:
// it ran out between the check and the call), the client asks once for a renewed token and tries the call again.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lcm_client/lcm_client.dart' as api;
import 'package:serverpod_flutter/serverpod_flutter.dart';

import 'backend.dart';
import 'sign_in_gateway.dart';

class _KeycloakToken implements api.RefresherClientAuthKeyProvider {
  _KeycloakToken(this._gateway);

  final SignInGateway _gateway;

  /// The word "Bearer" and then the token: the standard way to present one. Null (nobody signed in) sends none.
  @override
  Future<String?> get authHeaderValue async {
    final String? token = await _gateway.accessToken();
    return token == null ? null : api.wrapAsBearerAuthHeaderValue(token);
  }

  @override
  Future<api.RefreshAuthKeyResult> refreshAuthKey({bool force = false}) async {
    final String? token = await _gateway.accessToken(forceRenew: true);
    return token == null ? api.RefreshAuthKeyResult.failedUnauthorized : api.RefreshAuthKeyResult.success;
  }
}

/// The app's one Serverpod client. Reading it in the demo build is a mistake, and says so.
final Provider<api.Client> apiClientProvider = Provider<api.Client>((Ref ref) {
  if (!usesServer) throw StateError('apiClientProvider was read in the demo build, which has no server.');
  final api.Client client = api.Client(apiUrl)
    ..authKeyProvider = _KeycloakToken(ref.watch(signInGatewayProvider))
    // Lets the client know when the device goes offline, so open live streams are closed and reconnected cleanly.
    ..connectivityMonitor = FlutterConnectivityMonitor();
  ref.onDispose(client.close);
  return client;
});
