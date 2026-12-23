// THE STUDENTS' LAPTOP FRAME: what every signed-in student page sits in when the window is a laptop's (from
// [AppDesk.from] points wide). A rail down the left takes the place of the phone's glass header and floating tab
// bar, and the page has the room beside it. Below that width nothing here draws: the phone layout is untouched.
//
//   ┌─────────────────┬─────────────────────────────────────────────────────┐
//   │ LCM.            │                                                     │
//   │                 │   the page (a tab's page, or a page opened over     │
//   │ Home            │   it), drawn as a desk page:                        │
//   │ Service Hub     │   core/widgets/student_desk.dart                    │
//   │ Bounty Board    │                                                     │
//   │ Chat Archives 2 │                                                     │
//   │ Bookmarks       │                                                     │
//   │                 │                                                     │
//   │ ──────────────  │                                                     │
//   │ Notifications 3 │                                                     │
//   │ Settings        │                                                     │
//   │ Account         │                                                     │
//   └─────────────────┴─────────────────────────────────────────────────────┘
//
// THE RAIL ([StudentRail]). LCM's mark; the five tabs with icon and name (from [AppDesk.railWideFrom] wide) or icon
// alone with the name in a tooltip (narrower); the unread count on Chats; and at its foot what the phone's header
// holds: the bell with its count, Settings, and the account disc. The place you are in is a solid pill. It is the
// dashboards' rail in look (white, a hairline at its right, a Lander-blue pill) and is built from the same pressable
// piece (DeskPressable: hover, Tab, Enter, a focus ring). On the two board pages, Services and Bounties, the school
// colours swap places exactly as the phone's tab bar swaps them: the rail turns the board's deep blue and the pill
// white ([StudentRail.boardAmount] cross-fades it as the shell cross-fades the wall behind the page).
//
// ONE PLACE, ONE NAME. A line of the rail says what its page says on its bar ("Chat Archives", "Service Hub"),
// because here the two are side by side. One exception, Benny's (2026-12-20): the Bounty Board's line says "Looking
// For", while its page keeps the name "Bounty Board". (The phone's tab bar says "Looking For" too, since 2026-12-21,
// and keeps its short words "Chats" and "Services": there the word and the page's title are never both in view.)
//
// WHERE THE MARK IS, AND THE RAIL'S COLOURS ([railLookInStack]). The rail of a page opened over the tabs keeps
// marking the place it was opened FROM: a listing opened from Bookmarks marks Bookmarks, one opened from a chat marks
// Chat Archives, the Edit page opened from Account marks Account. Only a page that IS a place on the rail marks
// itself (Notifications, Settings, Account and its pages, a conversation). The rail's COLOURS are the page's own,
// whatever was open before it: every page on the page colour (Account, Settings, a form, a listing) has the white
// rail, even when it was opened over the Service Hub or the Bounty Board. Only a service's page and a Looking For
// post, which lie over the page that opened them (dimmed), take the colours of that page: the board's blue over a
// board, white over a light page (Account's My services, Bookmarks, Home). (Until 2026-12-15 every page kept the
// colours of the TAB under it, so Account opened from the Bounty Board stayed navy, and a service opened from
// Account over the Service Hub turned navy.) A page opened by its address alone (a pasted link, a reload) has nothing
// under it: it marks the tab it belongs to ([railSpotForPath]) and takes its own ground's colours.
//
// THE THREE AT THE RAIL'S FOOT SWITCH ([openRailFoot]). Notifications, Settings and Account are three doors to one
// room over whatever you were on: the first opens over the page, and going from one to another REPLACES it (the same
// page changes in place, no fade, and the browser's history keeps one entry for it), together with anything that
// was opened from it. So there is never a pile of them to back out of: one Back returns to the page you were on.
//
// HOW THE RAIL STAYS ON EVERY PAGE, AND WHY THIS WAY. A page opened over the tabs (a listing, Account, a form) is a
// separate route on the app's one page stack, above the shell, exactly as on the phone. Nothing about the routes was
// changed for the laptop: the same addresses, the same stack, the same `push` and `go`. So reloading on any address,
// a pasted link, and the browser's Back and Forward work as they did. What changed is only what each route DRAWS:
//
//   1. The shell (app_shell.dart) draws [StudentFrame] around the tabs' pages in place of its glass header and tab
//      bar.
//   2. Every page opened over the tabs is wrapped in a [StudentFrame] of its own by the router (app_router.dart,
//      `_framed`). Each has its own rail, and all the rails are the same picture in the same place.
//   3. At laptop width such a page arrives by fading in over the page under it ([PushedRoutePage]), and nothing
//      slides. Two identical rails cross-fading are a rail that stays still, so the navigation never leaves the
//      screen. On a phone the very same page object makes the iPhone's sliding route, as before.
//
// The other way would have been to move every pushed page inside one shared frame (a go_router ShellRoute around
// everything). That draws one rail, but it moves every pushed page of the PHONE build onto a different navigator,
// under the glass that has already once failed when its route was re-wrapped (StillPage, app_router.dart). Wrapping
// what each route draws leaves the phone's stack exactly as it is, which is the smaller risk.
//
// HOW A PAGE OPTS IN (three steps, for the next person):
//   1. In app_router.dart, give its route `_pushed(state, child)` (framed, and quiet at laptop width) where it had
//      `_slideIn(state, child)`. Every student route already has it.
//   2. Build the screen on [PushedPage] or [TabPage] (core/widgets). Inside the frame they draw themselves as a
//      [StudentDeskPage]: a back control and the title on a bar, the content kept to [AppDesk.maxContent] and
//      centred. A screen with a scaffold of its own asks `StudentDesk.of(context)` and returns a [StudentDeskPage]
//      (or anything else) when it is true.
//   3. Lay the inside out for the room it is given (a LayoutBuilder, or [DeskSliverGrid]), never for the window's
//      width: the rail has taken part of the window. Open sheets as dialogs (`isDesktopWidth` + `showDeskDialog`).
//
// The staff, developer and business dashboards are not framed: they have their own rail (DeskShell). Nor are the
// sign-in screen and the wizard. An admin who opens Settings or a service's page gets no students' rail either
// ([StudentFrame.show]).
//
// THE KEYBOARD. Every line of the rail is a stop for Tab, top to bottom, with a focus ring while the keyboard is in
// use (bright blue; the flame on the board's deep blue), and Enter or Space goes there. On a page opened over the
// tabs Tab goes down the rail first and then through the page. On a tab's own page the page's bar comes first (a
// tab's page is a page stack of its own inside the frame, and the keyboard starts inside the stack in front), and
// the rail straight after it. Tab visits only what is on screen: the four tabs that are not showing are kept alive
// under the one that is, and the keyboard is shut out of them (tab_transition.dart).
//
// HIDING THE RAIL ([railHiddenProvider], 2026-12-20). A grip is set into the rail's right edge near the middle of its
// height ([_RailGrip]): it hides the rail, which slides out to the left, and the page takes the whole width. The same
// grip then waits at the window's left edge, at the same height, on every page, and brings the rail back. (Benny chose
// it on 2026-12-22, after trying it across the whole site.)
// While the rail is hidden the phone's glass tab bar floats at the bottom of the window, at a phone's width, on the
// tabs' pages (where the phone shows it: not on a page opened over the tabs), and the page's bar carries what the
// phone's header holds: the bell, Settings and the account disc ([DeskFloatingBar]). The pages keep their laptop
// layouts; only the way around changes. The choice is kept on this device, as the Haptics switch is. Below the laptop
// width none of this exists.
//
// This file imports no feature: the router works out who is signed in and the two counts, and hands them in.
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show ViewFocusDirection, ViewFocusEvent, ViewFocusState;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart' show BoxHitTestResult, RenderProxyBox;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../storage/preferences.dart';
import '../theme/app_tokens.dart';
import '../widgets/account_avatar.dart';
import '../widgets/brand_logo.dart';
import '../widgets/count_badge.dart';
import '../widgets/dashboard/dashboard_desktop_parts.dart';
import '../widgets/dashboard/dashboard_layout.dart';
import '../widgets/discard_changes.dart';
import '../widgets/student_desk.dart';
import 'route_paths.dart';

