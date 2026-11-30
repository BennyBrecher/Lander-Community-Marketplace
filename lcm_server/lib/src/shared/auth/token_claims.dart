// What LCM reads out of a Keycloak access token once its signature and claims have been checked.

/// The claims of one verified access token.
class TokenClaims {
  const TokenClaims({
    required this.subject,
    required this.email,
    required this.emailVerified,
    required this.preferredUsername,
    required this.sessionId,
  });

  /// Keycloak's stable user ID (the sub claim); student.keycloak_user_id holds the same value.
  final String subject;

  /// The email on the Keycloak account, lowercased; null if the token carries none.
  final String? email;

  /// True once the student clicked the link in Keycloak's verification email.
  final bool emailVerified;

  /// The username entered on Keycloak's sign-up page.
  final String? preferredUsername;

  /// Keycloak's ID for this sign-in session, when the token carries one.
  final String? sessionId;
}
