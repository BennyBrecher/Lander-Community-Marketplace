// The route table: which page each address shows, the five-tab shell, the login screen and the create-an-account
// wizard, the service pages and the admin dashboard. The ONE routing file.
//
// It is also the ONE file allowed to reach both kinds of data, listings and businesses (AGENTS.md rule 7). A page
// that shows both (Bookmarks, Account, the admin dashboard, Home's search results, the Looking For suggestions) is a
// FRAME that imports neither; this file builds each frame and hands it its two halves, one from each world.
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
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:go_router/go_router.dart';

import '../../features/account/presentation/account_screen.dart';
import '../../features/account/presentation/ratings_about_me_screen.dart';
import '../../features/admin/data/admin_models.dart';
import '../../features/admin/data/admin_providers.dart';
import '../../features/admin/data/category_port.dart';
import '../../features/admin/data/ratings_port.dart';
import '../../features/admin/presentation/admin_screen.dart';
import '../../features/admin/presentation/browsing_banner.dart';
import '../../features/admin/presentation/dashboard_entry.dart';
import '../../features/admin/presentation/dashboard_screen.dart';
import '../../features/admin/presentation/status_screen.dart';
import '../../features/auth/data/account.dart';
import '../../features/auth/data/accounts_repository.dart';
import '../../features/auth/data/people.dart';
import '../../features/auth/data/ratings.dart';
import '../../features/auth/data/server_session.dart';
import '../../features/auth/data/tenants.dart';
import '../../features/auth/data/session.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/onboarding/account_step.dart';
import '../../features/auth/presentation/onboarding/college_step.dart';
import '../../features/auth/presentation/onboarding/email_step.dart';
import '../../features/auth/presentation/onboarding/major_step.dart';
import '../../features/auth/presentation/onboarding/onboarding_draft.dart';
import '../../features/auth/presentation/onboarding/photo_step.dart';
import '../../features/auth/presentation/onboarding/server_steps.dart';
import '../../features/bookmarks/presentation/bookmarks_screen.dart';
import '../../features/bounties/presentation/bounty_board_screen.dart';
import '../../features/bounties/presentation/bounty_detail.dart';
import '../../features/bounties/presentation/my_bounties_section.dart';
import '../../features/bounties/presentation/post_bounty_screen.dart';
import '../../features/bounties/presentation/settle_bounty_screen.dart';
import '../../features/businesses/data/business.dart';
import '../../features/businesses/data/businesses_providers.dart';
import '../../features/businesses/data/demo_service_ratings.dart';
import '../../features/businesses/data/service_ratings_providers.dart';
import '../../features/businesses/data/service_suggestions.dart';
import '../../features/businesses/presentation/bookmarked_services_tab.dart';
import '../../features/businesses/presentation/business_dashboard_screen.dart';
import '../../features/businesses/presentation/business_flyer.dart';
import '../../features/businesses/presentation/my_services_section.dart';
import '../../features/businesses/presentation/service_form_screen.dart';
import '../../features/businesses/presentation/service_review_queue.dart';
import '../../features/businesses/presentation/service_search_results.dart';
import '../../features/businesses/presentation/services_screen.dart';
import '../../features/listings/data/category_catalog.dart';
import '../../features/listings/data/demo_category_store.dart';
import '../../features/listings/data/listing_suggestions.dart';
import '../../features/listings/data/listings_providers.dart';
import '../../features/listings/presentation/admin_listings_section.dart';
import '../../features/listings/presentation/bookmarked_items_tab.dart';
import '../../features/listings/presentation/home_screen.dart';
import '../../features/listings/presentation/listing_detail_screen.dart';
import '../../features/listings/presentation/listing_row_screen.dart';
import '../../features/listings/presentation/my_items_section.dart';
import '../../features/listings/presentation/post_listing_screen.dart';
import '../../features/messages/data/messages_repository.dart';
import '../../features/messages/presentation/chats_screen.dart';
import '../../features/messages/presentation/conversation_screen.dart';
import '../../features/notifications/data/notifications_repository.dart';
import '../../features/notifications/data/rating_notifications.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../backend/backend.dart';
import '../demo/demo_clock.dart';
import '../glass/glass_lab.dart';
import '../theme/app_tokens.dart';
import '../widgets/account_avatar.dart';
import '../widgets/not_connected.dart';
import 'app_shell.dart';
import 'route_paths.dart';
import 'server_gate.dart';
import 'tab_transition.dart';

