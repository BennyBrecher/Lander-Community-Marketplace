// What the SERVER build plugs in when the app starts: the real sign-in gateway and the four real services that
// talk to Serverpod. main.dart adds these to the app's providers only when the build was made for the server
// (core/backend/backend.dart); the demo build never runs this file's function.
//
// Each feature declares WHAT it needs as a small interface (ProfileService, ListingsApi, ChatApi, AdminApi), next
// to the code that uses it, and this is the one place that says WHICH class fills each one in. A test hands in
// fakes the same way, which is how the rules are checked without a server.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'core/backend/api_client.dart';
import 'core/backend/backend.dart';
import 'core/backend/oidc_sign_in_gateway.dart';
import 'core/backend/sign_in_gateway.dart';
import 'features/admin/data/admin_providers.dart';
import 'features/admin/data/serverpod_admin_api.dart';
import 'features/auth/data/server_session.dart';
import 'features/auth/data/serverpod_profile_service.dart';
import 'features/listings/data/server_clock.dart';
import 'features/listings/data/server_listings.dart';
import 'features/listings/data/serverpod_listings_api.dart';
import 'features/messages/data/server_chat.dart';
import 'features/messages/data/serverpod_chat_api.dart';

List<Override> serverBuildOverrides() {
  final SignInGateway gateway = OidcSignInGateway(
    issuer: Uri.parse(authIssuer),
    clientId: authClientId,
    redirectPage: OidcSignInGateway.redirectPageHere(),
  );
  return <Override>[
    signInGatewayProvider.overrideWithValue(gateway),
    profileServiceProvider.overrideWith((Ref ref) => ServerpodProfileService(ref.watch(apiClientProvider))),
    listingsApiProvider.overrideWith((Ref ref) => ServerpodListingsApi(
          ref.watch(apiClientProvider),
          ref.read(serverClockProvider.notifier).note,
        )),
    chatApiProvider.overrideWith((Ref ref) => ServerpodChatApi(ref.watch(apiClientProvider))),
    // The staff and developer dashboards and the public status page.
    adminApiProvider.overrideWith((Ref ref) => ServerpodAdminApi(ref.watch(apiClientProvider))),
  ];
}
