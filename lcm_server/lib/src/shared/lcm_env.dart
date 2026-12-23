// The settings LCM reads from environment variables, in one place. Production sets them in the container's
// environment file, which lives on the machine and never in the repository (SDD 10.1).
import 'dart:io';

/// The settings for checking Keycloak's access tokens.
class KeycloakSettings {
  const KeycloakSettings({
    required this.issuer,
    required this.audience,
    required this.jwksUrl,
  });

  /// Reads the settings, or returns null when LCM_KEYCLOAK_ISSUER is not set.
  static KeycloakSettings? fromEnvironment([Map<String, String>? environment]) {
    final env = environment ?? Platform.environment;
    final issuer = env['LCM_KEYCLOAK_ISSUER']?.trim();
    if (issuer == null || issuer.isEmpty) return null;
    final audience = env['LCM_KEYCLOAK_AUDIENCE']?.trim();
    final jwksUrl = env['LCM_KEYCLOAK_JWKS_URL']?.trim();
    return KeycloakSettings(
      issuer: issuer,
      audience: (audience == null || audience.isEmpty) ? 'lcm-api' : audience,
      jwksUrl: (jwksUrl == null || jwksUrl.isEmpty)
          ? Uri.parse('$issuer/protocol/openid-connect/certs')
          : Uri.parse(jwksUrl),
    );
  }

  /// The realm's address, exactly as tokens name it in their iss claim.
  final String issuer;

  /// The audience a token must carry to be meant for LCM's API.
  final String audience;

  /// Where the realm publishes its public signing keys.
  final Uri jwksUrl;
}

String? _setting(Map<String, String> env, String name) {
  final value = env[name]?.trim();
  return (value == null || value.isEmpty) ? null : value;
}

/// What the Operations module needs to reach AWS (SDD 6.5). There are no keys here on purpose: on the EC2
/// machine the server uses the machine's own role, whose short-lived credentials AWS hands out by itself.
class CloudSettings {
  const CloudSettings({
    required this.region,
    required this.databaseInstanceId,
    this.photoBucket,
    this.notificationQueueUrl,
    this.notificationDeadLetterUrl,
    this.imageQueueUrl,
    this.imageDeadLetterUrl,
  });

  /// Reads the settings, or returns null when LCM_AWS_REGION or LCM_RDS_INSTANCE_ID is not set. A laptop sets
  /// neither, and the dashboard's AWS cards then say "not configured" instead of failing.
  static CloudSettings? fromEnvironment([Map<String, String>? environment]) {
    final env = environment ?? Platform.environment;
    final region = _setting(env, 'LCM_AWS_REGION');
    final instance = _setting(env, 'LCM_RDS_INSTANCE_ID');
    if (region == null || instance == null) return null;
    return CloudSettings(
      region: region,
      databaseInstanceId: instance,
      photoBucket: _setting(env, 'LCM_PHOTO_BUCKET'),
      notificationQueueUrl: _setting(env, 'LCM_NOTIFICATION_QUEUE_URL'),
      notificationDeadLetterUrl: _setting(env, 'LCM_NOTIFICATION_DLQ_URL'),
      imageQueueUrl: _setting(env, 'LCM_IMAGE_QUEUE_URL'),
      imageDeadLetterUrl: _setting(env, 'LCM_IMAGE_DLQ_URL'),
    );
  }

  /// The AWS region everything of LCM's lives in: us-east-2.
  final String region;

  /// The RDS database server's name in AWS (its "DB identifier"): lcm-prod.
  final String databaseInstanceId;

  /// The photo bucket's name, when the dashboard should show its size.
  final String? photoBucket;

  /// The addresses of the two SQS job queues and their dead-letter queues, for the dashboard's queue figures.
  /// The queues are created with the photos update; until then these are unset and the dashboard says "not set
  /// up" without asking AWS anything.
  final String? notificationQueueUrl;
  final String? notificationDeadLetterUrl;
  final String? imageQueueUrl;
  final String? imageDeadLetterUrl;
}

/// Where the email to the developers about a destructive dashboard action is sent from (SDD 6.5, Amazon SES).
class MailSettings {
  const MailSettings({required this.region, required this.from});

  /// Reads the settings, or returns null when LCM_MAIL_FROM or LCM_AWS_REGION is not set. A laptop sets
  /// neither, and the server then sends no email at all.
  static MailSettings? fromEnvironment([Map<String, String>? environment]) {
    final env = environment ?? Platform.environment;
    final region = _setting(env, 'LCM_AWS_REGION');
    final from = _setting(env, 'LCM_MAIL_FROM');
    if (region == null || from == null) return null;
    return MailSettings(region: region, from: from);
  }

