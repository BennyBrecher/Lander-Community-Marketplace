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
//
// IN A LAPTOP-WIDTH WINDOW every student page sits in the students' laptop frame (student_frame.dart, whose header
// explains it): the shell draws the frame around the tabs, and each page opened over them is wrapped in a frame of
// its own here ([_pushed]) and fades in instead of sliding, so the rail never leaves the screen. The addresses and
// the page stack are the same at every width.
//
// THE ADDRESS BAR FOLLOWS THE PAGE, at every width. A page opened over another (`push`: a card, See all, Account, a
// form, a service's page) used to leave the browser's address on the page underneath, so a reload landed somewhere
// else and no listing could be linked. go_router has a switch for exactly this,
// `GoRouter.optionURLReflectsImperativeAPIs`, turned on below: the address is then the page in front's own, while
// the browser's history entry still carries the whole stack, so the browser's Back and Forward walk the pages as
// before. No route moved and no `push` changed. A reload (or a pasted link) opens that one page alone, and its Back
// then goes to the part of LCM it belongs to (leave_page.dart).
//
// THE BROWSER TAB NAMES THE PAGE ([BrowserTabTitle], put around every page by app.dart): "Home · LCM", a listing's
// title, a student's name on their chat.
import 'dart:async';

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
import '../../features/admin/data/major_port.dart';
import '../../features/admin/data/meal_menu_port.dart';
import '../../features/admin/data/ratings_port.dart';
import '../../features/admin/data/student_posts_port.dart';
import '../../features/admin/presentation/admin_screen.dart';
import '../../features/admin/presentation/browsing_banner.dart';
import '../../features/admin/presentation/dashboard_entry.dart';
import '../../features/admin/presentation/dashboard_screen.dart';
import '../../features/admin/presentation/status_screen.dart';
import '../../features/auth/data/account.dart';
import '../../features/auth/data/accounts_repository.dart';
import '../../features/auth/data/demo_major_store.dart';
import '../../features/auth/data/major_providers.dart';
import '../../features/auth/data/majors.dart';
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
import '../../features/bounties/data/bounties_providers.dart';
import '../../features/bounties/data/bounty.dart';
import '../../features/bounties/data/bounty_category.dart';
import '../../features/bounties/data/bounty_writes.dart';
import '../../features/bounties/data/match_words.dart';
import '../../features/bounties/data/practice_expiry.dart';
import '../../features/bounties/data/practice_match_alerts.dart';
import '../../features/bounties/data/practice_world.dart';
import '../../features/bounties/presentation/bounty_board_screen.dart';
import '../../features/bounties/presentation/bounty_detail.dart';
import '../../features/bounties/presentation/looking_for_this.dart';
import '../../features/bounties/presentation/my_bounties_section.dart';
import '../../features/bounties/presentation/post_bounty_screen.dart';
import '../../features/bounties/presentation/settle_bounty_screen.dart';
import '../../features/businesses/data/business.dart';
import '../../features/businesses/data/businesses_providers.dart';
import '../../features/businesses/data/demo_service_ratings.dart';
import '../../features/businesses/data/my_business_words.dart';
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
import '../../features/listings/data/category_providers.dart';
import '../../features/listings/data/demo_category_store.dart';
import '../../features/listings/data/home_feed.dart';
import '../../features/listings/data/listing.dart';
import '../../features/listings/data/listing_suggestions.dart';
import '../../features/listings/data/listing_sales.dart';
import '../../features/listings/data/listing_words.dart';
import '../../features/listings/data/listings_providers.dart';
import '../../features/listings/data/practice_auctions.dart';
import '../../features/listings/meals/data/meal.dart';
import '../../features/listings/meals/data/meals_providers.dart';
import '../../features/listings/meals/data/practice_meals.dart';
import '../../features/listings/meals/data/practice_menu_store.dart';
import '../../features/listings/meals/presentation/meal_actions.dart';
import '../../features/listings/meals/presentation/meal_pass_screen.dart';
import '../../features/listings/meals/presentation/meal_request_page.dart';
import '../../features/listings/presentation/admin_listings_section.dart';
import '../../features/listings/presentation/bookmarked_items_tab.dart';
import '../../features/listings/presentation/home_screen.dart';
import '../../features/listings/presentation/listing_detail_screen.dart';
import '../../features/listings/presentation/listing_row_screen.dart';
import '../../features/listings/presentation/my_items_section.dart';
import '../../features/listings/presentation/post_listing_screen.dart';
import '../../features/messages/data/conversation.dart';
import '../../features/messages/data/messages_repository.dart';
import '../../features/messages/data/practice_subjects.dart';
import '../../features/messages/presentation/chats_screen.dart';
import '../../features/messages/presentation/conversation_screen.dart';
import '../../features/notifications/data/app_notification.dart';
import '../../features/notifications/data/auction_notifications.dart' show isStaffCanceled;
import '../../features/notifications/data/notifications_repository.dart';
import '../../features/notifications/data/post_notifications.dart';
import '../../features/notifications/data/rating_notifications.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/settings/data/notification_settings.dart' show NotificationKind;
import '../../features/settings/presentation/settings_screen.dart';
import '../backend/backend.dart';
import '../demo/demo_clock.dart';
import '../storage/preferences.dart';
import '../glass/glass_lab.dart';
import '../theme/app_tokens.dart';
import '../widgets/account_avatar.dart';
import '../widgets/discard_changes.dart';
import '../widgets/haptics.dart';
import '../widgets/student_desk.dart';
import 'app_shell.dart';
import 'not_found_page.dart';
import 'route_paths.dart';
import 'server_gate.dart';
import 'student_frame.dart';
import 'tab_transition.dart';

/// A page that slides in from the right and can be swiped back from the left edge, the way an iPhone page does. Used
/// for the pages outside the students' frame (the wizard, the dashboards, "Is LCM up?").
Page<void> _slideIn(GoRouterState state, Widget child) =>
    CupertinoPage<void>(key: state.pageKey, child: _noRail(child));

/// [child] as a page with no students' rail: it says so to what floats over the pages (a toast keeps to the middle of
/// the page's room, which here is the whole window; core/widgets/student_desk.dart, [DeskRoomEdge]).
Widget _noRail(Widget child) => DeskRoomEdge(left: 0, child: child);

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

/// A STUDENT'S page opened over the tabs (a listing, Account, a form, a chat). On a phone it slides in exactly as
/// [_slideIn]'s does. In a laptop-width window it sits in the students' laptop frame, beside the rail, and fades in
/// (student_frame.dart).
Page<void> _pushed(GoRouterState state, Widget child) =>
    PushedRoutePage(key: state.pageKey, child: _framed(state, child));

/// [child] inside the students' laptop frame: the rail beside it in a laptop-width window, [child] alone on a phone.
/// The rail marks the place the page was opened from and has the page's own colours (student_frame.dart,
/// [railLookInStack]). [onBoard] says the page lies over the page that opened it, dimmed (a service's page, a Looking
/// For post): its rail takes that page's colours, and the board's when it was opened by its address alone.
Widget _framed(GoRouterState state, Widget child, {bool onBoard = false}) =>
    _FramedPage(pageKey: state.pageKey, path: state.uri.path, onBoard: onBoard, child: child);

