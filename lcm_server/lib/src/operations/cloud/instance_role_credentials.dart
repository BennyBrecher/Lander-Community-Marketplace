// Where the server's AWS credentials come from. There is no key in LCM's code, its image or its .env file.
//
// On the EC2 machine, AWS itself hands out short-lived credentials for the machine's role (lcm-ec2-role)
// from a private address that only programs on that machine can reach: the "instance metadata service",
// at 169.254.169.254. A program first asks it for a session token, then for the role's name, then for that
// role's credentials, which last about six hours and are replaced before they run out. This class does
// those three requests and remembers the answer until five minutes before it expires.
//
// The server runs inside a Docker container, one network step further from that address than the machine
// itself, which is why the machine was launched with "metadata response hop limit 2" (docs/ops/aws-setup.md,
// step 5). With a hop limit of 1 the answer would never reach the container.
import 'dart:convert';

import 'package:aws_client/rds_2014_10_31.dart' show AwsClientCredentials;
import 'package:http/http.dart' as http;

class InstanceRoleCredentials {
  InstanceRoleCredentials({
    http.Client? httpClient,
    DateTime Function()? clock,
    Uri? metadataAddress,
    this.timeout = const Duration(seconds: 3),
  }) : _http = httpClient ?? http.Client(),
       _clock = clock ?? DateTime.now,
       _base = metadataAddress ?? Uri.parse('http://169.254.169.254');

  final http.Client _http;
  final DateTime Function() _clock;
  final Uri _base;
  final Duration timeout;

  AwsClientCredentials? _credentials;
  Future<AwsClientCredentials?>? _fetching;
  String? _instanceId;

  /// The function aws_client calls before each request. The unused parameter is part of its signature.
  Future<AwsClientCredentials?> provide({http.Client? client}) {
    final held = _credentials;
    final expires = held?.expiration;
    final stillGood =
        held != null &&
        (expires == null ||
            expires.isAfter(_clock().add(const Duration(minutes: 5))));
    if (stillGood) return Future.value(held);
    // Requests that arrive while a fetch is running wait for that one fetch.
    return _fetching ??= _fetch().whenComplete(() => _fetching = null);
  }

  /// The EC2 machine's own ID (i-0abc...), for reading its CloudWatch figures. Null off EC2.
  Future<String?> instanceId() async {
    if (_instanceId != null) return _instanceId;
    try {
      final token = await _sessionToken();
      if (token == null) return null;
      final id = await _get('/latest/meta-data/instance-id', token);
      return _instanceId = (id == null || id.isEmpty) ? null : id;
    } on Exception {
      return null;
    }
  }

  Future<AwsClientCredentials?> _fetch() async {
    // Credentials set in the environment win; that is how a developer's laptop would supply them.
    final fromEnvironment = AwsClientCredentials.resolve();
    if (fromEnvironment != null) return _credentials = fromEnvironment;
    try {
      final token = await _sessionToken();
      if (token == null) return null;
      const rolePath = '/latest/meta-data/iam/security-credentials/';
      final role = (await _get(rolePath, token))?.split('\n').first.trim();
      if (role == null || role.isEmpty) return null;
      final body = await _get('$rolePath$role', token);
      if (body == null) return null;
      final json = jsonDecode(body);
      if (json is! Map) return null;
      final accessKey = json['AccessKeyId'];
      final secretKey = json['SecretAccessKey'];
      final sessionToken = json['Token'];
      final expiration = json['Expiration'];
      if (accessKey is! String || secretKey is! String) return null;
      return _credentials = AwsClientCredentials(
        accessKey: accessKey,
        secretKey: secretKey,
        sessionToken: sessionToken is String ? sessionToken : null,
        expiration: expiration is String ? DateTime.tryParse(expiration) : null,
      );
    } on Exception {
      // Not on EC2, or the metadata service did not answer: no credentials.
      return null;
    }
  }

  /// Step one: a token for this conversation with the metadata service, good for six hours.
  Future<String?> _sessionToken() async {
    final response = await _http
        .put(
          _base.replace(path: '/latest/api/token'),
          headers: {'X-aws-ec2-metadata-token-ttl-seconds': '21600'},
        )
        .timeout(timeout);
    return response.statusCode == 200 ? response.body : null;
  }

  Future<String?> _get(String path, String token) async {
    final response = await _http
        .get(
          _base.replace(path: path),
          headers: {'X-aws-ec2-metadata-token': token},
        )
        .timeout(timeout);
    return response.statusCode == 200 ? response.body : null;
  }
}
