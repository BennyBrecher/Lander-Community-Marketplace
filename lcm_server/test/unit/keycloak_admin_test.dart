// The server's own sign-in to Keycloak's admin interface: it trades its client name and secret for a token,
// reuses the token until it is about to run out, and turns Keycloak's refusals into plain sentences.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lcm_server/src/admin/keycloak_admin.dart';
import 'package:lcm_server/src/shared/lcm_env.dart';
import 'package:test/test.dart';

const userId = '0b0e7d2c-5d3f-4c59-9d7c-6f1a2b3c4d5e';

void main() {
  var now = DateTime.utc(2026, 12, 2, 12);
  final asked = <String>[];
  var tokenStatus = 200;
  var usersStatus = 200;
  var deleteStatus = 204;

  KeycloakAdmin newAdmin() => KeycloakAdmin(
    const KeycloakAdminSettings(
      baseUrl: 'http://keycloak:8180/auth',
      realm: 'lcm',
      clientId: 'lcm-admin-api',
      clientSecret: 'not-a-real-secret',
    ),
    clock: () => now,
    httpClient: MockClient((request) async {
      asked.add('${request.method} ${request.url.path}');
      if (request.url.path.endsWith('/protocol/openid-connect/token')) {
        expect(request.bodyFields['grant_type'], 'client_credentials');
        expect(request.bodyFields['client_id'], 'lcm-admin-api');
        if (tokenStatus != 200) return http.Response('{}', tokenStatus);
        return http.Response(
          jsonEncode({'access_token': 'admin-token', 'expires_in': 60}),
          200,
        );
      }
      expect(request.headers['Authorization'], 'Bearer admin-token');
      if (request.method == 'GET' && request.url.path.endsWith('/users')) {
        if (usersStatus != 200) return http.Response('', usersStatus);
        return http.Response(
          jsonEncode([
            {
              'id': userId,
              'username': 'moshe',
              'email': 'moshe@student.touro.edu',
              'emailVerified': false,
              'createdTimestamp': 1796212800000,
            },
            {'username': 'no-id'},
          ]),
          200,
        );
      }
      if (request.method == 'DELETE') return http.Response('', deleteStatus);
      return http.Response('', 204);
    }),
  );

  setUp(() {
    now = DateTime.utc(2026, 12, 2, 12);
    asked.clear();
    tokenStatus = 200;
    usersStatus = 200;
    deleteStatus = 204;
  });

  group('Given a Keycloak that knows the server\'s client', () {
    test('when sign-ins are listed then the server signs in first and the '
        'rows come back, without the one that has no ID', () async {
      final users = await newAdmin().users(search: 'mos');
      expect(
        asked.first,
        endsWith('/realms/lcm/protocol/openid-connect/token'),
      );
      expect(
        asked.last,
        '/auth/admin/realms/lcm/users'.replaceFirst('/', 'GET /'),
      );
      expect(users, hasLength(1));
      expect(users.single.id, userId);
      expect(users.single.emailVerified, isFalse);
      expect(users.single.createdAt, isNotNull);
    });

    test('when two calls follow each other then the token is asked for '
        'once, and again only when it is about to run out', () async {
      final admin = newAdmin();
      await admin.users();
      await admin.signOutEverywhere(userId);
      expect(asked.where((line) => line.contains('/token')).length, 1);

      now = now.add(const Duration(seconds: 45));
      await admin.resendVerification(userId);
      expect(asked.where((line) => line.contains('/token')).length, 2);
    });

    test('when a sign-in is removed then Keycloak is asked to delete that '
        'one user', () async {
      expect(await newAdmin().deleteUser(userId), isTrue);
      expect(asked.last, 'DELETE /auth/admin/realms/lcm/users/$userId');
    });

    test('when the sign-in is already gone then removing it still '
        'succeeds', () async {
      deleteStatus = 404;
      expect(await newAdmin().deleteUser(userId), isTrue);
    });
  });

  group('Given Keycloak says no', () {
    test('when the server\'s client is refused a token then the failure '
        'names the two settings to check', () async {
      tokenStatus = 401;
      expect(
        newAdmin().users(),
        throwsA(
          isA<KeycloakAdminFailure>().having(
            (f) => f.message,
            'message',
            contains('LCM_KEYCLOAK_ADMIN_CLIENT_SECRET'),
          ),
        ),
      );
    });

    test('when the client lacks its roles then the failure names them', () {
      usersStatus = 403;
      expect(
        newAdmin().users(),
        throwsA(
          isA<KeycloakAdminFailure>().having(
            (f) => f.message,
            'message',
            contains('manage-users'),
          ),
        ),
      );
    });
  });

  group('Given the settings come from the environment', () {
    test('when all three are set then the address loses its last slash', () {
      final settings = KeycloakAdminSettings.fromEnvironment({
        'LCM_KEYCLOAK_ADMIN_URL': 'http://keycloak:8180/auth/',
        'LCM_KEYCLOAK_ADMIN_CLIENT_ID': 'lcm-admin-api',
        'LCM_KEYCLOAK_ADMIN_CLIENT_SECRET': 'x',
      });
      expect(settings!.baseUrl, 'http://keycloak:8180/auth');
      expect(settings.realm, 'lcm');
    });

    test('when one is missing then there are no settings', () {
      expect(
        KeycloakAdminSettings.fromEnvironment({
          'LCM_KEYCLOAK_ADMIN_URL': 'http://keycloak:8180/auth',
          'LCM_KEYCLOAK_ADMIN_CLIENT_ID': 'lcm-admin-api',
        }),
        isNull,
      );
    });
  });
}
