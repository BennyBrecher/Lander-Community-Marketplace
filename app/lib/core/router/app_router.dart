// The route table: which page each address shows, the three-tab shell, and the sign-in gate. The ONE routing file.
//
// Words used here:
// - go_router: the Flutter team's navigation package. A "route" pairs an address (like /home) with a page.
// - StatefulShellRoute: a route that draws a shared frame (our shell) around several "branches" (the tabs) and
//   remembers where you were in each one.
// - redirect: a function go_router runs before every navigation; returning an address sends you there instead.
// - page transition: how a new page arrives. Tabs cross-fade; Account and Settings slide in from the right.
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/presentation/account_screen.dart';
import '../../features/auth/data/session.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/businesses/presentation/services_screen.dart';
import '../../features/listings/data/listings_providers.dart';
import '../../features/listings/presentation/home_screen.dart';
import '../../features/listings/presentation/listing_detail_screen.dart';
import '../../features/listings/presentation/listing_row_screen.dart';
import '../../features/listings/presentation/post_listing_screen.dart';
import '../../features/saved/presentation/saved_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../glass/glass_lab.dart';
import '../theme/app_tokens.dart';
import '../widgets/account_avatar.dart';
import 'app_shell.dart';
import 'route_paths.dart';
import 'tab_transition.dart';

/// A page that slides in from the right and can be swiped back from the left edge, the way an iPhone page does.
Page<void> _slideIn(GoRouterState state, Widget child) => CupertinoPage<void>(key: state.pageKey, child: child);

/// A page that fades in and then STAYS PUT when another page slides over it. Used for the sign-in gate and for
/// the shell (the frame around the tabs).
///
/// Why not go_router's ready-made fading page: when an iPhone-style page is pushed over an ordinary page, Flutter
/// re-wraps the page underneath so that it can slide aside. Re-wrapping rebuilds everything on that page in one
/// go, and version 1.8.0 of the glass package fails when its glass is rebuilt that way (it measures a position
/// before the new wrapper has been laid out; seen in the simulator on 2026-09-29, see docs/build-log.md).
/// `canTransitionTo => false` says "leave this page alone when something is pushed over it", so it is never
/// re-wrapped. Pages pushed over each other later are all iPhone-style pages, which are not re-wrapped either.
class StillPage extends Page<void> {
  const StillPage({required this.child, super.key, super.name, super.arguments, super.restorationId});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _StillRoute(this);
}

class _StillRoute extends PageRoute<void> {
  _StillRoute(StillPage page) : super(settings: page);

  // Flutter swaps in a new StillPage whenever the router rebuilds, so the child is always read fresh.
  StillPage get _page => settings as StillPage;

  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) => false;

  @override
  Duration get transitionDuration => AppMotion.move;

  @override
  bool get maintainState => true; // keep the page alive while another page covers it

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      _page.child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      FadeTransition(opacity: CurvedAnimation(parent: animation, curve: AppMotion.moveCurve), child: child);
}

Page<void> _fadeIn(GoRouterState state, Widget child) => StillPage(key: state.pageKey, child: child);

/// The app's single router. Only this file (and main/app wiring) may import every feature's screens; a feature
/// must never import this file, or it would reach every other feature through it (data_boundary_test checks that).
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((Ref ref) {
  // go_router cannot watch Riverpod directly, so a ValueNotifier (a value that tells listeners when it changes)
  // mirrors "is someone signed in?". refreshListenable re-runs the redirect whenever it changes.
  final ValueNotifier<bool> signedIn = ValueNotifier<bool>(ref.read(sessionProvider) != null);
  ref.listen<String?>(sessionProvider, (String? _, String? email) => signedIn.value = email != null);

  final GoRouter router = GoRouter(
    initialLocation: RoutePaths.home,
    refreshListenable: signedIn,
    redirect: (_, GoRouterState state) {
      final bool atGate = state.matchedLocation == RoutePaths.signIn;
      if (!signedIn.value) return atGate ? null : RoutePaths.signIn; // not signed in: always the gate
      if (atGate) return RoutePaths.home; // signed in: never the gate
      return null; // otherwise go where you asked
    },
    routes: <RouteBase>[
      GoRoute(path: RoutePaths.signIn, pageBuilder: (_, GoRouterState s) => _fadeIn(s, const SignInScreen())),
      StatefulShellRoute(
        pageBuilder: (_, GoRouterState state, StatefulNavigationShell shell) => _fadeIn(
          state,
          // Consumer lets this one spot watch who is signed in, so the account disc shows the student's initials
          // (from their NAME: Yoni Adler is "YA", whatever their email says) and the shell itself never imports
          // a feature.
          Consumer(
            builder: (_, WidgetRef ref, _) => AppShell(
              navigationShell: shell,
              accountInitials: initialsFromName(ref.watch(currentStudentProvider).name),
            ),
          ),
        ),
        // go_router hands over one page stack per tab; TabSwitcher shows one and cross-fades on a change.
        navigatorContainerBuilder: (_, StatefulNavigationShell shell, List<Widget> children) =>
            TabSwitcher(currentIndex: shell.currentIndex, children: children),
        // Branch order = tab order in app_shell.dart: Services, Home, Saved.
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: RoutePaths.services, builder: (_, _) => const ServicesScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: RoutePaths.home, builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: RoutePaths.saved, builder: (_, _) => const SavedScreen()),
            ],
          ),
        ],
      ),
      // Top-level routes sit in the root navigator, so `context.push` shows them OVER the shell and its tab bar.
      GoRoute(path: RoutePaths.account, pageBuilder: (_, GoRouterState s) => _slideIn(s, const AccountScreen())),
      GoRoute(path: RoutePaths.settings, pageBuilder: (_, GoRouterState s) => _slideIn(s, const SettingsScreen())),
      // A listing's own page. `:id` in the address is filled in by go_router; what follows a "?" arrives
      // in `uri.queryParameters` (which card was tapped, and which paper its picture used).
      GoRoute(
        path: RoutePaths.listingPattern,
        pageBuilder: (_, GoRouterState s) => _slideIn(
          s,
          ListingDetailScreen(
            listingId: s.pathParameters['id']!,
            source: s.uri.queryParameters['from'],
            stockIndex: int.tryParse(s.uri.queryParameters['stock'] ?? ''),
          ),
        ),
      ),
      GoRoute(
        path: RoutePaths.listingRowPattern,
        pageBuilder: (_, GoRouterState s) => _slideIn(s, ListingRowScreen(rowId: s.pathParameters['rowId']!)),
      ),
      // The post form; "?edit=<id>" opens it filled in with that listing.
      GoRoute(
        path: RoutePaths.postListing,
        pageBuilder: (_, GoRouterState s) =>
            _slideIn(s, PostListingScreen(editingId: s.uri.queryParameters['edit'])),
      ),
      // kDebugMode is true only in a build made for developing, so the glass lab never ships to a student.
      if (kDebugMode)
        GoRoute(path: RoutePaths.debugGlass, pageBuilder: (_, GoRouterState s) => _slideIn(s, const GlassLab())),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    signedIn.dispose();
  });
  return router;
});
