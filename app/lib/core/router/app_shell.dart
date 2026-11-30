// The shell: the frame every tab screen sits inside. A glass header across the top (account, the page's name,
// settings) and a floating glass tab bar at the bottom, with the current tab's page scrolling under both.
//
// The header follows the whiteboard: account top-left, the title in the middle, the gear top-right; since slice 4 a
// bell sits beside the gear, with the count of new notifications (SRS 3.3, 3.5). The bottom
// follows the SRS (changed by the SRS, 2026-10-25): five tabs - Services, Bounties, Home, Chats, Bookmarks - and,
// on Home, the round "+" beside them that opens the post-a-listing form (SRS 3.2). Spec 4.0; the order and its
// reasons are in docs/srs-conformance-plan.md, section 2.2.
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../glass/glass.dart';
import '../glass/lcm_glass.dart';
import '../theme/app_tokens.dart';
import '../widgets/account_avatar.dart';
import '../widgets/haptics.dart';
import 'route_paths.dart';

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
    label: 'Bounties',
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

/// THE POST BUTTON: a round glass "+" beside the tab bar, on Home only, that opens the post-a-listing form.
///
/// ON, BECAUSE THE SRS SAYS SO (SRS 3.2, Posting an item: "the '+' button on the bottom right of the home page";
/// it settles design spec section 10, question 1, 2026-10-25). It sits in the strip the tab bar already covers,
/// so nothing floats over a card (spec 8, rule 6). "Post a listing" on the Account page opens the same form.
const bool showPostButtonOnHome = true;

/// Which tab the Post button belongs to: Home, the middle entry of [shellTabs].
const int postButtonTabIndex = 2;

/// Which tab carries the count of unread messages: Chats (SRS 3.5; slice 4).
const int chatsTabIndex = 3;

/// go_router builds this once and hands it the [navigationShell]: the widget that holds all five tabs' pages
/// (each tab keeps its own page stack, so switching tabs does not lose your place).
class AppShell extends ConsumerWidget {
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

  void _selectTab(WidgetRef ref, int index) {
    playHaptic(ref, Haptic.selection);
    // Tapping the tab you are already on takes that tab back to its first page.
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ShellTab current = shellTabs[navigationShell.currentIndex];
    final bool still = MediaQuery.disableAnimationsOf(context);

    // TweenAnimationBuilder glides a number to a new target whenever the target changes. Here the number is
    // "how far into the board's colours are we": 0 on a light page, 1 on Services and Bounties. Everything that changes
    // between the two rooms (the background, the glass tint, the icon colours) is mixed from that one number,
    // so they all cross-fade together.
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: current.scheme == GlassScheme.board ? 1 : 0),
      duration: still ? AppMotion.reduced : AppMotion.move,
      curve: AppMotion.moveCurve,
      child: navigationShell,
      builder: (BuildContext context, double boardAmount, Widget? pages) {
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
            showPost: showPostButtonOnHome && navigationShell.currentIndex == postButtonTabIndex,
            boardAmount: boardAmount,
            onPost: () {
              playHaptic(ref, Haptic.selection);
              context.push(RoutePaths.postListing);
            },
            tabBar: LcmGlassTabBar(
              key: const Key('shell-tab-bar'),
              // Each label's room on the bar at its narrowest (Home, beside the Post button): a fifth of the pill,
              // less the package's row padding and a point on each side so neighbouring labels never touch.
              labelRoom: (_narrowestPill(context) - 2 * AppMetrics.tabBarRowPadding) / shellTabs.length - AppSpace.s2,
              tabs: <LcmTab>[
                for (int i = 0; i < shellTabs.length; i++)
                  LcmTab(
                    label: shellTabs[i].label,
                    icon: shellTabs[i].icon,
                    activeIcon: shellTabs[i].activeIcon,
                    badge: i == chatsTabIndex ? chatsBadge : 0,
                  ),
              ],
              selectedIndex: navigationShell.currentIndex,
              onTabSelected: (int index) => _selectTab(ref, index),
              boardAmount: boardAmount,
            ),
          ),
          body: pages!,
        );
      },
    );
  }
}

/// How wide the tab bar's pill is at its narrowest: the screen less 20 on each side, less the Post button and its
/// gap when the button is switched on.
double _narrowestPill(BuildContext context) =>
    MediaQuery.sizeOf(context).width -
    2 * AppMetrics.tabBarSideInset -
    (showPostButtonOnHome ? AppCards.postButton + AppCards.postButtonGap : 0);

/// The bottom of the shell: the tab bar, and beside it (on Home) the round Post button.
///
/// When the Post button is showing, the tab bar gives up 72 points on its right: the button's 64 and a gap of 8
/// (spec 4.0). Nothing floats over a card: the button lives in the same strip the tab bar already covers.
class _ShellBottomBar extends StatelessWidget implements PreferredSizeWidget {
  const _ShellBottomBar({
    required this.tabBar,
    required this.showPost,
    required this.boardAmount,
    required this.onPost,
  });

  final LcmGlassTabBar tabBar;
  final bool showPost;
  final double boardAmount;
  final VoidCallback onPost;

  @override
  Size get preferredSize => tabBar.preferredSize;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    // `amount` glides from 0 (no button, full-width tab bar) to 1 (button shown, tab bar narrowed).
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: showPost ? 1 : 0),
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
                bottom: AppMetrics.tabBarBottomGap,
                child: IgnorePointer(
                  ignoring: amount < 1,
                  child: Transform.scale(
                    scale: amount,
                    child: LcmGlassIconButton(
                      key: const Key('shell-post'),
                      label: 'Post a listing',
                      size: AppCards.postButton,
                      tier: GlassTier.chrome,
                      boardAmount: boardAmount,
                      onPressed: onPost,
                      // The "+" is Lander blue: one of the few places the accent rules allow a blue icon.
                      child: const Icon(AppIcons.add, size: AppSpace.s32, color: AppColors.brandBlue),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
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
