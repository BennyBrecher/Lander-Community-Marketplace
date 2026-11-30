// Which back end this build talks to, chosen when the app is BUILT, never while it runs.
//
// Two builds come out of the same code:
// - the DEMO build (the default): no server at all. Accounts, listings and chats are the stand-ins under core/demo
//   and each feature's data folder, kept on the phone. Every test runs this build.
// - the SERVER build: sign-in goes through Keycloak (LCM's sign-in server) and data comes from Serverpod (LCM's own
//   server program) through the generated lcm_client package.
//
// A build picks the server by passing four values on the command line, each with `--dart-define=NAME=value`:
//   LCM_BACKEND=server
//   LCM_API_URL=https://api.lcmarketplace.com/              (where Serverpod answers)
//   LCM_AUTH_ISSUER=https://lcmarketplace.com/auth/realms/lcm   (Keycloak's address for LCM's realm)
//   LCM_AUTH_CLIENT_ID=lcm-app                              (the name Keycloak knows this app by)
// `String.fromEnvironment` reads such a value at build time, so each of these is a compile-time constant: the
// compiler removes the code of the build that was not chosen.
//
// No address is written here as a default on purpose. LCM's local ports live in project-config.json, and a script
// that starts a local server build reads them from there and passes them in (AGENTS.md rule 1).

/// "demo" or "server".
const String backendName = String.fromEnvironment('LCM_BACKEND', defaultValue: 'demo');

/// True in the server build: real sign-in, real data.
const bool usesServer = backendName == 'server';

/// Where Serverpod answers, ending in a slash. Empty in the demo build.
const String apiUrl = String.fromEnvironment('LCM_API_URL');

/// Keycloak's address for LCM's realm (the "issuer": the address every sign-in token names as its maker).
const String authIssuer = String.fromEnvironment('LCM_AUTH_ISSUER');

/// The name Keycloak knows this app by (its "client id").
const String authClientId = String.fromEnvironment('LCM_AUTH_CLIENT_ID', defaultValue: 'lcm-app');

/// What is wrong with how a server build was made, as one plain sentence, or null when nothing is. The sign-in
/// screen shows it, so a build made without its addresses says so instead of failing silently.
String? get backendSetupProblem {
  if (!usesServer) return null;
  if (apiUrl.isEmpty) return 'This build was made without LCM_API_URL, so it does not know where the server is.';
  if (authIssuer.isEmpty) return 'This build was made without LCM_AUTH_ISSUER, so it does not know where to sign in.';
  return null;
}
