// Which [MyBusinessApi] the running app uses, and the one answer the business dashboard and Account's row share.
//
// - The DEMO build uses the stand-in that reads the demo's own stores (demo_my_business.dart).
// - The SERVER build uses the real one (serverpod_my_business.dart), given the app's one Serverpod client.
// The provider picks between them by the build, the way the messages and the businesses repository do. (The staff
// dashboards' real service is handed in from main.dart instead; a businesses file cannot be named there, because
// that file already names the listings', and only the router may reach both worlds: AGENTS.md rule 7.) A test hands
// in a fake by overriding the provider, the same way as for every other service.
//
// Words used here: a "provider" is one of Riverpod's shared values; a "Notifier" is a value plus the methods allowed
// to change it.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/backend/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../auth/data/ratings.dart';
import '../../auth/data/session.dart';
import '../../messages/data/conversation.dart';
import '../../messages/data/messages_repository.dart';
import '../../notifications/data/app_notification.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/data/server_notifications.dart';
import 'business.dart';
import 'businesses_providers.dart';
import 'demo_my_business.dart';
import 'demo_service_ratings.dart';
import 'my_business.dart';
import 'serverpod_my_business.dart';

/// The app's one [MyBusinessApi].
final Provider<MyBusinessApi> myBusinessApiProvider = Provider<MyBusinessApi>(
  (Ref ref) => usesServer ? ServerpodMyBusinessApi(ref.watch(apiClientProvider).business) : DemoMyBusinessApi(ref),
);

/// The signed-in student's business dashboard, as last answered. Null while the first answer is on its way, and
/// while nobody (or an admin) is signed in.
///
/// The dashboard and Account's "Business dashboard" row both watch it. A different student signing in starts it
/// from nothing. In the demo build the answer is made from the demo's own stores, so it is asked for again whenever
/// one of them changes (a service created, approved or deleted; a message; a bookmark; the clock jumping ahead): the
/// last answer stays on screen until the new one arrives.
class MyBusinessNotifier extends Notifier<MyBusinessAnswer?> {
  /// Raised each time this is built afresh (another student signed in, or nobody): an answer asked for before that
  /// belongs to the student who asked, and is dropped. (A Notifier stays "mounted" when it is built again, so that
  /// alone does not tell.)
  int _round = 0;

  @override
  MyBusinessAnswer? build() {
    _round += 1;
    final String? student = ref.watch(signedInStudentIdProvider);
    if (student == null) return null;
    if (!usesServer) {
      void again() => unawaited(load());
      ref.listen<List<Business>>(allBusinessesProvider, (_, _) => again());
      ref.listen<List<Conversation>>(messagesStoreProvider, (_, _) => again());
      ref.listen<List<AppNotification>>(notificationsStoreProvider, (_, _) => again());
      ref.listen<List<Rating>>(ratingsStoreProvider, (_, _) => again());
      ref.listen<List<DemoServiceRating>>(demoServiceRatingsProvider, (_, _) => again());
      ref.listen<Duration>(demoClockOffsetProvider, (_, _) => again());
    } else {
      // A notice about a service arrived (staff reviewed it, a student rated it): the server's answer about the
      // student's own services may have changed, so it is asked for again, with no reload.
      ref.listen<int>(serviceNoticeNewsProvider, (_, _) => unawaited(load()));
    }
    // Asking talks to the server, which a provider may not wait for while it is being built: so just after.
    unawaited(Future<void>.microtask(load));
    return null;
  }

  /// Asks again. The last answer stays on screen until the new one arrives.
  Future<void> load() async {
    if (!ref.mounted) return;
    final int asked = _round;
    final MyBusinessAnswer answer = await ref.read(myBusinessApiProvider).load();
    if (ref.mounted && asked == _round) state = answer;
  }

  /// Takes the student's own service off the Service Hub, then reads the dashboard again. Null when it worked.
  Future<MyBusinessProblem?> delist(String serviceId) async {
    final MyBusinessProblem? problem = await ref.read(myBusinessApiProvider).delist(serviceId);
    if (problem == null) await load();
    return problem;
  }
}

final NotifierProvider<MyBusinessNotifier, MyBusinessAnswer?> myBusinessProvider =
    NotifierProvider<MyBusinessNotifier, MyBusinessAnswer?>(MyBusinessNotifier.new);

/// Asks for the student's business dashboard again each time a page that shows their own services OPENS: Account
/// and the business dashboard watch this, so it lives while the page is open and is made afresh on the next opening.
/// In the server build that is how staff's approval reaches the owner's list without a reload (the service's own page
/// already asks the server each time it opens). The practice copy's answer follows its stores by itself.
final Provider<void> myBusinessOpeningProvider = Provider.autoDispose<void>((Ref ref) {
  if (!usesServer) return;
  unawaited(
    Future<void>.microtask(() {
      if (ref.mounted) unawaited(ref.read(myBusinessProvider.notifier).load());
    }),
  );
});
