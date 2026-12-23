// The shell: the frame every tab screen sits inside. A glass header across the top (account, the page's name,
// settings) and a floating glass tab bar at the bottom, with the current tab's page scrolling under both.
//
// The header follows the whiteboard: account top-left, the title in the middle, the gear top-right; since slice 4 a
// bell sits beside the gear, with the count of new notifications (SRS 3.3, 3.5). The bottom
// follows the SRS (changed by the SRS, 2026-10-25): five tabs - Services, Looking For, Home, Chats,
// Bookmarks - and,
// on Services, Looking For and Home, the round "+" beside them that opens that tab's form (SRS 3.2; [shellPostDoors]). Spec 4.0; the order and its
// reasons are in docs/srs-conformance-plan.md, section 2.2.
//
// IN A LAPTOP-WIDTH WINDOW the shell draws the students' laptop frame instead (student_frame.dart): a rail down the
// left holds the five tabs and what the header held (the bell, Settings, the account disc), and the current tab's
// page has the room beside it. No glass header, no tab bar, no round "+": Home shows "Post a listing" as a button
// on its own bar. The same tabs, the same pages and the same counts; only the drawing differs. When the student hides
// the rail, the frame shows the phone's tab bar at the bottom instead (student_frame.dart).
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../backend/browser_window.dart';
import '../glass/glass.dart';
import '../glass/lcm_glass.dart';
import '../theme/app_tokens.dart';
import '../widgets/account_avatar.dart';
import '../widgets/chrome_backing.dart';
import '../widgets/corkboard/post_card.dart';
import '../widgets/dashboard/dashboard_layout.dart';
import '../widgets/haptics.dart';
import '../widgets/tab_page.dart';
import 'route_paths.dart';
import 'student_frame.dart';

/// One tab: the word under its icon, the page's name in the title pill, its two icons, and which room its page
/// is in.
typedef ShellTab = ({String label, String title, IconData icon, IconData activeIcon, GlassScheme scheme});

/// The tabs in the order the bar shows them. The index of each entry matches the branch order in
/// app_router.dart. The two corkboard pages (Services, Bounties) sit together on the blue board, left of Home, so
/// the colours cross-fade once, when you cross Home; the two personal pages (Chats, Bookmarks) sit on the right.
const List<ShellTab> shellTabs = <ShellTab>[
  (
    label: 'Services',
    title: 'Service Hub',
    icon: AppIcons.servicesOff,
    activeIcon: AppIcons.servicesOn,
    scheme: GlassScheme.board,
  ),
  (
    // The rail's word too (round 6 G1: he wants the two menus to say the same). The page keeps "Bounty Board".
    label: 'Looking For',
    title: 'Bounty Board',
    icon: AppIcons.bountiesOff,
    activeIcon: AppIcons.bountiesOn,
    scheme: GlassScheme.board,
  ),
  (label: 'Home', title: 'Home', icon: AppIcons.homeOff, activeIcon: AppIcons.homeOn, scheme: GlassScheme.light),
  (
    label: 'Chats',
    title: 'Chat Archives',
    icon: AppIcons.chatsOff,
    activeIcon: AppIcons.chatsOn,
    scheme: GlassScheme.light,
  ),
  (
    label: 'Bookmarks',
    title: 'Bookmarks',
    icon: AppIcons.savedOff,
    activeIcon: AppIcons.savedOn,
    scheme: GlassScheme.light,
  ),
];

/// THE POST BUTTON: a round glass "+" beside the tab bar that opens the form of the tab it is on, the same page the
/// tab's own buttons open. By the tab's place in [shellTabs]; [label] is what those buttons say, spoken here.
///
/// On Home because the SRS says so (SRS 3.2, Posting an item: "the '+' button on the bottom right of the home page"),
/// and on the two boards since 2026-12-23 (the owner). Chats and Bookmarks have nothing to post, so none. It sits in the
/// strip the tab bar already covers, so nothing floats over a card (spec 8, rule 6).
const Map<int, ({String label, String route})> shellPostDoors = <int, ({String label, String route})>{
  0: (label: createServiceWords, route: RoutePaths.newService),
  1: (label: postRequestWords, route: RoutePaths.newBounty),
  2: (label: postListingWords, route: RoutePaths.postListing),
};

/// Which tab carries the count of unread messages: Chats (SRS 3.5; slice 4).
const int chatsTabIndex = 3;

/// Which rail spot each tab is, in [shellTabs]' order (the rail lists Home first; the branches stay as they are).
const List<RailSpot> shellTabSpots = <RailSpot>[
  RailSpot.services,
  RailSpot.bounties,
  RailSpot.home,
  RailSpot.chats,
  RailSpot.bookmarks,
];

