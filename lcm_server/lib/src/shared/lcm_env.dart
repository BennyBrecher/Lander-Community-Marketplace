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