/// A page that slides in from the right and can be swiped back from the left edge, the way an iPhone page does.
Page<void> _slideIn(GoRouterState state, Widget child) => CupertinoPage<void>(key: state.pageKey, child: child);

/// A page that fades in and then STAYS PUT when another page slides over it. Used for the login screen and for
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

/// The page for the wizard step [name] (an address that names no step was already sent to the first one). The
/// server build's wizard has its own first, third and fourth screens (SDD 7.4; onboarding/server_steps.dart).
Widget _onboardingStep(String? name) => switch (OnboardingStep.byName(name ?? '')) {
      OnboardingStep.email => const EmailStep(),
      OnboardingStep.account => const AccountStep(),
      OnboardingStep.major => const MajorStep(),
      OnboardingStep.photo => usesServer ? const ProfilePictureStep() : const PhotoStep(),
      OnboardingStep.alerts => const AlertsStep(),
      OnboardingStep.college || null => usesServer ? const CollegeConfirmStep() : const CollegeStep(),
    };

/// The app's single router. Only this file (and main/app wiring) may import every feature's screens; a feature
/// must never import this file, or it would reach every other feature through it (data_boundary_test checks that).
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((Ref ref) {
  // go_router cannot watch Riverpod directly, so a ValueNotifier (a value that tells listeners when it changes)
  // mirrors "who is signed in, as what kind of user?": null when nobody is. refreshListenable re-runs the redirect
  // whenever it changes.
  final ValueNotifier<AccountRole?> signedInAs = ValueNotifier<AccountRole?>(ref.read(currentAccountProvider)?.role);
  ref.listen<Account?>(currentAccountProvider, (Account? _, Account? account) => signedInAs.value = account?.role);

  // The server build has more to know than "who": whether LCM is still finding out, whether the student has
  // finished the wizard, whether they were refused (features/auth/data/server_session.dart). The same kind of
  // mirror, so the redirect runs again whenever the sign-in moves on a step. The demo build never reads it.
  final ValueNotifier<SignInStep> signInStep =
      ValueNotifier<SignInStep>(usesServer ? ref.read(serverSessionProvider).step : SignInStep.signedOut);
  if (usesServer) {
    ref.listen<SignInStep>(
      serverSessionProvider.select((ServerSessionState s) => s.step),
      (SignInStep? _, SignInStep step) => signInStep.value = step,
    );
  }
  // The page a student asked for before they were signed in (a shared link to a listing, say). Once they are in,
  // they are taken there instead of Home.
  String? wanted;

  // Bookmarks and recent searches became each student's own in slice 5 (SRS 3.3, "the user's archive collection").
  // Reading the lists here, as the app opens, hands the phone-wide lists an earlier build kept to the student who is
  // signed in right now, before anyone else can sign in on this phone. (With nobody signed in, the first student to
  // sign in gets them.) This file may reach both worlds, so it does it for both.
  ref.read(savedListingIdsProvider);
  ref.read(recentSearchesProvider);
  if (!usesServer) ref.read(bookmarkedBusinessIdsProvider);

  // The practice dashboard's Categories page changes the demo build's own category list, which the listings world
  // keeps (Home's chips, the filters and the post form read it there). The dashboard may not reach that world, so
  // this file hands its stand-in the way in. The server build has no such list: its categories are the server's.
  if (!usesServer) ref.read(demoAdminApiProvider).categoryPort = DemoCategoryDesk(ref.read);

  // The same for the demo build's ratings: a service's are kept in the businesses world, a person's with the accounts
  // (features/admin/data/ratings_port.dart). Reading the services' store here also starts its watch for the asks to
  // rate a service (rule 9), from the moment the app opens.
  if (!usesServer) {
    ref.read(demoAdminApiProvider).ratingsPort = DemoRatingsDesk(ref.read);
    ref.read(demoServiceRatingsProvider);
  }

  final GoRouter router = GoRouter(
    initialLocation: RoutePaths.home,
    refreshListenable: Listenable.merge(<Listenable>[signedInAs, signInStep]),
    redirect: (_, GoRouterState state) {
      final String at = state.matchedLocation;
      if (usesServer) {
        final SignInStep step = signInStep.value;
        final String? to = serverRedirect(
          step: step,
          at: at,
          resume: RoutePaths.onboarding(ref.read(onboardingDraftProvider.notifier).resumeStep().name),
          wanted: wanted,
        );
        if (step != SignInStep.ready && to == RoutePaths.login) {
          // Sent to the sign-in screen from a real page: remember the page for afterwards.
          wanted = state.uri.toString();
        }
        // The remembered page is deliberately NOT forgotten once the student is in. When sign-in finishes, two
        // things change in the same instant (who is signed in, and the step) and each re-runs this rule. The
        // second run can still be standing on the sign-in screen, because the move to the remembered page has
        // not landed yet; if the first run had forgotten the page, the second would send the student Home. That
        // is what made every reload land on Home (browser runs of 2026-11-30; test_server/reload_test.dart).
        // Keeping it is safe: it is only ever read on the sign-in screen or in the wizard, and it is replaced
        // the next time the student is sent to sign in.
        return to;
      }
      // "Is LCM up?" opens for everyone, signed in or not (features/admin/presentation/status_screen.dart).
      if (at == RoutePaths.status) return null;
      // The login screen and every step of the wizard are open to someone who is signed out.
      final bool outside = at == RoutePaths.login || at.startsWith(RoutePaths.onboardingPrefix);
      final AccountRole? role = signedInAs.value;
      if (role == null) return outside ? null : RoutePaths.login; // not signed in: login (or the wizard)
      // The developer and staff dashboards, opened from the admin page. Each asks what the account may open, so
      // college staff who ask for the developer one are told it is not theirs.
      final bool dashboard = at == RoutePaths.dev || at == RoutePaths.staff;
      if (role.isAdmin) {
        // An admin's app is the dashboard (SRS 2.3 C), plus Settings and a service's flyer (a preview from the
        // review queue). Everything else, the student app included, sends them back to the dashboard.
        final bool flyer = at.startsWith('/service/') && at != RoutePaths.newService && !at.endsWith('/edit');
        return at == RoutePaths.admin || at == RoutePaths.settings || flyer || dashboard ? null : RoutePaths.admin;
      }
      // A student never reaches the dashboard (SRS 5.2), the login screen or the wizard: Home instead.
      if (outside || at == RoutePaths.admin || dashboard) return RoutePaths.home;
      return null; // otherwise go where you asked
    },
    routes: <RouteBase>[
      // The bare address ("/", a browser's "/#/"): no page of its own. The sign-in rules above run first (signed out:
      // the sign-in screen; an admin: their dashboard), and everyone else lands on Home, as the app's start does.
      GoRoute(path: RoutePaths.root, redirect: (_, _) => RoutePaths.home),
      GoRoute(path: RoutePaths.login, pageBuilder: (_, GoRouterState s) => _fadeIn(s, const LoginScreen())),
      // One wizard step per address. A step that is not reached in order (its address typed by hand, or a step
      // before it still unanswered) sends the student back to the first unanswered step.
      GoRoute(
        path: RoutePaths.onboardingPattern,
        redirect: (_, GoRouterState s) {
          final OnboardingStep? step = OnboardingStep.byName(s.pathParameters['step'] ?? '');
          if (step == null) return RoutePaths.onboarding(OnboardingStep.inOrder.first.name);
          final OnboardingStep? unfinished = ref.read(onboardingDraftProvider.notifier).unfinishedBefore(step);
          if (unfinished != null) return RoutePaths.onboarding(unfinished.name);
          // Server build: note the screen reached, so the next sign-in comes back to it (SDD 7.4).
          if (usesServer) ref.read(onboardingDraftProvider.notifier).reached(step);
          return null;
        },
        pageBuilder: (_, GoRouterState s) => _slideIn(s, _onboardingStep(s.pathParameters['step'])),
      ),
      StatefulShellRoute(
        pageBuilder: (_, GoRouterState state, StatefulNavigationShell shell) => _fadeIn(
          state,
          // Consumer lets this one spot watch who is signed in, so the account disc shows the student's picture
          // or initials (from their NAME, or their username when the wizard asked no name) and the shell itself
          // never imports a feature. Since slice 4 it also hands the shell the two counts: unread messages for the
          // Chats tab, new notifications for the bell.
          Consumer(
            builder: (_, WidgetRef ref, _) {
              final Account? account = ref.watch(currentAccountProvider);
              return AppShell(
                navigationShell: shell,
                accountInitials: initialsFromName(account?.displayName ?? ''),
                accountPhoto: account?.photo,
                chatsBadge: ref.watch(chatsTabCountProvider),
                notificationsBadge: ref.watch(unreadNotificationCountProvider),
              );
            },
          ),
        ),
        // go_router hands over one page stack per tab; TabSwitcher shows one and cross-fades on a change.
        navigatorContainerBuilder: (_, StatefulNavigationShell shell, List<Widget> children) =>
            TabSwitcher(currentIndex: shell.currentIndex, children: children),
        // Branch order = tab order in app_shell.dart: Services, Bounties, Home, Chats, Bookmarks.
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: RoutePaths.services,
                builder: (_, _) => usesServer
                    ? const NotConnectedBoard(
                        key: Key('services-not-connected'),
                        board: 'THE SERVICES BOARD',
                        what: 'student services',
                      )
                    : const ServicesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: RoutePaths.bounties,
                builder: (_, _) => usesServer
                    ? const NotConnectedBoard(
                        key: Key('bounties-not-connected'),
                        board: 'THE BOUNTY BOARD',
                        what: 'Looking For requests',
                      )
                    : const BountyBoardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              // Home's search results show matching services too; this hands Home the function that finds them.
              // (Not in the server build: services are not connected there, and these would be the demo's.)
              // The server build also hands Home the banner a developer sees while browsing another college.
              GoRoute(
                path: RoutePaths.home,
                builder: (_, _) => const HomeScreen(
                  serviceResults: usesServer ? null : serviceSearchResults,
                  banner: usesServer ? BrowsingBanner() : null,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: RoutePaths.chats, builder: (_, _) => const ChatsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              // Bookmarks is a FRAME with two tabs (SRS 3.6): Items from the listings world, Services from the
              // businesses world, each handed in from here. Each tab shows the frame's switch as its second row.
              GoRoute(
                path: RoutePaths.bookmarks,
                builder: (_, _) => usesServer
                    ? const NotConnectedTab(
                        key: Key('bookmarks-not-connected'),
                        title: 'Bookmarks are not connected yet',
                        what: 'bookmarks',
                        icon: AppIcons.savedOff,
                      )
                    : BookmarksScreen(
                        itemsTab: (Widget switcher) => BookmarkedItemsTab(switcher: switcher),
                        servicesTab: (Widget switcher) => BookmarkedServicesTab(switcher: switcher),
                      ),
              ),
            ],
          ),
        ],
      ),
      // Top-level routes sit in the root navigator, so `context.push` shows them OVER the shell and its tab bar.
      // Account is a FRAME: it imports neither listings nor businesses, and this file hands it its sections (items
      // from the listings world; services and the Business Owner chip from the businesses world).
      GoRoute(
        path: RoutePaths.account,
        pageBuilder: (_, GoRouterState s) => _slideIn(
          s,
          // The server build hands in the student's items only: their services and Looking For requests are not
          // connected to the server yet (core/widgets/not_connected.dart), and the page leaves an absent section out.
          // It also hands in the row that opens the staff or developer dashboard, which shows itself only when the
          // server says this person may open one.
          usesServer
              ? const AccountScreen(itemsSection: MyItemsSection(), dashboardSection: DashboardEntry())
              : const AccountScreen(
                  itemsSection: MyItemsSection(),
                  servicesSection: MyServicesSection(),
                  requestsSection: MyBountiesSection(),
                  ownerChip: BusinessOwnerChip(),
                ),
        ),
      ),
      // The admin dashboard: a FRAME too. The frame chooses which college the sections cover (staff: their own;
      // a developer: all, or the one picked) and this file hands it one section from each world. It stays still
      // when Settings or a flyer is pushed over it, like the shell.
      GoRoute(
        path: RoutePaths.admin,
        pageBuilder: (_, GoRouterState s) => _fadeIn(
          s,
          AdminScreen(
            servicesSection: (String? tenantFilter) => AdminServicesSection(tenantFilter: tenantFilter),
            listingsSection: (String? tenantFilter) => AdminListingsSection(tenantFilter: tenantFilter),
          ),
        ),
      ),
      // The developer and staff dashboards (SDD, table of routes): one screen, whose cards are chosen by what the
      // server says the signed-in person may open, not by the address alone. They import neither world.
      GoRoute(
        path: RoutePaths.dev,
        pageBuilder: (_, GoRouterState s) => _slideIn(s, const DashboardScreen(kind: DashboardKind.developer)),
      ),
      GoRoute(
        path: RoutePaths.staff,
        pageBuilder: (_, GoRouterState s) => _slideIn(s, const DashboardScreen(kind: DashboardKind.staff)),
      ),
      // "Is LCM up?": the public status page. The redirect above lets it through in every sign-in state.
      GoRoute(path: RoutePaths.status, pageBuilder: (_, GoRouterState s) => _slideIn(s, const StatusScreen())),
      // The service form (SRS 3.4): empty from "Create Service", filled in to edit. "/service/new" is listed before
      // "/service/:id", so "new" is never read as a service's id.
      GoRoute(path: RoutePaths.newService, pageBuilder: (_, GoRouterState s) => _slideIn(s, const ServiceFormScreen())),
      GoRoute(
        path: RoutePaths.editServicePattern,
        pageBuilder: (_, GoRouterState s) => _slideIn(s, ServiceFormScreen(editingId: s.pathParameters['id'])),
      ),
      // A student's business dashboard: everything about the services they run, in the businesses world. An admin
      // account never reaches it (the redirect above sends an admin's every other address to their own dashboard).
      GoRoute(
        path: RoutePaths.business,
        pageBuilder: (_, GoRouterState s) => _slideIn(s, const BusinessDashboardScreen()),
      ),
      // A service's flyer, over whatever page opened it (the board, a bookmark, a search result, the review queue).
      GoRoute(
        path: RoutePaths.servicePattern,
        pageBuilder: (_, GoRouterState s) => ServiceFlyerPage(
          key: s.pageKey,
          businessId: s.pathParameters['id']!,
          // "?rate=1": the ask to rate a service opens its flyer with the rating sheet (and its ratings open).
          openRating: s.uri.queryParameters['rate'] == '1',
          // "?ratings=1": any other notification about its ratings opens its flyer with the ratings open.
          openRatings: s.uri.queryParameters['ratings'] == '1',
        ),
      ),
      // The Bounty Board's pages (SRS 3.7). The new-request form gets two finders, one from each world, for its
      // suggestions step (SRS 2.2: "the top 5 items/services already in our database"); the Bounty Board itself never
      // sees a listing or a service. "/bounty/new" is listed before "/bounty/:id", so "new" is never read as an id.
      GoRoute(
        path: RoutePaths.newBounty,
        pageBuilder: (_, GoRouterState s) => _slideIn(
          s,
          const PostBountyScreen(findItems: listingSuggestions, findServices: serviceSuggestions),
        ),
      ),
      GoRoute(
        path: RoutePaths.editBountyPattern,
        pageBuilder: (_, GoRouterState s) => _slideIn(s, PostBountyScreen(editingId: s.pathParameters['id'])),
      ),
      GoRoute(
        path: RoutePaths.settleBountyPattern,
        pageBuilder: (_, GoRouterState s) => _slideIn(s, SettleBountyScreen(bountyId: s.pathParameters['id']!)),
      ),
      GoRoute(
        path: RoutePaths.bountyPattern,
        pageBuilder: (_, GoRouterState s) => BountyDetailPage(key: s.pageKey, bountyId: s.pathParameters['id']!),
      ),
      GoRoute(path: RoutePaths.settings, pageBuilder: (_, GoRouterState s) => _slideIn(s, const SettingsScreen())),
      // One conversation, over the tabs (SRS 3.5, Continuing A conversation), and the bell's list (slice 4).
      GoRoute(
        path: RoutePaths.chatPattern,
        pageBuilder: (_, GoRouterState s) => _slideIn(
          s,
          ConversationScreen(
            conversationId: s.pathParameters['id']!,
            // "?rateSeller=<listing>": the ask to rate a seller opens the chat with the rating sheet.
            rateSellerOf: s.uri.queryParameters[RoutePaths.rateSellerParam],
          ),
        ),
      ),
      // The ratings about the signed-in student, opened from their rating on the Account page (and from a "a student
      // rated you" notification). It shows people's ratings only, so it imports neither world.
      GoRoute(
        path: RoutePaths.myRatings,
        pageBuilder: (_, GoRouterState s) => _slideIn(s, const RatingsAboutMeScreen()),
      ),
      GoRoute(
        path: RoutePaths.notifications,
        pageBuilder: (_, GoRouterState s) => _slideIn(
          s,
          usesServer
              ? const NotConnectedPage(
                  key: Key('notifications-not-connected'),
                  pageTitle: 'Notifications',
                  title: 'Notifications are not connected yet',
                  what: 'the notifications list',
                  icon: AppIcons.notifications,
                )
              : const NotificationsScreen(),
        ),
      ),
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
    signedInAs.dispose();
    signInStep.dispose();
  });
  return router;
});

