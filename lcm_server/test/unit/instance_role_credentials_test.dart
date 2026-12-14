// The machine role's credentials: fetched from EC2's metadata service in three steps, remembered until just
// before they expire, and absent (not an error) anywhere that is not EC2.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lcm_server/src/operations/cloud/instance_role_credentials.dart';
import 'package:test/test.dart';

void main() {
  var now = DateTime.utc(2026, 12, 2, 12);
  final asked = <String>[];
  var expires = DateTime.utc(2026, 12, 2, 18);
  var reachable = true;

  http.Client metadataService() => MockClient((request) async {
    if (!reachable) throw http.ClientException('no route to host');
    asked.add('${request.method} ${request.url.path}');
    if (request.method == 'PUT' && request.url.path == '/latest/api/token') {
      expect(
        request.headers['X-aws-ec2-metadata-token-ttl-seconds'],
        isNotNull,
      );
      return http.Response('session-token', 200);
    }
    // Every other answer needs the session token from step one.
    if (request.headers['X-aws-ec2-metadata-token'] != 'session-token') {
      return http.Response('', 401);
    }
    switch (request.url.path) {
      case '/latest/meta-data/iam/security-credentials/':
        return http.Response('lcm-ec2-role\n', 200);
      case '/latest/meta-data/iam/security-credentials/lcm-ec2-role':
        return http.Response(
          jsonEncode({
            'Code': 'Success',
            'AccessKeyId': 'ASIAEXAMPLE',
            'SecretAccessKey': 'secret-example',
            'Token': 'role-session-token',
            'Expiration': expires.toIso8601String(),
          }),
          200,
        );
      case '/latest/meta-data/instance-id':
        return http.Response('i-0123456789abcdef0', 200);
    }
    return http.Response('', 404);
  });

  InstanceRoleCredentials newCredentials() => InstanceRoleCredentials(
    httpClient: metadataService(),
    clock: () => now,
    timeout: const Duration(seconds: 1),
  );

  setUp(() {
    now = DateTime.utc(2026, 12, 2, 12);
    expires = DateTime.utc(2026, 12, 2, 18);
    reachable = true;
    asked.clear();
  });

  group('Given a server running on the EC2 machine', () {
    test('when credentials are asked for then the three steps run in '
        'order and the role\'s keys come back', () async {
      final credentials = await newCredentials().provide();
      expect(credentials, isNotNull);
      expect(credentials!.accessKey, 'ASIAEXAMPLE');
      expect(credentials.secretKey, 'secret-example');
      expect(credentials.sessionToken, 'role-session-token');
      expect(credentials.expiration, expires);
      expect(asked, [
        'PUT /latest/api/token',
        'GET /latest/meta-data/iam/security-credentials/',
        'GET /latest/meta-data/iam/security-credentials/lcm-ec2-role',
      ]);
    });

    test('when they are asked for again then the remembered ones are '
        'used, until five minutes before they expire', () async {
      final source = newCredentials();
      await source.provide();
      asked.clear();

      now = expires.subtract(const Duration(minutes: 6));
      await source.provide();
      expect(asked, isEmpty);

      now = expires.subtract(const Duration(minutes: 4));
      expires = expires.add(const Duration(hours: 6));
      final renewed = await source.provide();
      expect(asked, isNotEmpty);
      expect(renewed!.expiration, expires);
    });

    test('when many requests arrive at once then one fetch serves them '
        'all', () async {
      final source = newCredentials();
      await Future.wait([source.provide(), source.provide(), source.provide()]);
      expect(asked.where((line) => line.startsWith('PUT')).length, 1);
    });

    test('when the machine\'s ID is asked for then it comes from the same '
        'service', () async {
      expect(await newCredentials().instanceId(), 'i-0123456789abcdef0');
    });
  });

  group('Given a server that is not on EC2', () {
    test('when credentials are asked for then there are none, and '
        'nothing throws', () async {
      reachable = false;
      final source = newCredentials();
      expect(await source.provide(), isNull);
      expect(await source.instanceId(), isNull);
    });
  });
}