/// go_router builds this once and hands it the [navigationShell]: the widget that holds all five tabs' pages
/// (each tab keeps its own page stack, so switching tabs does not lose your place).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    required this.navigationShell,
    required this.accountInitials,
    this.accountPhoto,
    this.chatsBadge = 0,
    this.notificationsBadge = 0,
    super.key,
  });

  final StatefulNavigationShell navigationShell;

  /// The letters on the account disc, and the profile picture that replaces them when there is one. The router
  /// works both out from who is signed in, so this file never has to import the sign-in feature.
  final String accountInitials;
  final Uint8List? accountPhoto;

  /// The count on the Chats tab (unread messages) and on the bell (new notifications). The router works them out,
  /// so the shell imports no feature (slice 4; SRS 3.3, 3.5).
  final int chatsBadge;
  final int notificationsBadge;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  /// Keeps the tabs' pages (and where each was scrolled to) when the window is dragged across the laptop width and
  /// they move between the phone's frame and the laptop's.
  final GlobalKey _pages = GlobalKey(debugLabel: 'shell-pages');

  StatefulNavigationShell get navigationShell => widget.navigationShell;
  String get accountInitials => widget.accountInitials;
  Uint8List? get accountPhoto => widget.accountPhoto;
  int get chatsBadge => widget.chatsBadge;
  int get notificationsBadge => widget.notificationsBadge;

  void _selectTab(WidgetRef ref, int index) {
    playHaptic(ref, Haptic.selection);
    // Tapping the tab you are already on takes that tab back to its first page.
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  /// A line of the laptop's rail was pressed: a tab changes tab, as the tab bar does; the three at its foot open
  /// their page over the tabs, as the header's buttons do (student_frame.dart, [openRailFoot]).
  void _railGo(RailSpot spot) {
    if (spot.isTab) {
      _selectTab(ref, shellTabSpots.indexOf(spot));
    } else {
      openRailFoot(context, spot);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ShellTab current = shellTabs[navigationShell.currentIndex];
    final bool still = MediaQuery.disableAnimationsOf(context);
    final bool desk = isDesktopWidth(context);
    final double barGap = ref.watch(floatingAddressBubbleProvider)
        ? AppMetrics.tabBarBottomGapInBrowserTab
        : AppMetrics.tabBarBottomGap;

    // TweenAnimationBuilder glides a number to a new target whenever the target changes. Here the number is
    // "how far into the board's colours are we": 0 on a light page, 1 on Services and Bounties. Everything that changes
    // between the two rooms (the background, the glass tint, the icon colours) is mixed from that one number,
    // so they all cross-fade together.
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: current.scheme == GlassScheme.board ? 1 : 0),
      duration: still ? AppMotion.reduced : AppMotion.move,
      curve: AppMotion.moveCurve,
      child: KeyedSubtree(key: _pages, child: navigationShell),
      builder: (BuildContext context, double boardAmount, Widget? pages) {
        if (desk) {
          // The laptop's frame: the rail, and the tabs' pages on the same ground the phone gives them (the pale
          // page, with the board's wall fading in over it on Services and Bounties).
          return StudentFrame(
            selected: shellTabSpots[navigationShell.currentIndex],
            onGo: _railGo,
            accountInitials: accountInitials,
            accountPhoto: accountPhoto,
            chatsBadge: chatsBadge,
            notificationsBadge: notificationsBadge,
            boardAmount: boardAmount,
            // With the rail hidden, the phone's own tab bar (the same five, words and selected tab), built at a
            // phone's width. No round "+": Home shows "Post a listing" on its bar.
            glassBar: (BuildContext context) => shellGlassBar(
              context,
              selectedIndex: navigationShell.currentIndex,
              chatsBadge: chatsBadge,
              boardAmount: boardAmount,
              onTabSelected: (int index) => _selectTab(ref, index),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[_ShellBackground(boardAmount: boardAmount), pages!],
            ),
          );
        }
        return GlassScaffold(
          backgroundColor: Color.lerp(AppColors.canvas, AppBoard.wallTop, boardAmount),
          background: _ShellBackground(boardAmount: boardAmount),
          // Dark clock and battery icons on a light page, light ones over the dark wall.
          statusBarStyle: boardAmount > 0.5 ? GlassStatusBarStyle.light : GlassStatusBarStyle.dark,
          // The package's own edge fade is long and washes out what the glass should bend. LCM's soft backing
          // (core/widgets/chrome_backing.dart) is laid by each tab's page frame instead (core/widgets/tab_page.dart),
          // because only the page knows how deep its header goes: it has to sit under Home's search row too.
          edgeFade: false,
          // A search field must not shove the tab bar up when the keyboard opens.
          resizeToAvoidBottomInset: false,
          appBar: LcmGlassHeader(
            title: current.title,
            boardAmount: boardAmount,
            // Debug builds only: hold the title to open the glass lab, where glass is measured.
            onTitleLongPress: kDebugMode ? () => context.push(RoutePaths.debugGlass) : null,
            leading: LcmGlassIconButton(
              key: const Key('shell-account'),
              label: 'Account',
              boardAmount: boardAmount,
              onPressed: () => context.push(RoutePaths.account),
              child: AccountAvatar(
                initials: accountInitials,
                photo: accountPhoto,
                hero: true,
                boardAmount: boardAmount,
              ),
            ),
            // The bell (slice 4: the list of notifications, with the count of new ones) beside the gear.
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                LcmGlassIconButton(
                  key: const Key('shell-notifications'),
                  label: notificationsBadge > 0 ? 'Notifications, $notificationsBadge new' : 'Notifications',
                  icon: notificationsBadge > 0 ? AppIcons.notificationsOn : AppIcons.notifications,
                  badge: notificationsBadge,
                  boardAmount: boardAmount,
                  onPressed: () => context.push(RoutePaths.notifications),
                ),
                const SizedBox(width: AppSpace.s8),
                LcmGlassIconButton(
                  key: const Key('shell-settings'),
                  label: 'Settings',
                  icon: AppIcons.settings,
                  boardAmount: boardAmount,
                  onPressed: () => context.push(RoutePaths.settings),
                ),
              ],
            ),
          ),
          bottomBar: _ShellBottomBar(
            postLabel: shellPostDoors[navigationShell.currentIndex]?.label,
            boardAmount: boardAmount,
            onPost: () {
              final String? form = shellPostDoors[navigationShell.currentIndex]?.route;
              if (form == null) return;
              playHaptic(ref, Haptic.selection);
              context.push(form);
            },
            tabBar: LcmGlassTabBar(
              key: const Key('shell-tab-bar'),
              // The widest a label may be drawn, which decides the one size all five share.
              labelRoom: _tabLabelRoom(context),
              tabs: <LcmTab>[
                for (int i = 0; i < shellTabs.length; i++)
                  LcmTab(
                    name: shellTabSpots[i].name,
                    label: shellTabs[i].label,
                    icon: shellTabs[i].icon,
                    activeIcon: shellTabs[i].activeIcon,
                    badge: i == chatsTabIndex ? chatsBadge : 0,
                  ),
              ],
              selectedIndex: navigationShell.currentIndex,
              onTabSelected: (int index) => _selectTab(ref, index),
              boardAmount: boardAmount,
              bottomGap: barGap,
            ),
          ),
          body: TabBarGap(gap: barGap, child: pages!),
        );
      },
    );
  }
}

