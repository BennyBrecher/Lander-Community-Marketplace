// Checks a Keycloak access token: the RS256 signature against the realm's public keys, then the issuer, the
// audience and the expiry (SDD 6.1, Authentication). Nothing here touches the database.
import 'dart:convert';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:http/http.dart' as http;

import '../lcm_env.dart';
import 'token_claims.dart';

/// Verifies access tokens for one Keycloak realm.
///
/// Keycloak signs every token with a private key and publishes the matching public keys at its JWKS address
/// (JWKS = JSON Web Key Set, a list of public keys, each with an ID). A token's header names the ID of the key
/// that signed it. This class downloads the set once, keeps it in memory, and downloads it again only when a
/// token names a key it has not seen, which is what happens after Keycloak rotates its keys.
class KeycloakTokenVerifier {
  KeycloakTokenVerifier({
    required this.settings,
    http.Client? httpClient,
    DateTime Function()? clock,
    this.minimumRefetchGap = const Duration(seconds: 30),
  }) : _http = httpClient ?? http.Client(),
       _clock = clock ?? DateTime.now;

  final KeycloakSettings settings;
  final http.Client _http;
  final DateTime Function() _clock;

  /// The shortest wait between two downloads of the key set, so a stream of tokens with made-up key IDs
  /// cannot make LCM hammer Keycloak.
  final Duration minimumRefetchGap;

  final Map<String, JWTKey> _keysById = {};
  DateTime? _lastFetch;
  Future<void>? _fetchInProgress;

  /// Returns the token's claims, or null if the token fails any check. A null answer means "not signed in";
  /// the caller never learns which check failed, and the token itself is never logged.
  Future<TokenClaims?> verify(String token) async {
    final keyId = _signingKeyId(token);
    if (keyId == null) return null;

    final key = await _keyFor(keyId);
    if (key == null) return null;

    final JWT jwt;
    try {
      // The library checks the signature, the expiry (exp), the not-before time (nbf) and the issuer (iss).
      // Its audience check wants an exact list, and Keycloak tokens carry several audiences, so the audience
      // is checked below instead.
      jwt = JWT.verify(token, key, issuer: settings.issuer);
    } on JWTException {
      return null;
    }

    final payload = jwt.payload;
    if (payload is! Map) return null;
    // The library only checks exp when it is present; a token with no expiry is refused here.
    if (payload['exp'] is! num) return null;
    if (!_audiences(payload['aud']).contains(settings.audience)) return null;

    final subject = payload['sub'];
    if (subject is! String || subject.isEmpty) return null;

    final email = payload['email'];
    final username = payload['preferred_username'];
    final sessionId = payload['sid'] ?? payload['jti'];
    final authTime = payload['auth_time'];
    return TokenClaims(
      subject: subject,
      email: email is String ? email.trim().toLowerCase() : null,
      emailVerified: payload['email_verified'] == true,
      preferredUsername: username is String ? username.trim() : null,
      sessionId: sessionId is String ? sessionId : null,
      realmRoles: _realmRoles(payload['realm_access']),
      authenticatedAt: authTime is num
          ? DateTime.fromMillisecondsSinceEpoch(
              (authTime * 1000).round(),
              isUtc: true,
            )
          : null,
    );
  }

  /// The names under realm_access.roles, or none when the token carries no such claim.
  Set<String> _realmRoles(Object? claim) {
    if (claim is! Map) return const {};
    final roles = claim['roles'];
    if (roles is! List) return const {};
    return roles.whereType<String>().toSet();
  }

  /// Reads the key ID out of the token's header, and refuses any token not signed with RS256. Insisting on
  /// RS256 here matters: it stops a forged token that claims a different, weaker algorithm in its header.
  String? _signingKeyId(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final header = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[0]))),
      );
      if (header is! Map) return null;
      if (header['alg'] != 'RS256') return null;
      final keyId = header['kid'];
      return keyId is String && keyId.isNotEmpty ? keyId : null;
    } on FormatException {
      return null;
    }
  }

  /// The public key with this ID, downloading the key set when the ID is not known yet.
  Future<JWTKey?> _keyFor(String keyId) async {
    final known = _keysById[keyId];
    if (known != null) return known;

    final last = _lastFetch;
    final fetchedRecently =
        last != null && _clock().difference(last) < minimumRefetchGap;
    if (fetchedRecently && _fetchInProgress == null) return null;

    // Requests that arrive while a download is running wait for that one download.
    await (_fetchInProgress ??= _fetchKeys().whenComplete(
      () => _fetchInProgress = null,
    ));
    return _keysById[keyId];
  }

  /// Downloads the realm's public keys and replaces the remembered set. A failed download keeps the old set.
  Future<void> _fetchKeys() async {
    _lastFetch = _clock();
    try {
      final response = await _http
          .get(settings.jwksUrl)
          .timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return;
      final body = jsonDecode(response.body);
      if (body is! Map || body['keys'] is! List) return;

      final fresh = <String, JWTKey>{};
      for (final entry in body['keys'] as List) {
        if (entry is! Map) continue;
        final jwk = Map<String, dynamic>.from(entry);
        final keyId = jwk['kid'];
        // Only RSA signing keys; Keycloak also publishes an encryption key in the same set.
        if (keyId is! String || jwk['kty'] != 'RSA') continue;
        if (jwk['use'] != null && jwk['use'] != 'sig') continue;
        try {
          fresh[keyId] = JWTKey.fromJWK(jwk);
        } on JWTException {
          continue;
        }
      }
      if (fresh.isNotEmpty) {
        _keysById
          ..clear()
          ..addAll(fresh);
      }
    } on Exception {
      // Keycloak could not be reached. Tokens signed with keys already remembered keep working.
    }
  }

  /// The aud claim is one string or a list of strings; either way, the audiences as a list.
  List<String> _audiences(Object? claim) {
    if (claim is String) return [claim];
    if (claim is List) return claim.whereType<String>().toList();
    return const [];
  }
}