/// A place the rail can take you, and can mark as where you are.
enum RailSpot {
  home('Home', RoutePaths.home, AppIcons.homeOff, AppIcons.homeOn),
  services('Service Hub', RoutePaths.services, AppIcons.servicesOff, AppIcons.servicesOn),
  // The rail and the glass tab bar say "Looking For" (Benny, 2026-12-20 and 21); the page itself keeps its name,
  // "Bounty Board".
  bounties('Looking For', RoutePaths.bounties, AppIcons.bountiesOff, AppIcons.bountiesOn),
  chats('Chat Archives', RoutePaths.chats, AppIcons.chatsOff, AppIcons.chatsOn),
  bookmarks('Bookmarks', RoutePaths.bookmarks, AppIcons.savedOff, AppIcons.savedOn),
  notifications('Notifications', RoutePaths.notifications, AppIcons.notifications, AppIcons.notificationsOn),
  settings('Settings', RoutePaths.settings, AppIcons.settings, AppIcons.settings),
  account('Account', RoutePaths.account, AppIcons.username, AppIcons.demoPerson);

  const RailSpot(this.label, this.path, this.icon, this.activeIcon);

  /// The name on its line: the name its page gives itself on its bar (a tab's is its `title` in app_shell.dart's
  /// `shellTabs`; a test holds the two together).
  final String label;

  /// The address the spot opens.
  final String path;
  final IconData icon;
  final IconData activeIcon;

  /// True for the five tabs; false for the three at the rail's foot, which open a page over the tabs.
  bool get isTab => index <= bookmarks.index;

  /// True for the two tabs on the blue board (Services, Bounties), where the rail takes the board's colours.
  bool get isBoard => this == services || this == bounties;

  /// The tabs, top to bottom. Home first: a rail is read from the top, where the phone's bar has Home in the middle
  /// for the thumb.
  static const List<RailSpot> tabs = <RailSpot>[home, services, bounties, chats, bookmarks];

  /// The three at the rail's foot: what the phone's header holds.
  static const List<RailSpot> foot = <RailSpot>[notifications, settings, account];
}

/// Where the rail's hidden-or-shown choice is kept on this device.
const String railHiddenKey = 'lcm.layout.rail_hidden';

/// Whether the student hid the rail (the grip on its edge). Shown until they hide it; kept across reloads on this
/// device, the way the Haptics switch is (core/widgets/haptics.dart).
class RailHiddenNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(railHiddenKey) ?? false;

  void set({required bool hidden}) {
    unawaited(ref.read(sharedPreferencesProvider).setBool(railHiddenKey, hidden));
    state = hidden;
  }
}

final NotifierProvider<RailHiddenNotifier, bool> railHiddenProvider =
    NotifierProvider<RailHiddenNotifier, bool>(RailHiddenNotifier.new);

/// True when [path] (an address without its "?...") is [start] or a page under it ("/account/ratings" under
/// "/account").
bool _under(String path, String start) => path == start || path.startsWith('$start/');

/// The spot the page at [path] IS, wherever it was opened from, or null for a page that is no place on the rail: the
/// rail's own pages (Notifications, Settings, Account and the ratings about you) and a conversation, which is Chat
/// Archives with that chat open.
RailSpot? _ownRailSpot(String path) {
  if (_under(path, RoutePaths.account)) return RailSpot.account;
  if (_under(path, RoutePaths.settings)) return RailSpot.settings;
  if (_under(path, RoutePaths.notifications)) return RailSpot.notifications;
  if (_under(path, RoutePaths.chats)) return RailSpot.chats;
  return null;
}

/// Which spot the rail marks for the page at [path] when NOTHING is under it (a pasted link, a reload), or null for
/// none: the part of LCM the page is about. A listing and the post form belong to Home, a conversation to Chat
/// Archives, a service's page and form to the Service Hub, a Looking For post to the Bounty Board, the ratings about
/// you to Account. (A page opened from another page marks where it was opened from: [railLookInStack].)
RailSpot? railSpotForPath(String path) {
  final RailSpot? own = _ownRailSpot(path);
  if (own != null) return own;
  if (_under(path, RoutePaths.bookmarks)) return RailSpot.bookmarks;
  if (_under(path, RoutePaths.services) || _under(path, '/service')) return RailSpot.services;
  if (_under(path, RoutePaths.bounties) || _under(path, '/bounty')) return RailSpot.bounties;
  if (_under(path, RoutePaths.home) ||
      _under(path, '/listing') ||
      _under(path, '/listings') ||
      _under(path, RoutePaths.postListing)) {
    return RailSpot.home;
  }
  return null;
}

