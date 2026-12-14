// Serverpod's sign-in hook for LCM. Serverpod hands every call's token to handle; it answers who the caller is,
// or null for "not signed in". Keycloak alone holds passwords and sessions (SDD decision D6).
import 'package:serverpod/serverpod.dart';

import 'keycloak_token_verifier.dart';
import 'token_claims.dart';

abstract final class KeycloakAuth {
  /// The verifier in use. server.dart installs it at start; while it is null every token is refused.
  static KeycloakTokenVerifier? verifier;

  /// The verified claims of the token each live request arrived with. An Expando attaches a value to an
  /// object without changing its class, and forgets the value when the object is gone.
  static final Expando<TokenClaims> _claimsBySession = Expando('lcm-claims');

  /// Serverpod's AuthenticationHandler. The user identifier it returns is Keycloak's user ID, which the
  /// Accounts module matches to student.keycloak_user_id. Identity comes from the token and nothing else.
  static Future<AuthenticationInfo?> handle(
    Session session,
    String token,
  ) async {
    final claims = await verifier?.verify(token);
    if (claims == null) return null;
    _claimsBySession[session] = claims;
    return AuthenticationInfo(
      claims.subject,
      // Keycloak's realm roles travel as Serverpod scopes, so a rule can ask "does this sign-in carry
      // lcm-developer?" without reading the token again.
      {for (final role in claims.realmRoles) Scope(role)},
      authId: claims.sessionId ?? claims.subject,
    );
  }

  /// The claims of the token this request came with, or null if it came with none.
  static TokenClaims? claimsOf(Session session) => _claimsBySession[session];
}