/// A page opened over the tabs, in the students' laptop frame.
///
/// It watches who is signed in and the two counts, as the shell's route does, so the frame imports no feature. College
/// staff get no students' rail (their Settings and a service's page are part of the dashboard's app, not the
/// student's). A developer is a student here, rail and all.
class _FramedPage extends ConsumerStatefulWidget {
  const _FramedPage({required this.pageKey, required this.path, required this.onBoard, required this.child});

  /// The page's key in the app's page stack: how it finds itself there, and so what lies under it.
  final LocalKey pageKey;

  /// The page's own address, without its "?...".
  final String path;
  final bool onBoard;
  final Widget child;

  @override
  ConsumerState<_FramedPage> createState() => _FramedPageState();
}

class _FramedPageState extends ConsumerState<_FramedPage> {
  /// What the rail showed when the page was last found in the stack. Kept while the page leaves (it is out of the
  /// stack from the moment Back is pressed, and still fading out), so its rail never changes on the way.
  RailLook? _look;

  @override
  Widget build(BuildContext context) {
    final Account? account = ref.watch(currentAccountProvider);
    final GoRouter router = GoRouter.of(context);
    _look = railLookInStack(
          router.routerDelegate.currentConfiguration.matches,
          widget.pageKey,
          pageOnBoard: widget.onBoard,
        ) ??
        _look;
    final RailLook look = _look ?? (spot: railSpotForPath(widget.path), onBoard: widget.onBoard);
    return StudentFrame(
      show: account != null && !account.role.usesDashboardOnly,
      selected: look.spot,
      accountInitials: initialsFromName(account?.displayName ?? ''),
      accountPhoto: account?.photo,
      chatsBadge: ref.watch(chatsTabCountProvider),
      notificationsBadge: ref.watch(unreadNotificationCountProvider),
      boardAmount: look.onBoard ? 1 : 0,
      // A conversation opened on a laptop is Chat Archives with that chat in its second pane: it is still the Chats
      // tab, so while the rail is hidden it keeps the glass tab bar and the bar's three buttons (2026-12-20: they
      // vanished, and only the browser's Back left the page).
      glassBar: widget.path.startsWith('${RoutePaths.chats}/')
          ? (BuildContext context) => shellGlassBar(
                context,
                selectedIndex: chatsTabIndex,
                chatsBadge: ref.watch(chatsTabCountProvider),
                boardAmount: 0,
                onTabSelected: (int index) {
                  playHaptic(ref, Haptic.selection);
                  unawaited(goAskingFirst(router, shellTabSpots[index].path));
                },
              )
          : null,
      onGo: (RailSpot spot) {
        if (spot.isTab) {
          // A tab: back to the tabs, on that one. The pages opened over them close. An edited form in front asks
          // "Discard changes?" first (core/widgets/discard_changes.dart).
          unawaited(goAskingFirst(router, spot.path));
        } else {
          // The bell, Settings or Account: they switch (student_frame.dart, [openRailFoot]). From an address with no
          // page there is no page to open them over, so they are gone to.
          if (router.routerDelegate.currentConfiguration.isError) {
            router.go(spot.path);
          } else {
            openRailFoot(context, spot);
          }
        }
      },
      child: widget.child,
    );
  }
}

/// The address of the page in front of [stack] (go_router's `currentConfiguration`): what the browser's address bar
/// shows. A page opened with `push` keeps its own address apart from the stack's.
Uri addressInFront(RouteMatchList stack) {
  RouteMatchBase? top = stack.matches.lastOrNull;
  while (top is ShellRouteMatch && top.matches.isNotEmpty) {
    top = top.matches.last;
  }
  return top is ImperativeRouteMatch ? top.matches.uri : stack.uri;
}

/// The product's name, after the page's in the browser's tab.
const String _product = 'LCM';

/// THE BROWSER TAB'S WORDS: the page in front, then the product ("Home · LCM", "Desk lamp · LCM", "Dov Brenner ·
/// LCM"), where it only ever said "LCM". app.dart puts this around every page, so there is ONE of it: it listens to
/// the router and names the page in front again whenever the pages change. (A title set by each page would stay the
/// last page BUILT, not the page in front: going back builds nothing.) On a phone the same words name the app in
/// the app switcher.
///
/// It lives in this file because a listing's page is named by its listing and a service's by its service: the one
/// file that may reach both worlds.
class BrowserTabTitle extends ConsumerStatefulWidget {
  const BrowserTabTitle({required this.router, required this.child, super.key});

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<BrowserTabTitle> createState() => _BrowserTabTitleState();
}

class _BrowserTabTitleState extends ConsumerState<BrowserTabTitle> {
  @override
  void initState() {
    super.initState();
    widget.router.routerDelegate.addListener(_pagesChanged);
  }