/// What the rail beside one page shows: where its mark is (null: nowhere), and whether it is in the board's colours.
typedef RailLook = ({RailSpot? spot, bool onBoard});

/// The address of the page one entry of the app's page stack shows; for the tabs, the address of the tab showing.
String _pathOf(RouteMatchBase page) {
  RouteMatchBase leaf = page;
  while (leaf is ShellRouteMatch && leaf.matches.isNotEmpty) {
    leaf = leaf.matches.last;
  }
  // A page opened with `push` keeps its own address apart from the stack's.
  return leaf is ImperativeRouteMatch ? leaf.matches.uri.path : leaf.matchedLocation;
}

/// True for the address of a page that lies over the page that opened it, dimmed: a service's page
/// ("/service/b01") and a Looking For post ("/bounty/lf-1"), not their forms.
bool _liesOver(String path) {
  final List<String> parts = Uri.parse(path).pathSegments;
  return parts.length == 2 && (parts[0] == 'service' || parts[0] == 'bounty') && parts[1] != 'new';
}

/// What the rail shows beside the page with [pageKey], one of [pages] (the app's page stack, bottom first: go_router's
/// `currentConfiguration.matches`). Null when the page is not in the stack (it is on its way out). See the top of
/// this file: the mark is the page's own spot when it is a place on the rail, else the nearest such place under it.
/// The colours are the page's own: the board's for a tab on the board, white for a page on the page colour, and for a
/// page that lies over the one that opened it ([pageOnBoard]: a service's page, a Looking For post) the colours of
/// that page. With nothing under it, the mark is the tab the page belongs to and the colours are [pageOnBoard].
RailLook? railLookInStack(List<RouteMatchBase> pages, LocalKey pageKey, {bool pageOnBoard = false}) {
  final int at = pages.indexWhere((RouteMatchBase page) => page.pageKey == pageKey);
  if (at < 0) return null;
  RailSpot? from; // the nearest place on the rail under the page
  bool? under; // the colours of the page just under it: true for the board's
  for (int i = 0; i < at; i++) {
    final String path = _pathOf(pages[i]);
    if (pages[i] is ShellRouteMatch) {
      from = railSpotForPath(path);
      under = from?.isBoard ?? false;
    } else {
      from = _ownRailSpot(path) ?? from;
      // A page that lies over another keeps that one's colours; any other is on the page colour.
      under = _liesOver(path) ? (under ?? true) : false;
    }
  }
  final String own = _pathOf(pages[at]);
  return (
    spot: _ownRailSpot(own) ?? from ?? railSpotForPath(own),
    onBoard: pageOnBoard && (under ?? true),
  );
}

/// One of the three lines at the rail's foot was pressed ([spot]: Notifications, Settings or Account) on a page of
/// [context]. They switch, they never pile up (the top of this file):
///
///   - already the page in front: nothing;
///   - none of the three is open: [spot] opens over the page in front (a tab, a listing), and Back returns there;
///   - one of them is open: [spot] takes its place, and whatever was opened from it closes with it. go_router's
///     `replace` keeps the page's key, so Flutter changes the page in place (no fade, the rail is the very same
///     widget), and `Router.neglect` makes the browser change its history entry in place too, so the browser's Back
///     agrees with the page's own: both return to the page under.
void openRailFoot(BuildContext context, RailSpot spot) {
  assert(!spot.isTab, 'a tab is gone to, not opened');
  final GoRouter router = GoRouter.of(context);
  final RouteMatchList stack = router.routerDelegate.currentConfiguration;
  final List<RouteMatchBase> pages = stack.matches;
  final int open = pages.indexWhere((RouteMatchBase page) {
    final RailSpot? own = page is ShellRouteMatch ? null : _ownRailSpot(_pathOf(page));
    return own != null && !own.isTab;
  });
  if (open < 0) {
    router.push(spot.path);
    return;
  }
  final bool inFront = open == pages.length - 1;
  if (inFront && _pathOf(pages[open]) == spot.path) return;
  // Everything opened over it goes (removing a page from the stack takes the pages over it too).
  final RouteMatchList base = inFront ? stack : stack.remove(pages[open + 1]);
  Router.neglect(context, () => router.routeInformationProvider.replace<void>(spot.path, base: base));
}

/// The frame: the rail, and [child] in the room beside it. In a window narrower than a laptop's, or with [show]
/// false, it is [child] alone, exactly as it would be without the frame.
class StudentFrame extends ConsumerStatefulWidget {
  const StudentFrame({
    required this.child,
    required this.selected,
    required this.onGo,
    required this.accountInitials,
    this.accountPhoto,
    this.chatsBadge = 0,
    this.notificationsBadge = 0,
    this.boardAmount = 0,
    this.show = true,
    this.glassBar,
    super.key,
  });

  /// The page.
  final Widget child;

  /// Where the rail's mark is, or null for nowhere.
  final RailSpot? selected;

  /// A line of the rail was pressed.
  final ValueChanged<RailSpot> onGo;

  /// The letters on the account disc, and the picture that replaces them when there is one.
  final String accountInitials;
  final Uint8List? accountPhoto;

  /// The count on Chats (unread messages) and on the bell (new notifications).
  final int chatsBadge;
  final int notificationsBadge;

  /// 0 on a light page, 1 on the board (Services, Bounties); between the two while the shell cross-fades.
  final double boardAmount;

  /// False draws no rail at any width: the page is not a student's (an admin's Settings).
  final bool show;

  /// The phone's glass tab bar, built in a window as wide as the reference phone: shown at the bottom of the window
  /// while the rail is hidden. Only the tabs' own frame (app_shell.dart) hands one in, because the phone shows its
  /// tab bar there and not on a page opened over the tabs.
  final WidgetBuilder? glassBar;

  @override
  ConsumerState<StudentFrame> createState() => _StudentFrameState();
}