/// The practice dashboard's way to the demo build's category list (features/admin/data/category_port.dart, filled
/// in with features/listings/data/demo_category_store.dart). It only translates between the two sides' own shapes:
/// every rule, and every refusal's sentence, is the store's.
///
/// [read] reads a provider: the router's own `ref.read`, or a test's `container.read`.
class DemoCategoryDesk implements DemoCategoryPort {
  const DemoCategoryDesk(this._read);

  final T Function<T>(ProviderListenable<T> provider) _read;

  DemoCategoryStore get _store => _read(demoCategoryStoreProvider.notifier);

  static CategoryBoard _board(CategoryBoardKind board) => switch (board) {
        CategoryBoardKind.item => CategoryBoard.item,
        CategoryBoardKind.service => CategoryBoard.service,
        CategoryBoardKind.request => CategoryBoard.request,
      };

  static CategoryBoardKind _kind(CategoryBoard board) => switch (board) {
        CategoryBoard.item => CategoryBoardKind.item,
        CategoryBoard.service => CategoryBoardKind.service,
        CategoryBoard.request => CategoryBoardKind.request,
      };

  static CategoryRow _row(DemoCategoryRow row) => CategoryRow(
        id: row.category.slug,
        parentId: row.category.parentSlug,
        board: _kind(row.category.board),
        slug: row.category.slug,
        name: row.category.name,
        sortOrder: row.category.sortOrder,
        freeOnly: row.category.freeOnly,
        retired: row.category.retired,
        uses: row.uses,
        protected: row.protected,
      );