  final String region;

  /// The sender address. SES sends only from an address or domain it has verified: the same no-reply address
  /// Keycloak's mail uses.
  final String from;
}

/// The settings of the developer dashboard's own safety rules.
class OpsSettings {
  const OpsSettings({
    this.startPassphrase,
    this.freshSignInMinutes = 15,
    this.deployedCommit,
    this.siteHost,
  });

  static OpsSettings fromEnvironment([Map<String, String>? environment]) {
    final env = environment ?? Platform.environment;
    return OpsSettings(
      startPassphrase: _setting(env, 'LCM_OPS_START_PASSPHRASE'),
      freshSignInMinutes:
          int.tryParse(_setting(env, 'LCM_OPS_FRESH_SIGN_IN_MINUTES') ?? '') ??
          15,
      deployedCommit: _setting(env, 'LCM_COMMIT'),
      siteHost: _setting(env, 'LCM_SITE_HOST'),
    );
  }

  /// The words that start a stopped database from the public status page. While the database is stopped
  /// nobody can sign in (Keycloak keeps its accounts in the same database server), so starting cannot ask for
  /// a sign-in. Null switches the public start off entirely.
  final String? startPassphrase;

  /// How recent the sign-in must be for the actions that cannot be undone. 0 switches the rule off.
  final int freshSignInMinutes;

  /// The commit this server image was built from, written in by the image build.
  final String? deployedCommit;

  /// The site's address without https://, for reading its certificate's end date: lcmarketplace.com.
  final String? siteHost;
}

/// Where the embedder answers: the container that turns a text into a vector for meaning-based matching
/// (matching/embedder.dart).
class EmbedderSettings {
  const EmbedderSettings({required this.url});

  /// Reads LCM_EMBEDDER_URL, or returns null when it is unset or empty. With no embedder the "Already on
  /// LCM?" check falls back to its strict word rule and no vectors are made.
  static EmbedderSettings? fromEnvironment([Map<String, String>? environment]) {
    final env = environment ?? Platform.environment;
    final url = _setting(env, 'LCM_EMBEDDER_URL');
    if (url == null) return null;
    return EmbedderSettings(
      url: Uri.parse(
        url.endsWith('/') ? url.substring(0, url.length - 1) : url,
      ),
    );
  }

  /// The embedder's address on the private network, without a path: `http://embedder:<its port>`.
  final Uri url;
}

/// How the server signs in to Keycloak's own admin interface, to remove or look up a sign-in (SDD 6.5).
class KeycloakAdminSettings {
  const KeycloakAdminSettings({
    required this.baseUrl,
    required this.realm,
    required this.clientId,
    required this.clientSecret,
    this.appClientId = 'lcm-app',
    this.appRedirectUrl,
  });

  /// Reads the settings, or returns null when any is missing. The dashboard then deletes LCM's own records
  /// and says the sign-in has to be removed by hand.
  static KeycloakAdminSettings? fromEnvironment([
    Map<String, String>? environment,
  ]) {
    final env = environment ?? Platform.environment;
    final baseUrl = _setting(env, 'LCM_KEYCLOAK_ADMIN_URL');
    final clientId = _setting(env, 'LCM_KEYCLOAK_ADMIN_CLIENT_ID');
    final secret = _setting(env, 'LCM_KEYCLOAK_ADMIN_CLIENT_SECRET');
    if (baseUrl == null || clientId == null || secret == null) return null;
    return KeycloakAdminSettings(
      baseUrl: baseUrl.endsWith('/')
          ? baseUrl.substring(0, baseUrl.length - 1)
          : baseUrl,
      realm: _setting(env, 'LCM_KEYCLOAK_REALM') ?? 'lcm',
      clientId: clientId,
      clientSecret: secret,
      appClientId: _setting(env, 'LCM_AUTH_CLIENT_ID') ?? 'lcm-app',
      appRedirectUrl: switch (_setting(env, 'LCM_SITE_HOST')) {
        null => null,
        final host => 'https://$host/',
      },
    );
  }

  /// Keycloak's address on the private network, up to and including its path prefix:
  /// http://keycloak:8180/auth
  final String baseUrl;
  final String realm;

  /// The name and password of the Keycloak client the server signs in as. It is not a person's login.
  final String clientId;
  final String clientSecret;

  /// The name Keycloak knows the app by (the same LCM_AUTH_CLIENT_ID the app is built with). A staff
  /// invitation's emailed link names it, so the link can end on LCM.
  final String appClientId;

  /// Where a staff member lands after setting their password: the site's own address, made from
  /// LCM_SITE_HOST. Null leaves them on Keycloak's "your account was updated" page.
  final String? appRedirectUrl;
}
