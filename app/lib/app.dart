// The root widget: hands the router and the theme to Flutter's MaterialApp. Everything visible starts here.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/backend/backend.dart';
import 'core/glass/glass.dart';
import 'core/router/app_router.dart';
import 'core/router/route_paths.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/browser_edges.dart';
import 'core/widgets/maintenance_notice.dart';
import 'features/admin/data/admin_api.dart';
import 'features/admin/data/admin_models.dart';
import 'features/admin/data/admin_providers.dart';
import 'features/auth/data/account.dart';
import 'features/auth/data/session.dart';
import 'features/bounties/data/practice_expiry.dart';
import 'features/listings/data/practice_auctions.dart';
import 'features/notifications/data/server_notification_switches.dart';
import 'features/notifications/presentation/notification_banner.dart';
import 'core/router/open_route.dart';

/// The maintenance notice's question to the public status call (features/admin, AdminApi.systemStatus): can LCM
/// be reached, and is it paused?
///
/// - The server ANSWERS and says it cannot reach its database: paused. The notice says "paused for maintenance".
/// - Server build, and the call itself could not be made (it is refused with no answer): unreachable. The phone may
///   simply be offline, so the notice says "Can't reach LCM" and to check the connection, not "maintenance".
/// - Demo build: paused while the practice dashboard's made-up database is not answering (stopping, stopped,
///   starting). A refusal there is the demo's own pretend connection (Settings, Demo controls), which has its own
///   sentences, so it is neither.
Future<LcmReach> lcmReach(AdminApi api) async => switch (await api.systemStatus()) {
      AdminGot<SystemStatus>(:final SystemStatus value) =>
        value.apiOk && value.databaseOk ? LcmReach.fine : LcmReach.paused,
      AdminRefused<SystemStatus>() => usesServer ? LcmReach.unreachable : LcmReach.fine,
    };

class LcmApp extends ConsumerWidget {
  const LcmApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(appRouterProvider);
    final bool signedIn = ref.watch(currentAccountProvider.select((Account? a) => a != null));
    // The practice copy plays the server's part at an auction's end. Listened to here so that it runs from the app's
    // start to its end, whatever page shows.
    if (!usesServer) ref.listen(practiceAuctionsProvider, (_, _) {});
    // And its part at a Looking For post's end: the warning three days before.
    if (!usesServer) ref.listen(practiceExpiryProvider, (_, _) {});
    // The server build keeps the Settings switches on the server. Listened to here so that each sign-in brings this
    // browser's copy in step with it, whatever page shows.
    if (usesServer) ref.listen(serverSwitchesProvider, (_, _) {});
    return MaterialApp.router(
      // The browser tab's words until the first page is up; from then on they name the page ([BrowserTabTitle]).
      title: 'LCM',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // Light only in the first build (spec 2.7), whatever the iPhone is set to.
      themeMode: ThemeMode.light,
      routerConfig: router,
      // `builder` wraps every page of the app. Two wrappers from spec 3.1, since slice 4 the notification banner
      // (spec 4.14), which has to sit above every page, so it is put around the router here and told how to open a
      // page, since 2026-12-13 the maintenance notice across the top (core/widgets/maintenance_notice.dart), and
      // since 2026-12-15 the browser tab's words, which name the page in front ("Home · LCM"; app_router.dart).
      builder: (BuildContext context, Widget? page) => GlassAccessibilityScope(
        // The package has its own fallback for "Reduce Transparency", but it stays partly see-through (its tint
        // stops at 80 %). Passing false switches that path off; LCM's own solid mode (core/glass/glass_mode.dart)
        // handles the setting instead, and it is fully opaque.
        reduceTransparency: false,
        // In an iPhone's or iPad's browser: gives the strips above and below the page the colours of the page in front.
        child: BrowserEdgesWatcher(
          // Text needs a Material ancestor to get its default style. This one is invisible: it paints nothing.
          child: Material(
            type: MaterialType.transparency,
            child: BrowserTabTitle(
              router: router,
              child: MaintenanceNoticeHost(
                watching: signedIn,
                check: () => lcmReach(ref.read(adminApiProvider)),
                onOpenStatus: () => unawaited(router.push(RoutePaths.status)),
                // The demo build never has a failed request to start from: it asks at sign-in, and again whenever the
                // practice dashboard stops or starts its made-up database.
                checkOnStart: !usesServer,
                changes: usesServer ? null : ref.read(demoAdminApiProvider).databaseMoves,
                child: NotificationBannerHost(
                  // A tab's own address is gone to, never pushed (core/router/open_route.dart).
                  onOpen: (String route) => openRoute(router, route),
                  pageInFront: () => addressInFront(router.routerDelegate.currentConfiguration).path,
                  pageChanges: router.routerDelegate,
                  child: page ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