  static CategoryPortAnswer _answer(CategoryChange change) => change.done
      ? CategoryPortAnswer.done(change.slug)
      : CategoryPortAnswer.refused(change.sentence!, field: change.field);

  @override
  List<CategoryRow> rows(CategoryBoardKind board) =>
      <CategoryRow>[for (final DemoCategoryRow row in _read(demoCategoryRowsProvider(_board(board)))) _row(row)];

  @override
  CategoryRow? bySlug(String slug) {
    final CatalogCategory? category = _read(demoCategoryStoreProvider).bySlug(slug);
    if (category == null) return null;
    for (final CategoryRow row in rows(_kind(category.board))) {
      if (row.slug == slug) return row;
    }
    return null;
  }

  @override
  CategoryPortAnswer add({
    required CategoryBoardKind board,
    required String name,
    required bool freeOnly,
    String? parentSlug,
  }) =>
      _answer(_store.add(board: _board(board), parentSlug: parentSlug, name: name, freeOnly: freeOnly));

  @override
  CategoryPortAnswer update(String slug, {required String name, required bool freeOnly}) =>
      _answer(_store.update(slug, name: name, freeOnly: freeOnly));

  @override
  CategoryPortAnswer reorder({
    required CategoryBoardKind board,
    required List<String> orderedSlugs,
    String? parentSlug,
  }) =>
      _answer(_store.reorder(board: _board(board), parentSlug: parentSlug, orderedSlugs: orderedSlugs));