/// The phone's glass tab bar as the laptop shows it while the rail is hidden: the same five, words and selected tab.
/// The tabs' own frame hands it in, and so does a page opened over the tabs that IS a tab on a laptop (a conversation
/// open in Chat Archives' two panes, app_router.dart).
Widget shellGlassBar(
  BuildContext context, {
  required int selectedIndex,
  required int chatsBadge,
  required double boardAmount,
  required ValueChanged<int> onTabSelected,
}) =>
    LcmGlassTabBar(
      key: const Key('shell-tab-bar'),
      labelRoom: _tabLabelRoom(context),
      tabs: <LcmTab>[
        for (int i = 0; i < shellTabs.length; i++)
          LcmTab(
            name: shellTabSpots[i].name,
            label: shellTabs[i].label,
            icon: shellTabs[i].icon,
            activeIcon: shellTabs[i].activeIcon,
            badge: i == chatsTabIndex ? chatsBadge : 0,
          ),
      ],
      selectedIndex: selectedIndex,
      onTabSelected: onTabSelected,
      boardAmount: boardAmount,
    );

/// The widest a tab label may be drawn on this screen. The longest label ("Looking For") is drawn exactly this wide
/// when it would otherwise be wider, and the other four share its size (`fitTabLabels` in glass_bar.dart).
///
/// A label is tight in three places, and the smallest answer counts:
///   SELECTED, on the bar at its full width (the screen less 20 on each side). The label has to sit inside its
///   pill, which is a fifth of the bar less the 4 it stops short of each edge, with air on both sides.
///   BESIDE THE POST BUTTON, which with its gap narrows the bar (on Services, Looking For and Home). Five labels stand
///   side by side, each in a slot at least as wide as itself, with air between the row and both of the bar's round ends.
///   SELECTED ON THE NARROWED BAR ("Looking For" itself, since 2026-12-23): inside its pill, which is nearly the whole
///   fifth there ([narrowPillWidth]), with the little air its squarer corners leave it.
/// On the 440-wide reference phone "Looking For" then fits at about 10.2 points; on a 393-wide iPhone at about 8.4.
double _tabLabelRoom(BuildContext context) {
  final double bar = MediaQuery.sizeOf(context).width - 2 * AppMetrics.tabBarSideInset;
  final double inPill = bar / shellTabs.length - 2 * AppMetrics.tabPillInset - 2 * AppMetrics.tabLabelPillAir;
  final double narrowed = bar - AppCards.postButton - AppCards.postButtonGap;
  final double besideButton = (narrowed - 2 * AppMetrics.tabBarEndAir) / shellTabs.length;
  final double inNarrowPill = narrowPillWidth(narrowed, shellTabs.length) - 2 * AppMetrics.tabLabelNarrowPillAir;
  return math.min(inPill, math.min(besideButton, inNarrowPill));
}

