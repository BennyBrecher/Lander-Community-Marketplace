// The server's own sign-in to Keycloak's admin interface (SDD 6.5), used by the developer dashboard to list
// sign-ins that never reached LCM, send a verification email again, end a person's sessions, and remove a
// sign-in when a student is deleted.
//
// Keycloak keeps the passwords and sessions; LCM keeps the profile. Deleting a student from LCM alone would
// leave a sign-in behind that could walk straight back in, so the two have to go together.
//
// How it signs in: Keycloak has a client named for the server (lcm-admin-api) with a secret. The server
// trades the name and secret for a short-lived token ("client credentials"), then sends that token with each
// admin request. That client is given exactly two abilities in Keycloak: view users and manage users. It is
// reached over the private Docker network only; Caddy never passes /auth/admin to the internet.
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../shared/lcm_env.dart';

/// One Keycloak user as the admin interface lists it.
class KeycloakUser {
  const KeycloakUser({
    required this.id,
    required this.username,
    this.email,
    this.emailVerified = false,
    this.createdAt,
  });

  final String id;
  final String username;
  final String? email;
  final bool emailVerified;
  final DateTime? createdAt;
}

/// Keycloak's admin interface refused or did not answer. [message] is one plain sentence.
class KeycloakAdminFailure implements Exception {
  const KeycloakAdminFailure(this.message);

  final String message;

  @override
  String toString() => 'KeycloakAdminFailure: $message';
}

class KeycloakAdmin {
  KeycloakAdmin(
    this.settings, {
    http.Client? httpClient,
    DateTime Function()? clock,
  }) : _http = httpClient ?? http.Client(),
       _clock = clock ?? DateTime.now;

  /// The one client the endpoints share; null when the server was started without the three settings.
  /// A test replaces it.
  static KeycloakAdmin? instance = _fromEnvironment();

  static KeycloakAdmin? _fromEnvironment() {
    final settings = KeycloakAdminSettings.fromEnvironment();
    return settings == null ? null : KeycloakAdmin(settings);
  }

  final KeycloakAdminSettings settings;
  final http.Client _http;
  final DateTime Function() _clock;

  String? _token;
  DateTime? _tokenExpires;

  static const _timeout = Duration(seconds: 8);

  Uri _admin(String path, [Map<String, String>? query]) => Uri.parse(
    '${settings.baseUrl}/admin/realms/${settings.realm}$path',
  ).replace(queryParameters: query);

  /// Up to [max] sign-ins, matching [search] in the username or email when given.
  Future<List<KeycloakUser>> users({String? search, int max = 100}) async {
    final response = await _send(
      'GET',
      _admin('/users', {
        'max': '$max',
        'briefRepresentation': 'true',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      }),
    );
    _expect(response, 200, 'list sign-ins');
    final body = jsonDecode(response.body);
    if (body is! List) return const [];
    return [
      for (final entry in body)
        if (entry is Map && entry['id'] is String)
          KeycloakUser(
            id: entry['id'] as String,
            username: (entry['username'] as String?) ?? '',
            email: entry['email'] as String?,
            emailVerified: entry['emailVerified'] == true,
            createdAt: entry['createdTimestamp'] is int
                ? DateTime.fromMillisecondsSinceEpoch(
                    entry['createdTimestamp'] as int,
                    isUtc: true,
                  )
                : null,
          ),
    ];
  }

  /// How many sign-ins match [search] (all of them without one), by Keycloak's own count.
  Future<int> userCount({String? search}) async {
    final response = await _send(
      'GET',
      _admin('/users/count', {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      }),
    );
    _expect(response, 200, 'count sign-ins');
    final body = jsonDecode(response.body);
    if (body is! int) {
      throw const KeycloakAdminFailure('Keycloak answered the count oddly.');
    }
    return body;
  }

  /// Removes a sign-in for good. True when it was removed, or was already gone.
  Future<bool> deleteUser(String userId) async {
    final response = await _send('DELETE', _admin('/users/$userId'));
    if (response.statusCode == 404) return true;
    _expect(response, 204, 'remove the sign-in');
    return true;
  }

  /// Ends every session of this person, so a closed account is signed out everywhere at once.
  Future<void> signOutEverywhere(String userId) async {
    final response = await _send('POST', _admin('/users/$userId/logout'));
    if (response.statusCode == 404) return;
    _expect(response, 204, 'end the sessions');
  }

  /// Sends the "verify your email" message again.
  Future<void> resendVerification(String userId) async {
    final response = await _send(
      'PUT',
      _admin('/users/$userId/send-verify-email'),
    );
    _expect(response, 204, 'send the verification email');
  }

  Future<http.Response> _send(String method, Uri uri) async {
    try {
      final token = await _accessToken();
      final request = http.Request(method, uri)
        ..headers['Authorization'] = 'Bearer $token';
      return await http.Response.fromStream(
        await _http.send(request).timeout(_timeout),
      );
    } on KeycloakAdminFailure {
      rethrow;
    } on Exception {
      throw const KeycloakAdminFailure('Keycloak did not answer.');
    }
  }

  void _expect(http.Response response, int status, String doing) {
    if (response.statusCode == status) return;
    if (response.statusCode == 401 || response.statusCode == 403) {
      // Two causes seen for real: the client lacks the roles, or (Keycloak 26.8, 2026-12-20) it lacks the built-in
      // kc-admin-api client scope, so its token is not meant for the admin interface and every call gets a 401
      // even with both roles.
      throw KeycloakAdminFailure(
        'Keycloak refused to $doing (${response.statusCode}): the server\'s '
        'admin client ${settings.clientId} was not let in. Check two things on '
        'that client in Keycloak: it has the view-users and manage-users roles, '
        'and its client scopes include the built-in kc-admin-api scope (without '
        'it the client\'s token is not accepted by the admin interface, even '
        'with both roles).',
      );
    }
    throw KeycloakAdminFailure(
      'Keycloak could not $doing (it answered ${response.statusCode}).',
    );
  }

  /// A token for the admin interface, kept until half a minute before it runs out.
  Future<String> _accessToken() async {
    final held = _token;
    final expires = _tokenExpires;
    if (held != null && expires != null && expires.isAfter(_clock())) {
      return held;
    }
    final response = await _http
        .post(
          Uri.parse(
            '${settings.baseUrl}/realms/${settings.realm}'
            '/protocol/openid-connect/token',
          ),
          body: {
            'grant_type': 'client_credentials',
            'client_id': settings.clientId,
            'client_secret': settings.clientSecret,
          },
        )
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw KeycloakAdminFailure(
        'Keycloak would not sign the server in (it answered '
        '${response.statusCode}). Check LCM_KEYCLOAK_ADMIN_CLIENT_ID and '
        'LCM_KEYCLOAK_ADMIN_CLIENT_SECRET.',
      );
    }
    final body = jsonDecode(response.body);
    final token = body is Map ? body['access_token'] : null;
    if (token is! String) {
      throw const KeycloakAdminFailure(
        'Keycloak answered the server\'s sign-in without a token.',
      );
    }
    final lifetime = body is Map && body['expires_in'] is num
        ? (body['expires_in'] as num).toInt()
        : 60;
    _token = token;
    _tokenExpires = _clock().add(Duration(seconds: lifetime - 30));
    return token;
  }
}
