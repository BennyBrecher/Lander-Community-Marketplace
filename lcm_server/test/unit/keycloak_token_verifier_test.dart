// The token check: a good Keycloak access token is accepted, and every kind of bad one is refused.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lcm_server/src/shared/auth/keycloak_token_verifier.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:pointycastle/export.dart' as pc;
import 'package:test/test.dart';

const issuer = 'https://lcmarketplace.com/auth/realms/lcm';
const subject = '0b0e7d2c-5d3f-4c59-9d7c-6f1a2b3c4d5e';

/// A throwaway RSA key pair, made fresh for this test run and never written anywhere.
pc.AsymmetricKeyPair<pc.RSAPublicKey, pc.RSAPrivateKey> newKeyPair() {
  final random = pc.FortunaRandom()
    ..seed(
      pc.KeyParameter(
        Uint8List.fromList(
          List.generate(32, (_) => Random.secure().nextInt(256)),
        ),
      ),
    );
  final generator = pc.RSAKeyGenerator()
    ..init(
      pc.ParametersWithRandom(
        pc.RSAKeyGeneratorParameters(BigInt.from(65537), 2048, 64),
        random,
      ),
    );
  return generator.generateKeyPair();
}

void main() {
  final realmKeys = newKeyPair();
  final strangerKeys = newKeyPair();

  /// What Keycloak's key address answers: the realm's public key under the ID "key-1".
  String keySet({String keyId = 'key-1'}) => jsonEncode({
    'keys': [
      {
        ...RSAPublicKey.raw(realmKeys.publicKey).toJWK(keyID: keyId),
        'use': 'sig',
        'alg': 'RS256',
      },
    ],
  });

  var downloads = 0;
  var served = keySet();
  var now = DateTime.utc(2026, 11, 30, 12);

  KeycloakTokenVerifier newVerifier() => KeycloakTokenVerifier(
    settings: KeycloakSettings(
      issuer: issuer,
      audience: 'lcm-api',
      jwksUrl: Uri.parse('$issuer/protocol/openid-connect/certs'),
    ),
    httpClient: MockClient((request) async {
      downloads++;
      return http.Response(served, 200);
    }),
    clock: () => now,
  );

  /// A token shaped like Keycloak's access token; each named argument breaks one thing.
  String token({
    pc.RSAPrivateKey? signedWith,
    String keyId = 'key-1',
    String tokenIssuer = issuer,
    Object audience = const ['lcm-api', 'account'],
    Duration expiresIn = const Duration(minutes: 5),
    bool withExpiry = true,
    Map<String, Object?> extra = const {},
  }) {
    final jwt = JWT(
      {
        'sub': subject,
        'aud': audience,
        'email': 'Moshe@Student.Touro.edu',
        'email_verified': true,
        'preferred_username': 'moshe',
        'sid': 'session-1',
        ...extra,
      },
      issuer: tokenIssuer,
      header: {'kid': keyId},
    );
    return jwt.sign(
      RSAPrivateKey.raw(signedWith ?? realmKeys.privateKey),
      algorithm: JWTAlgorithm.RS256,
      expiresIn: withExpiry ? expiresIn : null,
    );
  }

  setUp(() {
    downloads = 0;
    served = keySet();
    now = DateTime.utc(2026, 11, 30, 12);
  });

  group('Given a Keycloak realm with one signing key', () {
    test('when the token is good then its claims come back', () async {
      final claims = await newVerifier().verify(token());
      expect(claims, isNotNull);
      expect(claims!.subject, subject);
      expect(claims.email, 'moshe@student.touro.edu');
      expect(claims.emailVerified, isTrue);
      expect(claims.preferredUsername, 'moshe');
      expect(claims.sessionId, 'session-1');
    });

    test('when the token carries realm roles and a sign-in time then both '
        'are read, for the developer dashboard\'s two rules', () async {
      final signedInAt = DateTime.utc(2026, 11, 30, 11, 58);
      final claims = await newVerifier().verify(
        token(
          extra: {
            'realm_access': {
              'roles': ['default-roles-lcm', 'lcm-developer'],
            },
            'auth_time': signedInAt.millisecondsSinceEpoch ~/ 1000,
          },
        ),
      );
      expect(claims!.realmRoles, containsAll(['lcm-developer']));
      expect(claims.authenticatedAt, signedInAt);
    });

    test('when the token carries neither then the roles are empty and the '
        'sign-in time is unknown', () async {
      final claims = await newVerifier().verify(token());
      expect(claims!.realmRoles, isEmpty);
      expect(claims.authenticatedAt, isNull);
    });

    test('when realm_access is not the shape Keycloak sends then no role '
        'is read from it', () async {
      for (final odd in [
        'lcm-developer',
        ['lcm-developer'],
        {'roles': 'lcm-developer'},
        {
          'roles': [7, null],
        },
      ]) {
        final claims = await newVerifier().verify(
          token(extra: {'realm_access': odd}),
        );
        expect(claims!.realmRoles, isEmpty, reason: '$odd');
      }
    });

    test('when the token has expired then it is refused', () async {
      final expired = token(expiresIn: const Duration(seconds: -30));
      expect(await newVerifier().verify(expired), isNull);
    });

    test(
      'when the token carries no expiry at all then it is refused',
      () async {
        expect(await newVerifier().verify(token(withExpiry: false)), isNull);
      },
    );

    test('when another issuer signed it then it is refused', () async {
      final foreign = token(tokenIssuer: 'https://evil.example/realms/lcm');
      expect(await newVerifier().verify(foreign), isNull);
    });

    test('when the audience is not LCM\'s API then it is refused', () async {
      expect(await newVerifier().verify(token(audience: 'account')), isNull);
      expect(
        await newVerifier().verify(token(audience: ['lcm-app', 'account'])),
        isNull,
      );
    });

    test('when the audience is LCM\'s API alone, as one string, then it '
        'is accepted', () async {
      expect(await newVerifier().verify(token(audience: 'lcm-api')), isNotNull);
    });

    test('when a stranger\'s key signed it under the realm\'s key ID then '
        'it is refused', () async {
      final forged = token(signedWith: strangerKeys.privateKey);
      expect(await newVerifier().verify(forged), isNull);
    });

    test(
      'when the payload was changed after signing then it is refused',
      () async {
        final parts = token().split('.');
        final payload =
            jsonDecode(
                  utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
                )
                as Map<String, dynamic>;
        payload['sub'] = '11111111-2222-3333-4444-555555555555';
        final tampered = [
          parts[0],
          base64Url
              .encode(utf8.encode(jsonEncode(payload)))
              .replaceAll('=', ''),
          parts[2],
        ].join('.');
        expect(await newVerifier().verify(tampered), isNull);
      },
    );

    test('when the token names a key the realm does not have then it is '
        'refused', () async {
      final unknown = token(keyId: 'key-nobody-has');
      expect(await newVerifier().verify(unknown), isNull);
    });

    test('when the token claims a weaker algorithm then it is refused '
        'before any key is tried', () async {
      final hs256 = JWT(
        {'sub': subject, 'aud': 'lcm-api'},
        issuer: issuer,
        header: {'kid': 'key-1'},
      ).sign(SecretKey('guess'), expiresIn: const Duration(minutes: 5));
      final verifier = newVerifier();
      expect(await verifier.verify(hs256), isNull);
      expect(downloads, 0);
    });

    test('when the text is not a token then it is refused', () async {
      expect(await newVerifier().verify('not-a-token'), isNull);
      expect(await newVerifier().verify('a.b.c'), isNull);
    });
  });

  group('Given a real Keycloak key set: an encryption key listed first, '
      'then the signing key', () {
    final encryptionKeys = newKeyPair();

    /// What a real realm publishes: an RSA-OAEP key for encryption and an RS256 key for signing.
    String twoKeys() => jsonEncode({
      'keys': [
        {
          ...RSAPublicKey.raw(encryptionKeys.publicKey).toJWK(keyID: 'enc-1'),
          'use': 'enc',
          'alg': 'RSA-OAEP',
        },
        {
          ...RSAPublicKey.raw(realmKeys.publicKey).toJWK(keyID: 'key-1'),
          'use': 'sig',
          'alg': 'RS256',
        },
      ],
    });

    test('when a token signed by the signing key arrives then it is '
        'accepted: the key is chosen by its ID, not by being first', () async {
      served = twoKeys();
      expect(await newVerifier().verify(token()), isNotNull);
    });

    test(
      'when a token is signed with the encryption key under its own ID '
      'then it is refused: that key is never used to check signatures',
      () async {
        served = twoKeys();
        final misuse = token(
          signedWith: encryptionKeys.privateKey,
          keyId: 'enc-1',
        );
        expect(await newVerifier().verify(misuse), isNull);
      },
    );
  });

  group('Given the key set is kept in memory', () {
    test('when many tokens arrive then the keys are downloaded once', () async {
      final verifier = newVerifier();
      for (var i = 0; i < 5; i++) {
        expect(await verifier.verify(token()), isNotNull);
      }
      expect(downloads, 1);
    });

    test('when Keycloak rotates its key then the new key is fetched and '
        'accepted', () async {
      final verifier = newVerifier();
      expect(await verifier.verify(token()), isNotNull);

      served = keySet(keyId: 'key-2');
      now = now.add(const Duration(minutes: 1));
      expect(await verifier.verify(token(keyId: 'key-2')), isNotNull);
      expect(downloads, 2);
    });

    test('when tokens with made-up key IDs flood in then Keycloak is not '
        'asked again inside the gap', () async {
      final verifier = newVerifier();
      expect(await verifier.verify(token()), isNotNull);
      for (var i = 0; i < 10; i++) {
        expect(await verifier.verify(token(keyId: 'made-up-$i')), isNull);
      }
      expect(downloads, 1);
    });

    test(
      'when Keycloak cannot be reached then known keys keep working',
      () async {
        var fail = false;
        final verifier = KeycloakTokenVerifier(
          settings: KeycloakSettings(
            issuer: issuer,
            audience: 'lcm-api',
            jwksUrl: Uri.parse('$issuer/protocol/openid-connect/certs'),
          ),
          httpClient: MockClient((request) async {
            if (fail) throw http.ClientException('down');
            return http.Response(served, 200);
          }),
          clock: () => now,
        );
        expect(await verifier.verify(token()), isNotNull);
        fail = true;
        now = now.add(const Duration(minutes: 5));
        expect(await verifier.verify(token(keyId: 'other')), isNull);
        expect(await verifier.verify(token()), isNotNull);
      },
    );
  });

  group('Given the settings come from the environment', () {
    test('when only the issuer is set then the defaults follow from it', () {
      final settings = KeycloakSettings.fromEnvironment({
        'LCM_KEYCLOAK_ISSUER': issuer,
      })!;
      expect(settings.audience, 'lcm-api');
      expect(
        settings.jwksUrl.toString(),
        '$issuer/protocol/openid-connect/certs',
      );
    });

    test('when the issuer is missing then there are no settings', () {
      expect(KeycloakSettings.fromEnvironment({}), isNull);
    });

    test('when a private key address is given then it is used', () {
      final settings = KeycloakSettings.fromEnvironment({
        'LCM_KEYCLOAK_ISSUER': issuer,
        'LCM_KEYCLOAK_JWKS_URL':
            'http://keycloak:8180/auth/realms/lcm/protocol/openid-connect/certs',
      })!;
      expect(settings.jwksUrl.host, 'keycloak');
    });
  });
}