/// The bottom of the shell: the tab bar, and beside it (on the tabs with a form) the round Post button.
///
/// When the Post button is showing, the tab bar gives up 72 points on its right: the button's 64 and a gap of 8
/// (spec 4.0). Nothing floats over a card: the button lives in the same strip the tab bar already covers. The
/// narrowed bar sets the other four labels clear of its round ends and of the selected tab's pill (`tabLabelShifts` in
/// glass_bar.dart); the bar sees its own width, so that follows `amount` by itself.
class _ShellBottomBar extends StatelessWidget implements PreferredSizeWidget {
  const _ShellBottomBar({
    required this.tabBar,
    required this.postLabel,
    required this.boardAmount,
    required this.onPost,
  });

  final LcmGlassTabBar tabBar;

  /// What the Post button opens, spoken; null on a tab that has none.
  final String? postLabel;
  final double boardAmount;
  final VoidCallback onPost;

  @override
  Size get preferredSize => tabBar.preferredSize;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    // `amount` glides from 0 (no button, full-width tab bar) to 1 (button shown, tab bar narrowed).
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: postLabel != null ? 1 : 0),
      duration: still ? Duration.zero : AppMotion.move,
      curve: AppMotion.moveCurve,
      builder: (BuildContext context, double amount, Widget? _) {
        return Stack(
          alignment: Alignment.bottomCenter,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.only(right: amount * (AppCards.postButton + AppCards.postButtonGap)),
              child: tabBar,
            ),
            // The button grows from nothing instead of fading in: glass is drawn fully or not at all, so a
            // half-faded piece of glass would flicker.
            if (amount > 0)
              Positioned(
                right: AppMetrics.tabBarSideInset,
                bottom: tabBar.bottomGap,
                child: IgnorePointer(
                  ignoring: amount < 1,
                  child: Transform.scale(
                    scale: amount,
                    child: LcmGlassIconButton(
                      key: const Key('shell-post'),
                      // (Shrinking away on a tab with none, it cannot be pressed and says nothing.)
                      label: postLabel ?? '',
                      size: AppCards.postButton,
                      tier: GlassTier.chrome,
                      boardAmount: boardAmount,
                      onPressed: onPost,
                      // The "+" is Lander blue: one of the few places the accent rules allow a blue icon. On the
                      // boards' dark glass it is white, as every icon there is.
                      child: Icon(
                        AppIcons.add,
                        size: AppSpace.s32,
                        color: Color.lerp(AppColors.brandBlue, AppColors.white, boardAmount),
                      ),
                    ),
                  ),
                ),
              ),
            // Over Safari's address bubble the page ends 4 under the bar, before the bar's shadow has faded, and the
            // shadow was cut in a straight line there. In those 4 points it fades into the page's own colour, which
            // Safari's strip goes on with.
            if (tabBar.bottomGap < AppMetrics.tabBarBottomGap)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: tabBar.bottomGap,
                child: IgnorePointer(child: _ShadowEnd(ground: ChromeBacking.bottomPageColour(boardAmount))),
              ),
          ],
        );
      },
    );
  }
}

/// Fades what is under it into [ground], from nothing at its top to all of it a point above its bottom edge.
class _ShadowEnd extends StatelessWidget {
  const _ShadowEnd({required this.ground});

  final Color ground;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: const Key('tab-bar-shadow-end'),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[AppColors.clearOf(ground), ground, ground],
        stops: const <double>[0, 0.75, 1],
      ),
    ),
  );
}

/// What is behind every tab page: the pale canvas, with the corkboard's dark wall fading in over it on the two board
/// pages (Services and Bounties).
class _ShellBackground extends StatelessWidget {
  const _ShellBackground({required this.boardAmount});

  final double boardAmount;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        const ColoredBox(color: AppColors.canvas),
        if (boardAmount > 0)
          Opacity(
            opacity: boardAmount,
            child: const DecoratedBox(decoration: BoxDecoration(gradient: AppBoard.wall)),
          ),
      ],
    );
  }
}