  @override
  CategoryPortAnswer setRetired(String slug, {required bool retired}) => _answer(_store.setRetired(slug, retired));
}

/// The practice dashboard's way to the demo build's ratings (features/admin/data/ratings_port.dart): a service's from
/// the businesses world (features/businesses/data/demo_service_ratings.dart), a person's from the accounts
/// (features/auth/data/ratings.dart). It translates between their shapes and the dashboard's, and tells a rater when
/// staff removed their rating, with the reason (rule 7, approved 2026-12-14).
///
/// [read] reads a provider: the router's own `ref.read`, or a test's `container.read`.
class DemoRatingsDesk implements DemoRatingsPort {
  const DemoRatingsDesk(this._read);

  final T Function<T>(ProviderListenable<T> provider) _read;

  /// The person with [id]: one made on this phone, or one of the demo people.
  Account? _person(String id) {
    for (final StoredAccount stored in _read(accountsProvider)) {
      if (stored.account.id == id) return stored.account;
    }
    return demoPersonById(id);
  }

  String? _username(String? id) => id == null ? null : (_person(id)?.username ?? id);

  Business? _service(String id) {
    for (final Business b in _read(allBusinessesProvider)) {
      if (b.id == id) return b;
    }
    return null;
  }

  static String _collegeName(String tenantId) => tenantById(tenantId)?.name ?? tenantId;