class _StudentFrameState extends ConsumerState<StudentFrame>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// Keeps the page (and everything typed or scrolled in it) when the window is dragged across the laptop width and
  /// the page moves in or out of the frame.
  final GlobalKey _page = GlobalKey(debugLabel: 'student-frame-page');

  /// Holds the rail's lines, so the first Tab of a page can be sent to the first of them ([_RailFirst]).
  final FocusNode _rail = FocusNode(debugLabel: 'rail', canRequestFocus: false, skipTraversal: true);

  /// True when the last thing to hold the keyboard (a line, a button, a box: not a page) was on the rail: Tab is then
  /// on its way from the rail into the page, and goes on into it.
  bool _lastOnRail = false;

  /// How far the rail is in: 1 shown, 0 hidden; between the two while it slides.
  late final AnimationController _shown;

  @override
  void initState() {
    super.initState();
    _shown = AnimationController(vsync: this, duration: AppMotion.fade, value: ref.read(railHiddenProvider) ? 0 : 1);
    FocusManager.instance.addListener(_focusMoved);
    WidgetsBinding.instance.addObserver(this);
  }

  /// True while this frame's page is the one in front (no page or dialog over it), and it has a rail to go to.
  bool _inFront = false;

  /// The browser gave the page the keyboard because Tab came INTO it: from the address bar, or back from nowhere (with
  /// a screen reader on, a tooltip that opens takes the browser's focus off the page). That Tab never reaches
  /// [_RailFirst]: Flutter answers it by itself, with the first thing in the page, and the rail was skipped, for good
  /// on a tab's page, whose own page stack keeps the keyboard in it (2026-12-21). The rail comes first here too.
  /// (Flutter's own answer has just been given; the last one asked for is the one that holds.)
  @override
  void didChangeViewFocus(ViewFocusEvent event) {
    if (!mounted || !_inFront) return;
    if (event.state != ViewFocusState.focused || event.direction != ViewFocusDirection.forward) return;
    firstRailStop(_rail)?.requestFocus();
  }

  void _focusMoved() {
    if (FocusManager.instance.primaryFocus is! FocusScopeNode) _lastOnRail = _rail.hasFocus;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    FocusManager.instance.removeListener(_focusMoved);
    _rail.dispose();
    _shown.dispose();
    super.dispose();
  }

  void _toggle() => ref.read(railHiddenProvider.notifier).set(hidden: !ref.read(railHiddenProvider));

  @override
  Widget build(BuildContext context) {
    // Every frame (the tabs' and each page opened over them) follows the one choice; the one in front slides.
    ref.listen<bool>(railHiddenProvider, (bool? was, bool hidden) {
      final double to = hidden ? 0 : 1;
      if (MediaQuery.disableAnimationsOf(context)) {
        _shown.value = to;
      } else {
        unawaited(_shown.animateTo(to, curve: AppMotion.fadeCurve));
      }
    });
    final Widget page = KeyedSubtree(key: _page, child: widget.child);
    final bool framed = widget.show && isDesktopWidth(context);
    _inFront = framed && (ModalRoute.isCurrentOf(context) ?? true);
    if (!framed) return DeskRoomEdge(left: 0, child: page);
    final double railWidth = deskRailIsWide(context) ? AppDesk.railWide : AppDesk.railNarrow;
    return AnimatedBuilder(
      animation: _shown,
      builder: (BuildContext context, Widget? _) {
        final double shown = _shown.value;
        // What floats over the pages (a toast, the new-message card) keeps to the page's room: this says where the
        // room starts, the rail's width here and 0 where there is no rail.
        return DeskRoomEdge(
          left: railWidth * shown,
          onBoard: widget.boardAmount > 0.5,
          child: _framed(context, page, railWidth, shown),
        );
      },
    );
  }

  /// The header's three doors, at the right end of the page's bar while the rail is hidden: the bell, Settings and
  /// the account disc, as the phone's header holds them, with the keys the rail's lines and the header's buttons have.
  List<Widget> _doors() {
    final int count = widget.notificationsBadge;
    final bool onBoard = widget.boardAmount > 0.5;
    Widget door(RailSpot spot, String said, Widget picture) => DeskPressable(
          key: StudentRail.keyOf(spot),
          onTap: () => widget.onGo(spot),
          semantics: said,
          tooltip: spot.label,
          builder: (BuildContext context, DeskStates s) => Container(
            width: AppDesk.field,
            height: AppDesk.field,
            decoration: ShapeDecoration(
              color: onBoard
                  ? (s.pressed || s.hovered ? AppGlassTints.solidOutlineBoard : AppGlassTints.solidBoard)
                  : s.pressed
                      ? AppColors.quietFillPressed
                      : (s.hovered ? AppColors.quietFillHover : AppColors.quietFill),
              shape: CircleBorder(
                side: onBoard ? const BorderSide(color: AppGlassTints.solidOutlineBoard) : BorderSide.none,
              ),
            ),
            child: Center(child: picture),
          ),
        );
    // On the two dark pages (Services, Bounties) the light ink and outline of the board's filter chips: the grey of a
    // light page was nearly invisible on the navy (2026-12-20).
    final Color drawn = onBoard ? AppColors.white : AppColors.inkSecondary;
    return <Widget>[
      door(
        RailSpot.notifications,
        count > 0 ? 'Notifications, $count new' : 'Notifications',
        BadgedIcon(
          count: count,
          icon: Icon(count > 0 ? AppIcons.notificationsOn : AppIcons.notifications, size: AppMetrics.chromeIcon,
              color: drawn),
        ),
      ),
      door(RailSpot.settings, 'Settings', Icon(AppIcons.settings, size: AppMetrics.chromeIcon, color: drawn)),
      door(
        RailSpot.account,
        'Account',
        AccountAvatar(initials: widget.accountInitials, photo: widget.accountPhoto, size: _RailLine.disc),
      ),
    ];
  }

  Widget _framed(BuildContext context, Widget page, double railWidth, double shown) {
    final bool hidden = ref.watch(railHiddenProvider);
    final WidgetBuilder? glassBar = widget.glassBar;
    // The tab bar and the doors are there while the rail is hidden (and fade as it slides).
    final bool floating = glassBar != null && shown < 1;
    final bool railGone = hidden && shown == 0;
    final Widget room = ClipRect(
      child: StudentDesk(
        // A page opened over the tabs, with the rail hidden: its narrower width in the window's middle.
        centred: hidden && glassBar == null,
        child: floating && hidden
            ? DeskFloatingBar(doors: _doors(), bottomRoom: AppMetrics.contentBottomAllowance, child: page)
            : page,
      ),
    );
    // Tab goes down the rail first, top to bottom, then through the page, whatever sits highest on the screen (left
    // to itself Flutter would start with the page's bar, which is a little higher than the rail's first line). A
    // tab's page is a page stack of its own, which holds the keyboard when it opens: its first Tab is sent to the
    // rail too ([_RailFirst]), so every page starts with the rail (2026-12-17: on Home the rail came last). With the
    // rail hidden, the grip that shows it again is the first stop.
    return Actions(
      actions: <Type, Action<Intent>>{NextFocusIntent: _RailFirst(_rail, fromRail: () => _lastOnRail)},
      child: DeskTabOrder(
        builder: (Widget Function(int order, Widget child) part) => Stack(
          children: <Widget>[
            // Clipped to its room: a page that blurs what is behind it (a service's page over the dimmed board) must
            // not blur the rail beside it.
            // Keyed: the bar comes and goes between the two, and the rail (with the grip the keyboard may be on) must
            // stay the same widget when it does.
            Positioned(
              key: const ValueKey<String>('frame-page'),
              left: railWidth * shown,
              top: 0,
              right: 0,
              bottom: 0,
              child: part(1, room),
            ),
            if (floating)
              Positioned(
                key: const ValueKey<String>('frame-bar'),
                left: 0,
                right: 0,
                bottom: 0,
                child: part(2, IgnorePointer(
                  ignoring: !hidden,
                  child: Opacity(
                    opacity: 1 - shown,
                    child: Center(
                      child: SizedBox(
                        width: AppDesk.glassBarWidth,
                        child: MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                            size: Size(AppDesk.glassBarWidth, MediaQuery.sizeOf(context).height),
                          ),
                          child: Builder(builder: glassBar),
                        ),
                      ),
                    ),
                  ),
                )),
              ),
            Positioned(
              key: const ValueKey<String>('frame-rail'),
              left: -railWidth * (1 - shown),
              top: 0,
              bottom: 0,
              // The rail, and beside it the room the grip on its edge answers in.
              width: railWidth + AppDesk.gutter,
              child: part(
                0,
                FocusTraversalGroup(
                  policy: OrderedTraversalPolicy(),
                  child: Focus(
                    focusNode: _rail,
                    includeSemantics: false, // a screen reader hears the lines, not the rail as one thing
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: railWidth,
                          // Hidden, the rail is not built at all: nothing on it can be reached or read.
                          child: railGone
                              ? const SizedBox.shrink()
                              : ExcludeFocus(
                                  excluding: hidden,
                                  child: StudentRail(
                                    wide: deskRailIsWide(context),
                                    selected: widget.selected,
                                    onGo: widget.onGo,
                                    accountInitials: widget.accountInitials,
                                    accountPhoto: widget.accountPhoto,
                                    chatsBadge: widget.chatsBadge,
                                    notificationsBadge: widget.notificationsBadge,
                                    boardAmount: widget.boardAmount,
                                  ),
                                ),
                        ),
                        Positioned(
                          // Round the rail's hairline; hidden, from the window's edge.
                          left: railWidth - (0.5 + _RailGrip.hitLeft) * shown,
                          top: StudentRail.gripMiddle(context) - _RailGrip.hit.height / 2,
                          // Its own node for a screen reader, the size of the box that answers (with the rail hidden
                          // it took the window's whole height).
                          child: Semantics(
                            container: true,
                            child: _WheelPasses(
                              child: _RailGrip(
                                hidden: hidden,
                                shown: shown,
                                boardAmount: widget.boardAmount,
                                onTap: _toggle,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The first Tab of a page in the frame: while nothing on it has the keyboard yet (only the page itself, or its
/// page stack, holds it) and the keyboard did not just come from the rail, Tab goes to the rail's first line. Any
/// other Tab does what Tab always does ([NextFocusAction]), from wherever the keyboard is: down the rail, then into
/// the page.
class _RailFirst extends NextFocusAction {
  _RailFirst(this.rail, {required this.fromRail});

  final FocusNode rail;

  /// True when the keyboard's last stop was on the rail.
  final bool Function() fromRail;

  @override
  bool invoke(NextFocusIntent intent) {
    final FocusNode? at = FocusManager.instance.primaryFocus;
    final FocusNode? first = (at == null || at is FocusScopeNode) && !fromRail() ? firstRailStop(rail) : null;
    if (first == null) return super.invoke(intent);
    first.requestFocus();
    return true;
  }
}

/// The rail. See the top of this file.
class StudentRail extends StatelessWidget {
  const StudentRail({
    required this.wide,
    required this.selected,
    required this.onGo,
    required this.accountInitials,
    this.accountPhoto,
    this.chatsBadge = 0,
    this.notificationsBadge = 0,
    this.boardAmount = 0,
    super.key = const Key('student-rail'),
  });

  /// True shows the words; false is icons only, each with its word in a tooltip.
  final bool wide;
  final RailSpot? selected;
  final ValueChanged<RailSpot> onGo;

  final String accountInitials;
  final Uint8List? accountPhoto;
  final int chatsBadge;
  final int notificationsBadge;
  final double boardAmount;

  /// The key of a spot's line. The tabs keep the keys the phone's tab bar gives them and the three at the foot the
  /// keys of the phone's header buttons: the same control in both layouts.
  static Key keyOf(RailSpot spot) => Key(spot.isTab ? 'tab-${spot.name}' : 'shell-${spot.name}');

  /// How far down the window the middle of the rail's grip is: the middle of the rail; or, in a window so short that a
  /// line of the rail stands there, the middle of the gap between the last tab and the three at the foot.
  static double gripMiddle(BuildContext context) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final double height = MediaQuery.sizeOf(context).height;
    const double lineHeight = AppMetrics.minTapTarget + 2 * AppSpace.s2;
    final double tabsEnd = safe.top + AppSpace.s20 + AppDesk.logo + AppSpace.s16 + RailSpot.tabs.length * lineHeight;
    final double footStart = height - safe.bottom - footPadding.vertical - RailSpot.foot.length * lineHeight - 1;
    const double half = AppMetrics.minTapTarget / 2;
    final double middle = height / 2;
    return middle - half >= tabsEnd && middle + half <= footStart ? middle : (tabsEnd + footStart) / 2;
  }

  /// The room over and under the three lines at the foot.
  static const EdgeInsets footPadding = EdgeInsets.only(top: AppSpace.s8, bottom: AppSpace.s12);

  int _count(RailSpot spot) => switch (spot) {
        RailSpot.chats => chatsBadge,
        RailSpot.notifications => notificationsBadge,
        _ => 0,
      };

  @override
  Widget build(BuildContext context) {
    final double side = wide ? AppSpace.s12 : (AppDesk.railNarrow - _RailLine.narrowWidth) / 2;
    final Color ground = Color.lerp(AppColors.surface, AppGlassTints.solidBoard, boardAmount)!;
    final Color line = Color.lerp(AppColors.separator, AppGlassTints.solidOutlineBoard, boardAmount)!;

    Widget lineFor(RailSpot spot, int order) => _RailLine(
          spot: spot,
          order: order,
          wide: wide,
          selected: spot == selected,
          count: _count(spot),
          boardAmount: boardAmount,
          onTap: () => onGo(spot),
          picture: spot == RailSpot.account
              ? AccountAvatar(
                  initials: accountInitials,
                  photo: accountPhoto,
                  size: _RailLine.disc,
                  // On its own selected pill the disc takes the pill's opposite, so it never vanishes into it.
                  boardAmount: spot == selected ? 1 - boardAmount : boardAmount,
                )
              : null,
        );

    return Container(
      width: wide ? AppDesk.railWide : AppDesk.railNarrow,
      decoration: BoxDecoration(
        color: ground,
        border: Border(right: BorderSide(color: line)),
      ),
      // Text inside the rail stops growing at 130 %, as in the phone's tab bar, so a word never outgrows its line.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppType.chromeMaxTextScale,
        child: SafeArea(
          right: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(
                  wide ? AppSpace.s24 : 0,
                  AppSpace.s20,
                  wide ? AppSpace.s16 : 0,
                  AppSpace.s16,
                ),
                child: Align(
                  alignment: wide ? Alignment.centerLeft : Alignment.center,
                  // The owner's logo: the banner with its words, the arrow cycle alone when the rail is icons only.
                  // On the Bounty Board's navy rail its blue parts are drawn in white. Pressed, it goes Home: the
                  // first stop for Tab, before the rail's places.
                  child: FocusTraversalOrder(
                    order: const NumericFocusOrder(-2),
                    // The name shows beside the icon-only rail, as its lines' names do; the wide rail shows none
                    // (it landed on the Home line under the logo, 2026-12-21). The spoken name stays.
                    child: _logoTip(wide, DeskPressable(
                      key: const Key('student-rail-home'),
                      onTap: () => onGo(RailSpot.home),
                      // Spoken as what it is and where it goes; its tooltip says "Home" (round 4 R7).
                      semantics: 'LCM, go to Home',
                      ringRadius: AppRadius.tag,
                      ringColour: boardAmount > 0.5 ? AppColors.brandFlame : AppColors.brandBlueBright,
                      // A quiet hover, as the rail's lines have.
                      builder: (BuildContext context, DeskStates s) => DecoratedBox(
                        decoration: ShapeDecoration(
                          color: s.hovered || s.pressed
                              ? Color.lerp(AppColors.rowHover, AppColors.railHoverOnBoard, boardAmount)!
                              : AppColors.transparent,
                          shape: const RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.all(Radius.circular(AppRadius.tag)),
                          ),
                        ),
                        child: BrandLogo(wide: wide, onDark: boardAmount, key: const Key('student-rail-mark')),
                      ),
                    )),
                  ),
                ),
              ),
              Expanded(
                // In a very short window the tabs scroll under the mark, so the foot never covers them.
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: side),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int i = 0; i < RailSpot.tabs.length; i++) lineFor(RailSpot.tabs[i], i),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
                child: SizedBox(height: 1, child: ColoredBox(color: line)),
              ),
              Padding(
                padding: footPadding + EdgeInsets.symmetric(horizontal: side),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int i = 0; i < RailSpot.foot.length; i++)
                      lineFor(RailSpot.foot[i], RailSpot.tabs.length + i),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One line of the rail: an icon and its name (the icon alone, with the name in a tooltip beside the rail, when the
/// rail is narrow), and a count when there is one. The place you are in is a solid pill AND a filled icon, so colour
/// is never the only sign (spec 7).
class _RailLine extends StatelessWidget {
  const _RailLine({
    required this.spot,
    required this.order,
    required this.wide,
    required this.selected,
    required this.count,
    required this.boardAmount,
    required this.onTap,
    this.picture,
  });

  final RailSpot spot;

  /// Where this line comes when Tab goes down the rail: 0 first.
  final int order;
  final bool wide;
  final bool selected;
  final int count;
  final double boardAmount;
  final VoidCallback onTap;

  /// Drawn in place of the icon (the account disc).
  final Widget? picture;

  /// The pill of a line in the narrow rail, and the account disc.
  static const double narrowWidth = 48;
  static const double disc = 28;

  /// What a screen reader says, and the narrow rail's tooltip: the word, and the count in words when there is one.
  String get _said => count <= 0
      ? spot.label
      : spot == RailSpot.notifications
          ? '${spot.label}, $count new'
          : '${spot.label}, $count unread';

  @override
  Widget build(BuildContext context) {
    // The school colours swap places on the board, as the phone's tab bar swaps them (spec 4.0):
    //   light pages: a BLUE pill, its icon and word white, the others ink.
    //   the board:   a WHITE pill, its icon and word blue, the others white.
    final Color pill = Color.lerp(AppColors.brandBlue, AppColors.white, boardAmount)!;
    final Color onPill = Color.lerp(AppColors.white, AppColors.brandBlue, boardAmount)!;
    final Color words = Color.lerp(AppColors.ink, AppColors.white, boardAmount)!;
    final Color drawn = Color.lerp(AppColors.inkSecondary, AppColors.white, boardAmount)!;
    final Color hover = Color.lerp(AppColors.quietFill, AppColors.railHoverOnBoard, boardAmount)!;
    final Color pressed = Color.lerp(AppColors.surfaceSunken, AppColors.railHoverOnBoard, boardAmount)!;
    // The focus ring: bright blue shows on white; on the board's deep blue it is the flame.
    final Color ring = boardAmount > 0.5 ? AppColors.brandFlame : AppColors.brandBlueBright;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
      child: FocusTraversalOrder(
        order: NumericFocusOrder(order.toDouble()),
        child: DeskPressable(
          key: StudentRail.keyOf(spot),
          onTap: onTap,
          semantics: _said,
          selected: selected,
          ringRadius: AppRadius.thumb,
          ringColour: ring,
          builder: (BuildContext context, DeskStates s) {
            final Widget icon = picture ??
                Icon(
                  selected || (spot == RailSpot.notifications && count > 0) ? spot.activeIcon : spot.icon,
                  size: AppMetrics.chromeIcon,
                  color: selected ? onPill : drawn,
                );
            final Widget line = Container(
              constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
              padding: EdgeInsets.symmetric(horizontal: wide ? AppSpace.s12 : 0, vertical: AppSpace.s8),
              decoration: ShapeDecoration(
                color: selected ? pill : (s.pressed ? pressed : (s.hovered ? hover : AppColors.transparent)),
                shape: const RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.all(Radius.circular(AppRadius.thumb)),
                ),
              ),
              child: wide
                  ? Row(
                      children: <Widget>[
                        SizedBox(width: disc, child: Center(child: icon)),
                        const SizedBox(width: AppSpace.s12),
                        Expanded(
                          child: Text(
                            spot.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: (selected ? AppType.subheadStrong : AppType.subhead)
                                .copyWith(color: selected ? onPill : words),
                          ),
                        ),
                        if (count > 0) CountBadge(key: Key('rail-count-${spot.name}'), count: count),
                      ],
                    )
                  // Narrow: the icon in the middle, its count on its corner as on the phone's tab bar.
                  : Center(
                      child: BadgedIcon(
                        key: count > 0 ? Key('rail-count-${spot.name}') : null,
                        icon: icon,
                        count: count,
                      ),
                    ),
            );
            return wide ? line : _RailTip(message: _said, child: line);
          },
        ),
      ),
    );
  }
}

/// What the grip does now, for the eye and a screen reader.
const String hideMenuWords = 'Hide menu';
const String showMenuWords = 'Show menu';

/// Lets what is under [child] feel the mouse too, so the wheel scrolls the page with the mouse on the grip, as it does
/// from everywhere else in the page's margin. A click is still the grip's: it is asked first.
class _WheelPasses extends SingleChildRenderObjectWidget {
  const _WheelPasses({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWheelPasses();
}

class _RenderWheelPasses extends RenderProxyBox {
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    super.hitTest(result, position: position);
    return false; // the grip is in the result; the page under it is asked as well
  }
}

/// The grip set into the rail's right edge that hides the rail and, from the window's left edge, shows it again: a
/// short strip a shade darker than the rail, with three dots. Under the mouse or the keyboard it fills brand blue and an
/// arrow takes the dots' place, pointing the way the rail will go (on the two dark pages blue and white swap places),
/// and its name shows at its right.
class _RailGrip extends StatefulWidget {
  const _RailGrip({
    required this.hidden,
    required this.shown,
    required this.boardAmount,
    required this.onTap,
  });

  final bool hidden;

  /// How far the rail is in: 1 shown, 0 hidden, between the two while it slides.
  final double shown;
  final double boardAmount;
  final VoidCallback onTap;

  /// The invisible box that answers a click. It starts [hitLeft] left of the hairline's middle, which is just clear of
  /// the rail's lines, and ends inside the page's margin; with the rail hidden it is the margin.
  static const Size hit = Size(AppDesk.gutter, 64);
  static const double hitLeft = 11;

  /// How long it takes to fill and to show its arrow, and the pace; the arrow turns round with the rail's slide.
  static const Duration fill = Duration(milliseconds: 160);
  static const Curve pace = Curves.ease;

  @override
  State<_RailGrip> createState() => _RailGripState();
}

class _RailGripState extends State<_RailGrip> {
  bool _named = false;
  Timer? _wait;
  bool _over = false;

  /// The name comes after the mouse has rested here as long as for any tooltip, and at once for the keyboard.
  void _mouse(bool over) {
    _wait?.cancel();
    _over = over;
    if (!over) {
      if (_named) setState(() => _named = false);
      return;
    }
    _wait = Timer(const Duration(milliseconds: 350), () {
      if (mounted && _over) setState(() => _named = true);
    });
  }

  @override
  void didUpdateWidget(_RailGrip old) {
    super.didUpdateWidget(old);
    // Pressed: it moves away from under the mouse.
    if (old.hidden != widget.hidden) {
      _wait?.cancel();
      _named = false;
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  /// [hidden] with the rail hidden, [open] with it shown, between the two while it slides.
  double _between(double hidden, double open) => hidden + (open - hidden) * widget.shown;

  @override
  Widget build(BuildContext context) {
    final String said = widget.hidden ? showMenuWords : hideMenuWords;
    // The last stop of the rail; the only one while it is hidden.
    return FocusTraversalOrder(
      order: NumericFocusOrder((RailSpot.tabs.length + RailSpot.foot.length).toDouble()),
      child: MouseRegion(
        onEnter: (_) => _mouse(true),
        onExit: (_) => _mouse(false),
        child: DeskPressable(
          key: const Key('student-rail-grip'),
          onTap: widget.onTap,
          semantics: said,
          ownRing: true, // round what is drawn, not round the box that answers
          builder: (BuildContext context, DeskStates s) {
            final bool on = s.hovered || s.focused || s.pressed;
            return SizedBox.fromSize(
              size: _RailGrip.hit,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  _drawn(context, on: on, ring: s.focused),
                  if (_named || s.focused)
                    Positioned(
                      left: AppSpace.s8 + _between(AppDesk.railGrip.width, _RailGrip.hitLeft + 0.5),
                      top: 0,
                      bottom: 0,
                      child: IgnorePointer(child: Center(child: RailTipLabel(said))),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Color _pick(Color light, Color board) => Color.lerp(light, board, widget.boardAmount)!;

  /// The arrow, white on blue (blue on white on the board), seen only while [on].
  Widget _arrow({required bool on, required bool still}) => AnimatedOpacity(
        opacity: on ? 1 : 0,
        duration: still ? Duration.zero : _RailGrip.fill,
        curve: _RailGrip.pace,
        child: AnimatedRotation(
          turns: widget.hidden ? 0.5 : 0,
          duration: still ? Duration.zero : AppMotion.move,
          curve: _RailGrip.pace,
          child: CustomPaint(
            key: Key('student-rail-arrow-${widget.hidden ? 'right' : 'left'}'),
            size: const Size.square(AppDesk.railGripArrow),
            painter: _RailGripArrow(_pick(AppColors.white, AppColors.brandBlue)),
          ),
        ),
      );

  /// Shown, the grip is the last 10 points of the rail, its hairline included, rounded on the rail's side. Hidden, it
  /// is the window's first 10, rounded on the page's side.
  Widget _drawn(BuildContext context, {required bool on, required bool ring}) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final Duration time = still ? Duration.zero : _RailGrip.fill;
    final Radius left = Radius.circular(_between(0, AppDesk.railGripRadius));
    final Radius right = Radius.circular(_between(AppDesk.railGripRadius, 0));
    final Color rest = widget.hidden
        ? _pick(AppColors.railGripAlone, AppColors.railGripAloneOnBoard)
        : _pick(AppColors.surfaceSunken, AppColors.railGripOnBoard);
    return Positioned(
      left: _between(0, _RailGrip.hitLeft + 0.5 - AppDesk.railGrip.width),
      top: (_RailGrip.hit.height - AppDesk.railGrip.height) / 2,
      width: AppDesk.railGrip.width,
      height: AppDesk.railGrip.height,
      child: CustomPaint(
        foregroundPainter: DeskFocusRing(
          show: ring,
          radius: AppDesk.railGripRadius,
          colour: widget.boardAmount > 0.5 ? AppColors.brandFlame : AppColors.brandBlueBright,
        ),
        child: AnimatedContainer(
          key: const Key('student-rail-grip-drawn'),
          duration: time,
          curve: _RailGrip.pace,
          decoration: BoxDecoration(
            color: on ? _pick(AppColors.brandBlue, AppColors.white) : rest,
            borderRadius: BorderRadius.horizontal(left: left, right: right),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: <Widget>[
              AnimatedOpacity(
                key: const Key('student-rail-grip-dots'),
                opacity: on ? 0 : 1,
                duration: time,
                curve: _RailGrip.pace,
                child: CustomPaint(
                  size: AppDesk.railGrip,
                  painter: _RailGripDots(_pick(AppColors.railGripDot, AppColors.railGripDotOnBoard)),
                ),
              ),
              OverflowBox(
                minWidth: AppDesk.railGripArrow,
                minHeight: AppDesk.railGripArrow,
                maxWidth: AppDesk.railGripArrow,
                maxHeight: AppDesk.railGripArrow,
                child: _arrow(on: on, still: still),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The grip's arrow, pointing left: two strokes 1.8 thick with round ends, in a square of [AppDesk.railGripArrow].
class _RailGripArrow extends CustomPainter {
  const _RailGripArrow(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
        Path()
          ..moveTo(7.5, 2.5)
          ..lineTo(4, 6)
          ..lineTo(7.5, 9.5),
        Paint()
          ..color = colour
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

  @override
  bool shouldRepaint(_RailGripArrow old) => old.colour != colour;
}

/// The grip's three dots: 2 across, 6 from one to the next, in its middle.
class _RailGripDots extends CustomPainter {
  const _RailGripDots(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    for (final double down in <double>[-6, 0, 6]) {
      canvas.drawCircle(size.center(Offset(0, down)), 1, Paint()..color = colour);
    }
  }

  @override
  bool shouldRepaint(_RailGripDots old) => old.colour != colour;
}

/// The narrow rail's tooltip: the name of an icon, in a small dark label that opens to the RIGHT of the rail, level
/// with its line. (The dashboards' tooltip, DeskTip, opens under what it names, which here is the next icon down and
/// its mark.) It looks the same as theirs.
/// The logo's name beside the icon-only rail ([_RailTip]); none on the wide rail.
Widget _logoTip(bool wide, Widget logo) => wide ? logo : _RailTip(message: 'Home', child: logo);

class _RailTip extends StatelessWidget {
  const _RailTip({required this.message, required this.child});

  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) => RailTip(message: message, railWidth: AppDesk.railNarrow, child: child);
}

/// A page opened over the tabs. On a phone it is the iPhone's own page: it slides in from the right and can be
/// swiped back from the left edge, exactly as before. Opened in a laptop-width window it fades in over the page under
/// it and nothing slides, so the rail (drawn the same by both pages) stays still.
class PushedRoutePage extends CupertinoPage<void> {
  const PushedRoutePage({required super.child, super.key, super.name, super.arguments, super.restorationId});

  @override
  Route<void> createRoute(BuildContext context) => isDesktopWidth(context) ? _QuietRoute(this) : _PhoneRoute(this);
}

/// The phone's way: exactly the route a CupertinoPage makes (Flutter's own is private), with one thing more. An edited
/// form refuses the pop a back swipe ends in while it asks "Discard changes?" (core/widgets/discard_changes.dart), and
/// Flutter then leaves the page where the finger let go, part way off the screen; [settle] slides it back.
class _PhoneRoute extends PageRoute<void> with CupertinoRouteTransitionMixin<void> implements SettlesAfterRefusedPop {
  _PhoneRoute(PushedRoutePage page) : super(settings: page, allowSnapshotting: page.allowSnapshotting);

  PushedRoutePage get _page => settings as PushedRoutePage;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      fullscreenDialog ? null : CupertinoPageTransition.delegatedTransition;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  String? get title => _page.title;

  @override
  bool get maintainState => _page.maintainState;

  @override
  bool get fullscreenDialog => _page.fullscreenDialog;

  @override
  String get debugLabel => '${super.debugLabel}(${_page.name})';

  @override
  void settle() {
    final AnimationController? slide = controller;
    if (slide == null || slide.isAnimating || slide.value >= 1) return;
    unawaited(slide.animateTo(1, duration: AppMotion.move, curve: AppMotion.moveCurve));
  }
}

/// The laptop's way for a page to arrive: a short fade. Like StillPage's route (app_router.dart) it is left alone
/// when another page arrives over it (`canTransitionTo` is false), so its glass is never re-wrapped; and pictures do
/// not fly between it and the page under it (no heroes), which would be a second movement across a still frame.
class _QuietRoute extends PageRoute<void> {
  _QuietRoute(PushedRoutePage page) : super(settings: page);

  // Flutter swaps in a new page whenever the router rebuilds, so the child is always read fresh.
  PushedRoutePage get _page => settings as PushedRoutePage;

  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) => false;

  @override
  Duration get transitionDuration => AppMotion.fade;

  @override
  bool get maintainState => true; // keep the page alive while another page covers it

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      HeroMode(enabled: false, child: _page.child);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      FadeTransition(opacity: CurvedAnimation(parent: animation, curve: AppMotion.fadeCurve), child: child);
}
