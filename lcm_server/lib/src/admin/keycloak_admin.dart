// The server's own sign-in to Keycloak's admin interface (SDD 6.5), used by the developer dashboard to list
// sign-ins that never reached LCM, send a verification email again, end a person's sessions, remove a
// sign-in when a student is deleted, and make the sign-in of an invited staff member.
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

/// Keycloak's admin interface refused or did not answer. [message] is one plain sentence. [status] is the HTTP
/// status Keycloak answered with, when it answered; [reason] is the short error text from its answer, when it gave
/// one (never a token: see [keycloakReason]).
class KeycloakAdminFailure implements Exception {
  const KeycloakAdminFailure(this.message, {this.status, this.reason});

  final String message;
  final int? status;
  final String? reason;

  /// True when Keycloak itself said no to the request (a 4xx other than a missing permission), as opposed to
  /// failing inside (5xx: for an email, its mail server) or not answering.
  bool get refused =>
      status != null && status! >= 400 && status! < 500 && !noPermission;

  /// True when the server's admin client was not let in (401 or 403).
  bool get noPermission => status == 401 || status == 403;

  @override
  String toString() => 'KeycloakAdminFailure: $message';
}

/// Keycloak already has a sign-in with this email or username (it answered 409).
class KeycloakLoginTaken extends KeycloakAdminFailure {
  const KeycloakLoginTaken()
    : super('Keycloak already has a sign-in with this email.');
}

/// The short error text of a Keycloak answer, or null: its "errorMessage", "error_description" or "error",
/// on one line, at most 200 characters. Anything that looks like a token (a JWT starts "eyJ") is dropped, so a
/// secret can never reach the dashboard.
String? keycloakReason(String body) {
  Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    return null;
  }
  if (decoded is! Map) return null;
  for (final key in ['errorMessage', 'error_description', 'error']) {
    final value = decoded[key];
    if (value is! String) continue;
    final text = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty || text.contains('eyJ')) continue;
    return text.length > 200 ? '${text.substring(0, 197)}...' : text;
  }
  return null;
}

/// What an invited staff member is asked to do from the emailed link: set a password, and confirm the email.
/// VERIFY_EMAIL is there because Keycloak 26.8 marks the email verified only when that action is in the link
/// (ExecuteActionsActionTokenHandler); LCM refuses a first sign-in without a verified email.
const staffInviteActions = ['UPDATE_PASSWORD', 'VERIFY_EMAIL'];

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

  /// The sign-in whose email is exactly [email], or null when there is none.
  Future<KeycloakUser?> userByEmail(String email) async {
    final response = await _send(
      'GET',
      _admin('/users', {
        'email': email,
        'exact': 'true',
        'briefRepresentation': 'true',
      }),
    );
    _expect(response, 200, 'look up a sign-in');
    final body = jsonDecode(response.body);
    if (body is! List) return null;
    for (final entry in body) {
      if (entry is Map &&
          entry['id'] is String &&
          (entry['email'] as String?)?.toLowerCase() == email.toLowerCase()) {
        return KeycloakUser(
          id: entry['id'] as String,
          username: (entry['username'] as String?) ?? '',
          email: entry['email'] as String?,
          emailVerified: entry['emailVerified'] == true,
        );
      }
    }
    return null;
  }

  /// Makes the sign-in of an invited staff member: the email is also the username, no password yet, and
  /// [staffInviteActions] waiting. Answers the new sign-in's ID. Throws [KeycloakLoginTaken] when the email
  /// already has one.
  Future<String> createInvitedUser({
    required String email,
    required String firstName,
    String? lastName,
  }) async {
    final response = await _send(
      'POST',
      _admin('/users'),
      json: {
        'username': email,
        'email': email,
        'emailVerified': false,
        'enabled': true,
        'firstName': firstName,
        'lastName': ?lastName,
        'requiredActions': staffInviteActions,
      },
    );
    if (response.statusCode == 409) throw const KeycloakLoginTaken();
    _expect(response, 201, 'make the sign-in');
    // Keycloak answers 201 with the new user's address in Location: .../users/<id>.
    final location = response.headers['location'];
    final id = location == null ? null : Uri.parse(location).pathSegments.last;
    if (id != null && id.isNotEmpty) return id;
    final made = await userByEmail(email);
    if (made == null) {
      throw const KeycloakAdminFailure(
        'Keycloak made the sign-in but did not say its ID.',
      );
    }
    return made.id;
  }

  /// Asks Keycloak to email [userId] its link to do [staffInviteActions]. The link works for [lifespan] and,
  /// when the settings name the site, ends on LCM.
  Future<void> sendInvitationEmail(
    String userId, {
    required Duration lifespan,
  }) async {
    final redirect = settings.appRedirectUrl;
    final response = await _send(
      'PUT',
      _admin('/users/$userId/execute-actions-email', {
        'lifespan': '${lifespan.inSeconds}',
        if (redirect != null) 'client_id': settings.appClientId,
        'redirect_uri': ?redirect,
      }),
      json: staffInviteActions,
    );
    _expect(response, 204, 'send the invitation email');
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

  Future<http.Response> _send(String method, Uri uri, {Object? json}) async {
    try {
      final token = await _accessToken();
      final request = http.Request(method, uri)
        ..headers['Authorization'] = 'Bearer $token';
      if (json != null) {
        request
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode(json);
      }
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
    final code = response.statusCode;
    final reason = keycloakReason(response.body);
    if (code == 401 || code == 403) {
      // Two causes seen for real: the client lacks the roles, or (Keycloak 26.8, 2026-12-20) it lacks the built-in
      // kc-admin-api client scope, so its token is not meant for the admin interface and every call gets a 401
      // even with both roles.
      throw KeycloakAdminFailure(
        'Keycloak refused to $doing ($code): the server\'s admin client '
        '${settings.clientId} was not let in. Check two things on that client '
        'in Keycloak: it has the view-users and manage-users roles, and its '
        'client scopes include the built-in kc-admin-api scope (without it '
        'the client\'s token is not accepted by the admin interface, even with '
        'both roles).',
        status: code,
        reason: reason,
      );
    }
    if (code >= 400 && code < 500) {
      throw KeycloakAdminFailure(
        'Keycloak refused to $doing ($code)'
        '${reason == null ? '.' : ': $reason'}',
        status: code,
        reason: reason,
      );
    }
    throw KeycloakAdminFailure(
      'Keycloak could not $doing (it answered $code)'
      '${reason == null ? '.' : ': $reason'}',
      status: code,
      reason: reason,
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