  RatingRow _serviceRow(DemoServiceRating r) {
    final Business? service = _service(r.serviceId);
    final String tenant = service?.tenantId ?? landerCollegeId;
    return RatingRow(
      id: r.id,
      collegeId: tenant,
      collegeName: _collegeName(tenant),
      stars: r.stars,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
      raterUsername: _username(r.raterId),
      serviceName: service?.name ?? r.serviceId,
      body: r.body,
      reportedAt: r.reportedAt,
      reportedByUsername: _username(r.reportedBy),
      removedAt: r.removedAt,
      removedByUsername: r.removedBy,
      removedReason: r.removedReason,
    );
  }

  RatingRow _personRow(Rating r) {
    final Account? rated = _person(r.ratedId);
    final String tenant = rated?.tenantId ?? landerCollegeId;
    return RatingRow(
      id: r.id,
      collegeId: tenant,
      collegeName: _collegeName(tenant),
      stars: r.stars,
      createdAt: r.at,
      updatedAt: r.updatedAt ?? r.at,
      raterUsername: _username(r.raterId),
      ratedUsername: rated?.username ?? r.ratedId,
      basedOnTitle: r.basedOnTitle,
      basis: r.basis,
      body: r.body,
      reportedAt: r.reportedAt,
      reportedByUsername: r.reportedAt == null ? null : rated?.username,
      removedAt: r.removedAt,
      removedByUsername: r.removedBy,
      removedReason: r.removedReason,
    );
  }