  @override
  void didUpdateWidget(BrowserTabTitle old) {
    super.didUpdateWidget(old);
    if (old.router != widget.router) {
      old.router.routerDelegate.removeListener(_pagesChanged);
      widget.router.routerDelegate.addListener(_pagesChanged);
    }
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_pagesChanged);
    super.dispose();
  }

  void _pagesChanged() {
    // Just after the work in hand: the router also moves WHILE the app is building (its first page), and this
    // widget, which stands above the router, may not be rebuilt in the middle of that.
    scheduleMicrotask(() {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final RouteMatchList stack = widget.router.routerDelegate.currentConfiguration;
    final RouteMatchBase? front = stack.matches.lastOrNull;
    final bool notFound = stack.isError || (front is ImperativeRouteMatch && front.matches.isError);
    final String? page = notFound
        ? notFoundTitle
        : stack.isEmpty
            ? null
            : pageNameFor(addressInFront(stack), ref);
    return Title(
      title: page == null ? _product : '$page · $_product',
      // The colour Android gives the app in its switcher.
      color: AppColors.brandBlue,
      child: widget.child,
    );
  }
}

/// What the page at [address] is called, for the browser's tab, or null for a page with no name of its own. A tab's
/// is the name on its bar; a listing's, a service's and a Looking For post's is its title; a chat's is the other
/// student's name; a form's is the form's. [ref] watches the listing (or service, or post, or chat), so the name
/// follows it when it loads or is edited.
String? pageNameFor(Uri address, WidgetRef ref) {
  final String path = address.path;
  for (int i = 0; i < shellTabs.length; i++) {
    if (path == shellTabSpots[i].path) return shellTabs[i].title;
  }
  final List<String> parts = address.pathSegments;
  final String first = parts.isEmpty ? '' : parts.first;
  final String? second = parts.length > 1 ? parts[1] : null;
  final String? third = parts.length > 2 ? parts[2] : null;
  switch (first) {
    case 'login':
      return 'Sign in';
    case 'onboarding':
      return 'Create an account';
    case 'account':
      return second == null ? RailSpot.account.label : myRatingsTitle;
    case 'settings':
      return RailSpot.settings.label;
    case 'notifications':
      return RailSpot.notifications.label;
    case 'chats':
      return (second == null ? null : ref.watch(conversationProvider(second))?.peerName) ?? RailSpot.chats.label;
    case 'listing':
      final Listing? listing = second == null ? null : ref.watch(listingByIdProvider(second));
      return listing == null ? 'Listing' : displayTitle(listing);
    case 'listings':
      for (final HomeRow row in ref.watch(fullRowsProvider)) {
        if (row.id == third) return row.title;
      }
      return 'Listings';
    case 'post':
      return address.queryParameters.containsKey('edit') ? 'Edit listing' : 'New listing';
    case 'service':
      if (second == 'new') return 'New service';
      if (third == 'edit') return 'Edit service';
      return (second == null ? null : ref.watch(businessByIdProvider(second))?.name) ?? 'Service';
    case 'bounty':
      if (second == 'new') return 'Looking for';
      if (third == 'edit') return 'Edit request';
      if (third == 'settle') return 'Settle Bounty';
      return (second == null ? null : ref.watch(bountyByIdProvider(second))?.title) ?? 'Looking For';
    case 'meal':
      return 'Meal pass';
    case 'admin':
      return 'Admin';
    case 'dev':
      return DashboardKind.developer.title;
    case 'staff':
      return DashboardKind.staff.title;
    case 'business':
      return myBusinessTitle;
    case 'status':
      return 'Is LCM up?';
  }
  return null;
}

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
  // The address bar shows the page in front, also when it was opened over another with `push` (the top of this
  // file). go_router's own switch for it; set here, before the router exists, for the app and for every test alike.
  GoRouter.optionURLReflectsImperativeAPIs = true;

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
  // they are taken there instead of Home. In a browser the sign-in leaves LCM and the app starts afresh, so the
  // server build also keeps it in the browser's storage until it is used (server_session.dart, [noteWantedPage]).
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

  // The list of majors is the accounts' own, but how many listings carry each is the listings world's to count.
  if (!usesServer) ref.read(demoAdminApiProvider).majorPort = DemoMajorDesk(ref.read);

  // The same for the demo build's meal menu, which the meals keep (practice_menu_store.dart).
  if (!usesServer) ref.read(demoAdminApiProvider).mealMenuPort = DemoMealMenuDesk(ref.read);

  // The same for the demo build's ratings: a service's are kept in the businesses world, a person's with the accounts
  // (features/admin/data/ratings_port.dart). Reading the services' store here also starts its watch for the asks to
  // rate a service (rule 9), from the moment the app opens.
  if (!usesServer) {
    ref.read(demoAdminApiProvider).ratingsPort = DemoRatingsDesk(ref.read);
    ref.read(demoServiceRatingsProvider);
  }

  // The same for the posts of the students who can sign in to the demo build: the dashboard takes the real ones down
  // (features/admin/data/student_posts_port.dart).
  if (!usesServer) ref.read(demoAdminApiProvider).postsPort = DemoStudentPostsDesk(ref.read);

  // A chat of the demo build whose listing, service or meal is gone for good says so in its title, and the messages
  // feature may not ask those worlds itself.
  if (!usesServer) ref.read(practiceSubjectsProvider).isGone = _practiceSubjectIsGone;

  // "Did it sell?" in the demo build lists the students whose Looking For request the listing answers too, and the
  // rule for "answers" is the Bounty Board's, which the listings world may not import: this file hands it over.
  if (!usesServer) {
    final ListingSalesApi sales = ref.read(listingSalesApiProvider);
    if (sales is DemoListingSalesApi) sales.requestRule = wordRuleScore;
  }

  // The demo build's matching: the Bounty Board reads the category list, a listing and a service through this file
  // (features/bounties/data/practice_world.dart), and hears from it when staff approve a service, which may be what a
  // student asked for (the server's check runs then too).
  if (!usesServer) {
    ref.read(practiceWorldProvider)
      ..categories = ((Ref board) => <BountyCategory>[
            for (final CatalogCategory c in board.watch(categoryCatalogProvider).rows)
              BountyCategory(
                id: c.slug,
                slug: c.slug,
                label: c.name,
                board: switch (c.board) {
                  CategoryBoard.item => BountyBoard.item,
                  CategoryBoard.service => BountyBoard.service,
                  CategoryBoard.request => BountyBoard.request,
                },
                order: c.sortOrder,
                parentId: c.parentSlug,
                retired: c.retired,
              ),
          ])
      ..thing = (BountyKind kind, String id) => _practiceThing(ref.read, kind, id);
    ref.listen<List<Business>>(allBusinessesProvider, (List<Business>? before, List<Business> now) {
      final Map<String, BusinessStatus> was = <String, BusinessStatus>{for (final Business b in before ?? now) b.id: b.status};
      for (final Business b in now) {
        if (!b.isAvailable || was[b.id] != BusinessStatus.waiting) continue;
        unawaited(
          ref.read(practiceMatchAlertsProvider).posted(
            (kind: BountyKind.service, id: b.id, title: b.name, details: b.description),
            owner: (id: b.ownerId, tenantId: b.tenantId),
          ),
        );
      }
    });
  }

  // The app's one page stack, given a name so that a conversation's route, listed under the Chats tab below, can
  // say that its page opens on this stack, over the tabs, and not inside the tab.
  final GlobalKey<NavigatorState> pageStack = GlobalKey<NavigatorState>(debugLabel: 'page stack');

  // The three forms' routes and the settle page's (AsksFirstRoute): an edited form asks "Discard changes?" before it is
  // left by any way at all (core/widgets/discard_changes.dart). Not when the sign-in has ended: then the student is
  // sent to sign in, unasked.
  bool signedOut() => signedInAs.value == null || (usesServer && signInStep.value != SignInStep.ready);

  final GoRouter router = GoRouter(
    navigatorKey: pageStack,
    initialLocation: RoutePaths.home,
    refreshListenable: Listenable.merge(<Listenable>[signedInAs, signInStep]),
    redirect: (_, GoRouterState state) {
      final String at = state.matchedLocation;
      if (usesServer) {
        final SignInStep step = signInStep.value;
        if (step == SignInStep.ready && (at == RoutePaths.login || at.startsWith(RoutePaths.onboardingPrefix))) {
          // Signed in, on the sign-in screen or the wizard: the page kept before the sign-in left LCM is used now
          // (once: taking it removes it), unless this run of the app remembers one of its own.
          final String? kept = takeWantedPage(ref.read(sharedPreferencesProvider), DateTime.now());
          wanted ??= kept;
        }
        final String? to = serverRedirect(
          step: step,
          at: at,
          resume: RoutePaths.onboarding(ref.read(onboardingDraftProvider.notifier).resumeStep().name),
          wanted: wanted,
          // College staff (invited by a developer, 2026-12-20) live on their dashboard, as in the practice copy.
          dashboardOnly: ref.read(serverSessionProvider).account?.role.usesDashboardOnly ?? false,
        );
        if (step != SignInStep.ready && to == RoutePaths.login && !at.startsWith(RoutePaths.onboardingPrefix)) {
          // Sent to the sign-in screen from a real page: remember the page for afterwards, here and in the browser.
          // Not from the wizard: the wizard's Done fetches the profile again, which passes through "loading" for a
          // moment, and that must not replace the page asked for before the wizard with the wizard's own address.
          final String asked = state.uri.toString();
          wanted = asked;
          noteWantedPage(ref.read(sharedPreferencesProvider), asked, DateTime.now());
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
      // The developer and staff dashboards, opened from the admin page (college staff) or from Account (a
      // developer). Each asks what the account may open, so college staff who ask for the developer one are told it
      // is not theirs.
      final bool dashboard = at == RoutePaths.dev || at == RoutePaths.staff;
      if (role.usesDashboardOnly) {
        // College staff's app is the dashboard (SRS 2.3 C), plus Settings and a service's flyer (a preview from the
        // review queue). Everything else, the student app included, sends them back to the dashboard.
        final bool flyer = at.startsWith('/service/') && at != RoutePaths.newService && !at.endsWith('/edit');
        return at == RoutePaths.admin || at == RoutePaths.settings || flyer || dashboard ? null : RoutePaths.admin;
      }
      // A developer is a student with the dashboards added (the owner's decision of 2026-12-17): the whole student
      // app, and the dashboards too. The login screen and the wizard send them Home, as they do a student.
      if (role.mayOpenDashboard) return outside ? RoutePaths.home : null;
      // A student never reaches the dashboard (SRS 5.2), the login screen or the wizard: Home instead.
      if (outside || at == RoutePaths.admin || dashboard) return RoutePaths.home;
      return null; // otherwise go where you asked
    },
    // An address LCM has no page for. In the students' frame it has the rail, with nothing marked on it.
    errorPageBuilder: (BuildContext context, GoRouterState state) => _fadeIn(
      state,
      _FramedPage(
        pageKey: state.pageKey,
        path: '',
        onBoard: false,
        child: NotFoundPage(onHome: () => GoRouter.of(context).go(RoutePaths.home)),
      ),
    ),
    routes: <RouteBase>[
      // The bare address ("/", a browser's "/#/"): no page of its own. The sign-in rules above run first (signed out:
      // the sign-in screen; an admin: their dashboard), and everyone else lands on Home, as the app's start does.
      GoRoute(path: RoutePaths.root, redirect: (_, _) => RoutePaths.home),
      GoRoute(
        path: RoutePaths.login,
        pageBuilder: (_, GoRouterState s) => _fadeIn(s, _noRail(const LoginScreen())),
      ),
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
        // Each tab is told its own name (DeskTabTitle), which its page shows on its bar in the laptop's frame, where
        // there is no header to show it.
        navigatorContainerBuilder: (_, StatefulNavigationShell shell, List<Widget> children) => TabSwitcher(
          currentIndex: shell.currentIndex,
          children: <Widget>[
            for (int i = 0; i < children.length; i++) DeskTabTitle(title: shellTabs[i].title, child: children[i]),
          ],
        ),
        // Branch order = tab order in app_shell.dart: Services, Bounties, Home, Chats, Bookmarks.
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              // The same Service Hub in both builds: the practice copy's services or the server's
              // (features/businesses/data/server_services.dart).
              GoRoute(path: RoutePaths.services, builder: (_, _) => const ServicesScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              // The same Bounty Board in both builds: the practice copy's requests or the server's
              // (features/bounties/data/server_bounties.dart).
              // The meals' asks and trade posts hang on the board too: the meals world builds them as plain values,
              // this file turns them into notes, and a tap on one is answered there (meal_actions.dart).
              GoRoute(
                path: RoutePaths.bounties,
                builder: (_, _) => const BountyBoardScreen(mealNotes: _mealNotes, onMealNote: _openMealNote),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              // Home's search results show matching services too; this hands Home the function that finds them (the
              // server's search in the server build). The server build also hands Home the banner a developer sees
              // while browsing another college.
              GoRoute(
                path: RoutePaths.home,
                builder: (_, _) => const HomeScreen(
                  serviceResults: serviceSearchResults,
                  banner: usesServer ? BrowsingBanner() : null,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: RoutePaths.chats,
                builder: (_, _) => const ChatsScreen(),
                routes: <RouteBase>[
                  // One conversation (SRS 3.5, Continuing A conversation): "/chats/<id>", [RoutePaths.chatPattern].
                  // Its page is drawn over the tabs, on the app's one page stack, exactly as before, and every
                  // `push` of its address still puts it over whatever page is showing. It is LISTED here, under the
                  // Chats tab, for the laptop's two panes (features/messages/presentation/chats_desk.dart): there a
                  // click in the list GOES to the conversation's address, so the address bar names the open chat
                  // (a reload and the browser's Back keep it), and go_router then keeps the Chats tab under the
                  // conversation's page instead of taking the tabs away. A pasted "/chats/<id>" gets the tab under
                  // it the same way, so its Back lands on Chat Archives without a second navigation.
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: pageStack,
                    pageBuilder: (_, GoRouterState s) => _pushed(
                      s,
                      ConversationScreen(
                        conversationId: s.pathParameters['id']!,
                        // "?rateSeller=<listing>": the ask to rate a seller opens the chat with the rating sheet.
                        rateSellerOf: s.uri.queryParameters[RoutePaths.rateSellerParam],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              // Bookmarks is a FRAME with two tabs (SRS 3.6): Items from the listings world, Services from the
              // businesses world, each handed in from here. Each tab shows the frame's switch as its second row. The
              // same in both builds: the server build's bookmarks are the server's.
              GoRoute(
                path: RoutePaths.bookmarks,
                builder: (_, _) => BookmarksScreen(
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
        pageBuilder: (_, GoRouterState s) => _pushed(
          s,
          // Both builds hand in the student's items, services and Looking For requests, and also the row that opens
          // the staff or developer dashboard, which shows itself only when the server (the practice copy's
          // stand-in, in that build) says this person may open one: a developer, who is a student with the
          // dashboard added (2026-12-17). College staff never reach Account.
          const AccountScreen(
            itemsSection: MyItemsSection(),
            servicesSection: MyServicesSection(),
            requestsSection: MyBountiesSection(),
            ownerChip: BusinessOwnerChip(),
            dashboardSection: DashboardEntry(),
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
          _noRail(
            AdminScreen(
              servicesSection: (String? tenantFilter) => AdminServicesSection(tenantFilter: tenantFilter),
              listingsSection: (String? tenantFilter) => AdminListingsSection(tenantFilter: tenantFilter),
            ),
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
        // In the server build college staff live on this page (they never see the student app, 2026-12-20).
        pageBuilder: (_, GoRouterState s) =>
            _slideIn(s, const DashboardScreen(kind: DashboardKind.staff, standsAlone: usesServer)),
      ),
      // "Is LCM up?": the public status page. The redirect above lets it through in every sign-in state.
      GoRoute(path: RoutePaths.status, pageBuilder: (_, GoRouterState s) => _slideIn(s, const StatusScreen())),
      // The service form (SRS 3.4): empty from "Create Service", filled in to edit. "/service/new" is listed before
      // "/service/:id", so "new" is never read as a service's id.
      AsksFirstRoute(
        path: RoutePaths.newService,
        leaveQuietly: signedOut,
        pageBuilder: (_, GoRouterState s) => _pushed(s, const ServiceFormScreen()),
      ),
      AsksFirstRoute(
        path: RoutePaths.editServicePattern,
        leaveQuietly: signedOut,
        pageBuilder: (_, GoRouterState s) => _pushed(s, ServiceFormScreen(editingId: s.pathParameters['id'])),
      ),
      // A student's business dashboard: everything about the services they run, in the businesses world. College
      // staff never reach it (the redirect above sends staff's every other address to their own dashboard).
      GoRoute(
        path: RoutePaths.business,
        pageBuilder: (_, GoRouterState s) => _slideIn(s, const BusinessDashboardScreen()),
      ),
      // A service's flyer, over whatever page opened it (the board, a bookmark, a search result, the review queue).
      GoRoute(
        path: RoutePaths.servicePattern,
        pageBuilder: (_, GoRouterState s) => ServiceFlyerPage(
          key: s.pageKey,
          // In a laptop-width window the rail stays beside the paper, in the colours of the page under it (the board's
          // deep blue over the Service Hub, white over Account or Bookmarks). Not for college staff,
          // who open a flyer from the review queue: theirs arrives exactly as it did.
          frame: (signedInAs.value?.usesDashboardOnly ?? true)
              ? null
              : (Widget flyer) => _framed(s, flyer, onBoard: true),
          businessId: s.pathParameters['id']!,
          requestsLine: serviceRequestsLine,
          // "?rate=1": the ask to rate a service opens its flyer with the rating sheet (and its ratings open).
          openRating: s.uri.queryParameters['rate'] == '1',
          // "?ratings=1": any other notification about its ratings opens its flyer with the ratings open.
          openRatings: s.uri.queryParameters['ratings'] == '1',
        ),
      ),
      // The Bounty Board's pages (SRS 3.7). In the practice copy the new-request form gets two finders, one from each
      // world, for its suggestions step (SRS 2.2: "the top 5 items/services already in our database"); each is handed
      // the form's own rule for a title and answers in plain values (bounty_suggestions.dart). The server build asks
      // the server instead ("Already on LCM?", server_bounties.dart), so it hands in none. The Bounty Board itself
      // never sees a listing or a service. "/bounty/new" is listed before "/bounty/:id", so "new" is never read as
      // an id.
      AsksFirstRoute(
        path: RoutePaths.newBounty,
        leaveQuietly: signedOut,
        pageBuilder: (_, GoRouterState s) => _pushed(
          s,
          usesServer
              ? PostBountyScreen(
                  forMeal: _mealStart(s) != null,
                  mealTrade: _mealStart(s) == 'trade',
                  mealPage: _mealPage,
                )
              : PostBountyScreen(
                  findItems: listingSuggestions,
                  findServices: serviceSuggestions,
                  allItems: listingCandidates,
                  allServices: serviceCandidates,
                  forMeal: _mealStart(s) != null,
                  mealTrade: _mealStart(s) == 'trade',
                  mealPage: _mealPage,
                ),
        ),
      ),
      AsksFirstRoute(
        path: RoutePaths.editBountyPattern,
        leaveQuietly: signedOut,
        pageBuilder: (_, GoRouterState s) => _pushed(s, PostBountyScreen(editingId: s.pathParameters['id'])),
      ),
      // Asks first too, once a student is chosen, a star is picked or words are typed (settle_bounty_screen.dart).
      AsksFirstRoute(
        path: RoutePaths.settleBountyPattern,
        leaveQuietly: signedOut,
        pageBuilder: (_, GoRouterState s) => _pushed(s, SettleBountyScreen(bountyId: s.pathParameters['id']!)),
      ),
      GoRoute(
        path: RoutePaths.bountyPattern,
        pageBuilder: (_, GoRouterState s) => BountyDetailPage(
          key: s.pageKey,
          bountyId: s.pathParameters['id']!,
          frame: (Widget note) => _framed(s, note, onBoard: true),
        ),
      ),
      // The pass of a claimed hefker meal, over whatever page opened it (Home, a chat, the notifications). On a phone
      // it fills the screen; in a laptop-width window it is a dialog over that page, with the rail beside it.
      GoRoute(
        path: RoutePaths.mealPassPattern,
        pageBuilder: (_, GoRouterState s) => MealPassPage(
          key: s.pageKey,
          offerId: s.pathParameters['id']!,
          frame: (Widget pass) => _framed(s, pass),
        ),
      ),
      GoRoute(path: RoutePaths.settings, pageBuilder: (_, GoRouterState s) => _pushed(s, const SettingsScreen())),
      // (One conversation, "/chats/<id>", is listed under the Chats tab above; its page still opens over the tabs.)
      // The ratings about the signed-in student, opened from their rating on the Account page (and from a "a student
      // rated you" notification). It shows people's ratings only, so it imports neither world.
      GoRoute(
        path: RoutePaths.myRatings,
        pageBuilder: (_, GoRouterState s) => _pushed(s, const RatingsAboutMeScreen()),
      ),
      // The bell's list (slice 4). In the server build it is the server's
      // (features/notifications/data/server_notifications.dart).
      GoRoute(
        path: RoutePaths.notifications,
        // The meals as they stand, handed in: a notice about a meal says where the meal stands now.
        pageBuilder: (_, GoRouterState s) => _pushed(s, NotificationsScreen(askAgainWhen: mealsStandingProvider)),
      ),
      // A listing's own page. `:id` in the address is filled in by go_router; what follows a "?" arrives
      // in `uri.queryParameters` (which card was tapped, and which paper its picture used). The page is handed the
      // Bounty Board's line for the student who posted the listing, "2 students may be looking for this"
      // (features/bounties/presentation/looking_for_this.dart): listings and Looking For requests never import each
      // other, so the page tells the line a listing's id and title and knows nothing more of requests.
      GoRoute(
        path: RoutePaths.listingPattern,
        pageBuilder: (_, GoRouterState s) => _pushed(
          s,
          ListingDetailScreen(
            listingId: s.pathParameters['id']!,
            source: s.uri.queryParameters['from'],
            stockIndex: int.tryParse(s.uri.queryParameters['stock'] ?? ''),
            requestsLine: listingRequestsLine,
          ),
        ),
      ),
      GoRoute(
        path: RoutePaths.listingRowPattern,
        pageBuilder: (_, GoRouterState s) => _pushed(s, ListingRowScreen(rowId: s.pathParameters['rowId']!)),
      ),
      // The post form; "?edit=<id>" opens it filled in with that listing.
      AsksFirstRoute(
        path: RoutePaths.postListing,
        leaveQuietly: signedOut,
        pageBuilder: (_, GoRouterState s) =>
            _pushed(s, PostListingScreen(editingId: s.uri.queryParameters['edit'])),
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
/// What the Looking For form starts on when opened from Home's meals ("?for=meal" or "?for=trade"), or null.
String? _mealStart(GoRouterState s) => switch (s.uri.queryParameters[RoutePaths.mealRequestParam]) {
      'meal' => 'ask',
      'trade' => 'trade',
      _ => null,
    };

/// The Looking For form's meal half (meal_request_page.dart), handed to the form, which may not import the meals.
Widget _mealPage(Widget kindChoice, {required bool trade}) =>
    MealRequestPage(kindChoice: kindChoice, startMode: trade ? MealRequestMode.trade : MealRequestMode.ask);

/// The meals' notes for the Bounty Board, turned into the board's own notes (plain values both ways).
List<Bounty> _mealNotes(WidgetRef ref) => <Bounty>[
      for (final MealBoardEntry e in mealBoardEntries(ref))
        Bounty(
          id: e.id,
          ownerId: e.ownerId,
          ownerName: e.ownerName,
          tenantId: '',
          kind: BountyKind.item,
          title: e.title,
          details: e.details,
          budget: 0,
          postedAt: e.postedAt,
          mealTag: e.tag,
          mealLine: e.line,
          mealStatus: e.status,
          mealDinner: e.dinner,
          mealAction: e.action,
        ),
    ];

void _openMealNote(BuildContext context, WidgetRef ref, Bounty note) => openMealBoardNote(context, ref, note.id);

/// The listing or service [id] as the practice copy's matching reads it, or null when there is none.
PracticeThing? _practiceThing(T Function<T>(ProviderListenable<T>) read, BountyKind kind, String id) {
  if (kind == BountyKind.item) {
    for (final Listing l in read(allListingsProvider)) {
      if (l.id != id) continue;
      return (
        category: topCategoryOf(l, read(categoryCatalogProvider)),
        textParts: listingTextParts(l),
        wordsTitle: l.title,
        isUp: l.isAvailable,
      );
    }
    return null;
  }
  for (final Business b in read(allBusinessesProvider)) {
    if (b.id != id) continue;
    return (
      category: sharedCategoryOf(b),
      textParts: serviceTextParts(b),
      wordsTitle: serviceWords(b),
      isUp: b.isAvailable,
    );
  }
  return null;
}

/// The practice dashboard's way to the demo build's meal menu (features/admin/data/meal_menu_port.dart): the meals'
/// own store (practice_menu_store.dart), in the dashboard's plain values. A college's id is its tenant id here.
class DemoMealMenuDesk implements DemoMealMenuPort {
  const DemoMealMenuDesk(this._read);

  final T Function<T>(ProviderListenable<T> provider) _read;

  PracticeMenu get _menu => _read(practiceMenuProvider.notifier);

  static MealDishMeal _meal(MealType type) => type == MealType.lunch ? MealDishMeal.lunch : MealDishMeal.dinner;

  static MealType _type(MealDishMeal meal) => meal == MealDishMeal.lunch ? MealType.lunch : MealType.dinner;

  static MealDishRow _row(StoredDish d) => MealDishRow(
        id: d.id,
        collegeId: d.tenantId,
        meal: _meal(d.type),
        name: d.name,
        weekdays: d.weekdays,
        active: d.active,
        order: d.order,
      );

  @override
  List<MealDishRow> rows(String collegeId) => <MealDishRow>[for (final StoredDish d in _menu.of(collegeId)) _row(d)];

  @override
  MealDishRow? byId(String id) {
    final StoredDish? d = _menu.byId(id);
    return d == null ? null : _row(d);
  }

  @override
  MealMenuPortAnswer add({
    required String collegeId,
    required MealDishMeal meal,
    required String name,
    required List<int> weekdays,
  }) {
    final ({String? id, String? refusal, String? field}) done =
        _menu.add(tenantId: collegeId, type: _type(meal), name: name, weekdays: weekdays);
    return done.refusal == null
        ? MealMenuPortAnswer.done(done.id)
        : MealMenuPortAnswer.refused(done.refusal!, field: done.field);
  }

  @override
  MealMenuPortAnswer update(String id, {required String name, required List<int> weekdays}) {
    final ({String? refusal, String? field}) done = _menu.update(id, name: name, weekdays: weekdays);
    return done.refusal == null
        ? MealMenuPortAnswer.done(id)
        : MealMenuPortAnswer.refused(done.refusal!, field: done.field);
  }

  @override
  MealMenuPortAnswer setActive(String id, {required bool active}) {
    final String? refusal = _menu.setActive(id, active: active);
    return refusal == null ? MealMenuPortAnswer.done(id) : MealMenuPortAnswer.refused(refusal);
  }

  @override
  MealMenuPortAnswer reorder({
    required String collegeId,
    required MealDishMeal meal,
    required List<String> orderedIds,
  }) {
    final String? refusal = _menu.reorder(tenantId: collegeId, type: _type(meal), orderedIds: orderedIds);
    return refusal == null ? const MealMenuPortAnswer.done() : MealMenuPortAnswer.refused(refusal, field: 'orderedIds');
  }
}

/// The practice copy's listings, services and meals that are gone for good, by id: past the 30 days one is kept after
/// it was taken down (a meal: after its release time), which is when the server deletes it. A post LCM staff delete
/// takes its chats with it, and a Looking For post is kept, as on the server.
final Provider<Set<String>> _goneListingIds = Provider<Set<String>>((Ref ref) {
  final DateTime now = ref.watch(listingsNowProvider);
  return <String>{
    for (final Listing l in ref.watch(allListingsProvider))
      if (l.isPurgedAt(now)) l.id,
  };
});
final Provider<Set<String>> _goneServiceIds = Provider<Set<String>>((Ref ref) {
  final DateTime now = ref.watch(servicesNowProvider);
  return <String>{
    for (final Business b in ref.watch(allBusinessesProvider))
      if (b.isPurgedAt(now)) b.id,
  };
});
final Provider<Set<String>> _goneMealIds = Provider<Set<String>>((Ref ref) {
  final DateTime now = ref.watch(listingsNowProvider);
  // Not the meals the store holds now: it starts empty when the practice clock is moved, which is the one way a day
  // 30 days on is ever reached here.
  ref.watch(practiceMealsProvider);
  return <String>{
    for (final MapEntry<String, DateTime> m in ref.read(practiceMealsProvider.notifier).releases.entries)
      if (!now.isBefore(m.value.add(bookmarkWindow))) m.key,
  };
});

bool _practiceSubjectIsGone(Ref chats, ChatSubject subject) => switch (subject.kind) {
      ChatSubjectKind.item => chats.watch(_goneListingIds).contains(subject.id),
      ChatSubjectKind.service => chats.watch(_goneServiceIds).contains(subject.id),
      ChatSubjectKind.lookingFor => false,
      // Only the meals begin such a chat.
      ChatSubjectKind.other => chats.watch(_goneMealIds).contains(subject.id),
    };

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

/// The practice dashboard's way to the practice copy's majors (features/admin/data/major_port.dart): the accounts' own
/// list, with the students and the listings counted under each name as it is now.
class DemoMajorDesk implements DemoMajorPort {
  const DemoMajorDesk(this._read);

  final T Function<T>(ProviderListenable<T> provider) _read;

  @override
  DemoMajorStore get list => _read(demoMajorStoreProvider.notifier);

  @override
  List<MajorRow> rows({required Set<String> deleted}) {
    final MajorCatalog catalog = _read(majorCatalogProvider);
    final Map<String, String> picks = _read(practiceMajorPicksProvider);
    final DateTime now = _read(demoClockProvider)();
    final Map<String, int> students = <String, int>{};
    for (final Account a in <Account>[
      ...demoPeople,
      for (final StoredAccount s in _read(accountsProvider)) s.account,
    ]) {
      if (deleted.contains(a.id)) continue;
      students.update(catalog.nowCalled(picks[a.id] ?? a.major), (int n) => n + 1, ifAbsent: () => 1);
    }
    final Map<String, int> listings = <String, int>{};
    for (final Listing l in _read(allListingsProvider)) {
      if (l.isPurgedAt(now)) continue;
      for (final String major in l.majors) {
        listings.update(major, (int n) => n + 1, ifAbsent: () => 1);
      }
    }
    return <MajorRow>[
      for (final PracticeMajor m in _read(demoMajorStoreProvider))
        MajorRow(
          id: m.id,
          name: m.name,
          retired: m.major.retired,
          students: students[m.name] ?? 0,
          listings: listings[m.name] ?? 0,
        ),
    ];
  }
}

/// The practice dashboard's way to the posts of the students who can sign in to the demo build
/// (features/admin/data/student_posts_port.dart). It changes them in their own worlds, and tells their owner in the
/// bell in the words the server build uses (features/notifications/data/post_notifications.dart).
///
/// [read] reads a provider: the router's own `ref.read`, or a test's `container.read`.
class DemoStudentPostsDesk implements DemoStudentPostsPort {
  const DemoStudentPostsDesk(this._read);

  final T Function<T>(ProviderListenable<T> provider) _read;

  NotificationsStore get _notes => _read(notificationsStoreProvider.notifier);

  DateTime get _now => _read(demoClockProvider)();

  String _username(String id) {
    for (final StoredAccount stored in _read(accountsProvider)) {
      if (stored.account.id == id) return stored.account.username;
    }
    return demoPersonById(id)?.username ?? id;
  }

  int _chatsAbout(ChatSubjectKind kind, String id) => <String>{
        for (final Conversation c in _read(messagesStoreProvider))
          if (c.subject.kind == kind && c.subject.id == id) c.id,
      }.length;

  Iterable<Listing> get _listings => _read(allListingsProvider)
      .where((Listing l) => !isSimulatedPerson(l.seller.id) && !l.isPurgedAt(_now));

  Iterable<Business> get _services => _read(allBusinessesProvider).where(
        (Business b) =>
            !isSimulatedPerson(b.ownerId) &&
            !b.isPurgedAt(_now) &&
            (b.isAvailable || b.status == BusinessStatus.unlisted),
      );

  Iterable<Bounty> get _requests =>
      _read(allBountiesProvider).where((Bounty b) => !isSimulatedPerson(b.ownerId));

  @override
  List<StudentListing> listings() => <StudentListing>[
        for (final Listing l in _listings)
          (
            id: l.id,
            title: l.title,
            sellerId: l.seller.id,
            sellerUsername: _username(l.seller.id),
            collegeId: l.tenantId,
            sale: switch (l.format) {
              SaleFormat.auction => AdminSaleKind.auction,
              SaleFormat.free => AdminSaleKind.free,
              SaleFormat.priced => AdminSaleKind.priced,
            },
            priceCents: l.format == SaleFormat.priced ? l.price * 100 : null,
            conversations: _chatsAbout(ChatSubjectKind.item, l.id),
            createdAt: l.postedAt,
            unlistedAt: l.removedAt,
            bidCount: l.auction?.bidCount,
            auctionOpen: l.isAvailable && (l.auction?.isLiveAt(_now) ?? false),
          ),
      ];

  @override
  List<StudentService> services() => <StudentService>[
        for (final Business b in _services)
          (
            id: b.id,
            name: b.name,
            ownerId: b.ownerId,
            ownerUsername: _username(b.ownerId),
            collegeId: b.tenantId,
            categorySlug: sharedCategoryOf(b) ?? '',
            categoryName: b.category.label,
            state: b.isAvailable ? ServiceState.available : ServiceState.unlisted,
            conversations: _chatsAbout(ChatSubjectKind.service, b.id),
            // As the owner's business dashboard counts them.
            bookmarks: _read(notificationsStoreProvider)
                .where(
                  (AppNotification n) =>
                      n.recipientId == b.ownerId &&
                      n.kind == NotificationKind.bookmarks &&
                      n.route == RoutePaths.service(b.id),
                )
                .length,
            ratings: _read(demoServiceRatingsProvider).where((DemoServiceRating r) => r.serviceId == b.id).length,
            createdAt: b.createdAt ?? _now,
            unlistedAt: b.unlistedAt,
          ),
      ];

  @override
  List<StudentRequest> requests() => <StudentRequest>[
        for (final Bounty b in _requests)
          (
            id: b.id,
            title: b.title,
            requesterId: b.ownerId,
            requesterUsername: _username(b.ownerId),
            collegeId: b.tenantId,
            categorySlug: b.categoryId ?? '',
            categoryName: bountyCategoryById(_read(allBountyCategoriesProvider), b.categoryId)?.label ?? '',
            budgetCents: b.budget * 100,
            state: switch (b.status) {
              BountyStatus.open => RequestState.open,
              BountyStatus.settled => RequestState.settled,
              BountyStatus.takenDown => RequestState.expired,
            },
            claims: b.claimCount,
            conversations: _chatsAbout(ChatSubjectKind.lookingFor, b.id),
            createdAt: b.postedAt,
            expiresAt: b.expiresAt ?? b.postedAt.add(practiceRequestLife),
          ),
      ];

  /// What the bell needs of the post [id]: whose it is, its title, its page, and whether students can find it now.
  ({String ownerId, String title, String route, NoticePost post, ChatSubjectKind chats, bool up})? _post(
    StudentPostKind kind,
    String id,
  ) {
    switch (kind) {
      case StudentPostKind.listing:
        for (final Listing l in _listings) {
          if (l.id != id) continue;
          return (
            ownerId: l.seller.id,
            title: l.title,
            route: RoutePaths.listing(id),
            post: NoticePost.listing,
            chats: ChatSubjectKind.item,
            up: l.isAvailable,
          );
        }
      case StudentPostKind.service:
        for (final Business b in _services) {
          if (b.id != id) continue;
          return (
            ownerId: b.ownerId,
            title: b.name,
            route: RoutePaths.service(id),
            post: NoticePost.service,
            chats: ChatSubjectKind.service,
            up: b.isAvailable,
          );
        }
      case StudentPostKind.request:
        for (final Bounty b in _requests) {
          if (b.id != id) continue;
          return (
            ownerId: b.ownerId,
            title: b.title,
            route: RoutePaths.bounty(id),
            post: NoticePost.lookingFor,
            chats: ChatSubjectKind.lookingFor,
            up: b.isOpen,
          );
        }
    }
    return null;
  }

  @override
  void takeDown(StudentPostKind kind, String id, {required String byId, required String reason}) {
    final ({String ownerId, String title, String route, NoticePost post, ChatSubjectKind chats, bool up})? it =
        _post(kind, id);
    if (it == null || !it.up) return;
    // A developer who takes down a post of their own knows who did it.
    final bool byOther = it.ownerId != byId;
    switch (kind) {
      case StudentPostKind.listing:
        final Listing l = _listings.firstWhere((Listing l) => l.id == id);
        if (l.auction?.isLiveAt(_now) ?? false) {
          // Nobody bid on it (the dashboard has asked): its auction ends with it.
          _read(practiceAuctionsProvider.notifier).cancelByStaff(id, tellSeller: false, byOther: byOther);
        } else {
          _read(postedListingsProvider.notifier).add(
            l.copyWith(status: ListingStatus.unbrowsable, removedAt: _now, takenDownByStaff: byOther),
          );
        }
      case StudentPostKind.service:
        final Business b = _services.firstWhere((Business b) => b.id == id);
        _read(serviceStoreProvider.notifier).add(
          b.copyWith(status: BusinessStatus.unlisted, unlistedAt: _now, takenDownByStaff: byOther),
        );
      case StudentPostKind.request:
        _read(bountyWritesProvider).closeAsStaff(id);
    }
    if (byOther) {
      _notes.staffTookDown(ownerId: it.ownerId, post: it.post, title: it.title, route: it.route, reason: reason);
    }
  }

  @override
  void putBack(StudentPostKind kind, String id) {
    final String? route = _post(kind, id)?.route;
    if (route == null) return;
    switch (kind) {
      case StudentPostKind.listing:
        _read(postedListingsProvider.notifier).add(_listings.firstWhere((Listing l) => l.id == id).putBack());
      case StudentPostKind.service:
        _read(serviceStoreProvider.notifier).add(
          _services
              .firstWhere((Business b) => b.id == id)
              .copyWith(status: BusinessStatus.available, clearUnlisted: true),
        );
      case StudentPostKind.request:
        return; // the dashboard has no such button: its owner renews it
    }
    _notes.dropStaffTookDown(route);
  }

  @override
  void delete(StudentPostKind kind, String id, {required String byId, String? reason}) {
    final ({String ownerId, String title, String route, NoticePost post, ChatSubjectKind chats, bool up})? it =
        _post(kind, id);
    if (it == null) return;
    // Asked before the notices about the post go with it. The seller of an auction staff canceled knows too: this
    // notice, with its own reason, stands in for the one that goes.
    final bool knew = _read(notificationsStoreProvider).any(
      (AppNotification n) =>
          n.recipientId == it.ownerId && (isStaffTookDown(n, it.route) || isStaffCanceled(n, it.route)),
    );
    switch (kind) {
      case StudentPostKind.listing:
        _read(postedListingsProvider.notifier).remove(id);
      case StudentPostKind.service:
        _read(serviceStoreProvider.notifier).remove(id);
        _read(demoServiceRatingsProvider.notifier).dropService(id);
      case StudentPostKind.request:
        _read(bountyStoreProvider.notifier).remove(id);
    }
    final Set<String> pages = <String>{
      it.route,
      ..._read(messagesStoreProvider.notifier).removeAbout(it.chats, id).map(RoutePaths.chat),
    };
    _notes.drop((AppNotification n) => n.route.isNotEmpty && pages.contains(Uri.parse(n.route).path));
    if ((it.up || knew) && it.ownerId != byId) {
      _notes.staffDeleted(ownerId: it.ownerId, post: it.post, title: it.title, reason: reason);
    }
  }

  @override
  void cancelAuction(String id, {String? sellerReason}) => _read(practiceAuctionsProvider.notifier)
      .cancelByStaff(id, tellSeller: true, sellerReason: sellerReason);

  @override
  void expiryWarningChanged(int days) => _read(practiceExpiryProvider.notifier).warnDaysBefore(days);
}

/// The practice dashboard's way to the demo build's ratings (features/admin/data/ratings_port.dart): a service's from
/// the businesses world (features/businesses/data/demo_service_ratings.dart), a person's from the accounts
/// (features/auth/data/ratings.dart). It translates between their shapes and the dashboard's, and tells a rater when
/// staff removed their rating, with the reason (rule 7, approved 2026-12-14), and the student who reported a rating
/// what staff decided (export F, 2026-12-28): the owner of the rated service, or the rated student.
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
      if (service.reportedBy != null) _tellServiceReporter(service, kept: false);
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
      route: _ratedPage(person),
    );
    if (person.reportedAt != null) notes.ratingReportDecided(reporterId: person.ratedId, kept: false);
  }

  /// The page a rating of a person is about: a sale's, the listing bought; any other, the Looking For post settled.
  static String _ratedPage(Rating r) =>
      r.basis == RatingBasis.sale ? RoutePaths.listing(r.bountyId) : RoutePaths.bounty(r.bountyId);

  void _tellServiceReporter(DemoServiceRating r, {required bool kept}) =>
      _read(notificationsStoreProvider.notifier).ratingReportDecided(
        reporterId: r.reportedBy!,
        kept: kept,
        serviceId: r.serviceId,
        serviceName: _service(r.serviceId)?.name,
      );

  @override
  void restore(String id) {
    final DemoServiceRatingsStore services = _read(demoServiceRatingsProvider.notifier);
    final NotificationsStore notes = _read(notificationsStoreProvider.notifier);
    final DemoServiceRating? service = services.byId(id);
    // Both read before the restore, which clears the report: its reporter reads "kept" in place of "removed".
    if (service != null) {
      services.restore(id);
      if (service.removedAt == null) return;
      notes.takeBackRatingRemoved(
        raterId: service.raterId,
        route: RoutePaths.serviceRatings(service.serviceId),
      );
      if (service.reportedBy == null) return;
      notes.takeBackReportRemoved(
        reporterId: service.reportedBy!,
        removedAt: service.removedAt!,
        serviceId: service.serviceId,
      );
      _tellServiceReporter(service, kept: true);
      return;
    }
    final RatingsStore people = _read(ratingsStoreProvider.notifier);
    final Rating? person = people.byId(id);
    people.restore(id);
    if (person == null || person.removedAt == null) return;
    notes.takeBackRatingRemoved(raterId: person.raterId, route: _ratedPage(person));
    if (person.reportedAt == null) return;
    notes
      ..takeBackReportRemoved(reporterId: person.ratedId, removedAt: person.removedAt!)
      ..ratingReportDecided(reporterId: person.ratedId, kept: true);
  }

  @override
  void keep(String id) {
    final DemoServiceRatingsStore services = _read(demoServiceRatingsProvider.notifier);
    final DemoServiceRating? service = services.byId(id);
    if (service != null) {
      services.keep(id);
      if (service.reportedBy != null) _tellServiceReporter(service, kept: true);
      return;
    }
    final RatingsStore people = _read(ratingsStoreProvider.notifier);
    final Rating? person = people.byId(id);
    people.keep(id);
    if (person?.reportedAt != null) {
      _read(notificationsStoreProvider.notifier).ratingReportDecided(reporterId: person!.ratedId, kept: true);
    }
  }

  @override
  void spotlightRuleChanged(int value) => _read(spotlightMinRatingsProvider.notifier).set(value);
}