  @override
  List<RatingRow> rows() => <RatingRow>[
        for (final DemoServiceRating r in _read(demoServiceRatingsProvider)) _serviceRow(r),
        for (final Rating r in _read(ratingsStoreProvider)) _personRow(r),
      ];

  @override
  void remove(String id, {required String reason, required String byUsername}) {
    final DemoServiceRatingsStore services = _read(demoServiceRatingsProvider.notifier);
    final DemoServiceRating? service = services.byId(id);
    final NotificationsStore notes = _read(notificationsStoreProvider.notifier);
    if (service != null) {
      services.remove(id, reason: reason, by: byUsername);
      notes.ratingRemoved(
        raterId: service.raterId,
        what: _service(service.serviceId)?.name ?? 'a service',
        reason: reason,
        route: RoutePaths.serviceRatings(service.serviceId),
      );
      return;
    }
    final RatingsStore people = _read(ratingsStoreProvider.notifier);
    final Rating? person = people.byId(id);
    if (person == null) return;
    people.remove(id, reason: reason, by: byUsername, at: _read(demoClockProvider)());
    notes.ratingRemoved(
      raterId: person.raterId,
      what: _person(person.ratedId)?.displayName ?? 'a student',
      reason: reason,
      // A sale's rating was about the listing bought; any other about the Looking For post settled.
      route: person.basis == RatingBasis.sale
          ? RoutePaths.listing(person.bountyId)
          : RoutePaths.bounty(person.bountyId),
    );
  }

  @override
  void restore(String id) {
    final DemoServiceRatingsStore services = _read(demoServiceRatingsProvider.notifier);
    if (services.byId(id) != null) {
      services.restore(id);
    } else {
      _read(ratingsStoreProvider.notifier).restore(id);
    }
  }

  @override
  void keep(String id) {
    final DemoServiceRatingsStore services = _read(demoServiceRatingsProvider.notifier);
    if (services.byId(id) != null) {
      services.keep(id);
    } else {
      _read(ratingsStoreProvider.notifier).keep(id);
    }
  }

  @override
  void spotlightRuleChanged(int value) => _read(spotlightMinRatingsProvider.notifier).set(value);
}
