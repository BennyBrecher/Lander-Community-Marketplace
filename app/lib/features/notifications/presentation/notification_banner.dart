// The calm banner that slides down under the header row when a notification arrives for the student signed in now (a new
// message, a bookmark on their post, their service reviewed). Spec 4.14, added by the SRS on 2026-10-25 (slice 4). In
// the server build it shows the newest notification a refresh of the bell's list brought (server_notifications.dart).
//
// It wraps every page of the app (app.dart puts it around the router), so it shows over a tab, a listing's page or
// a sheet alike. It stays five seconds (spec 7: nothing vanishes in under four), then slides away; tapping it opens
// what it is about; swiping it up puts it away at once. One banner at a time: a newer one replaces it.
//
// It is solid white paper with a soft shadow, not glass: it carries a sentence, and sentences never sit on glass
// (spec 8, rule 19). Nothing in it is red or flashing; it is information, not an alarm.
//
// In a laptop-width window it is a small card ([bannerDeskWidth] wide), not a bar across the window, and it rises at
// the FOOT of the page's room, at its left margin: beside the rail's bell, which is where its count goes. Nothing a
// page keeps in place is there. Every bar, line of chips, Sort and "Post a listing" is at the top (where the card
// first sat, over the chips and the Sort, until a reviewer said so on 2026-12-15); a form keeps its button, and a
// chat its Send, at the bottom RIGHT; and the card is no wider than Chat Archives' list, so it never reaches a
// chat's message box. Whatever scrolls under it can be scrolled clear. A toast rests at the foot of the room too, in
// the middle: while one shows, the card stands above it ([toastReach]), never on it. And on a page with a bar pinned
// at its foot (a form's "Still needed…" line and its button, the Settle page's) the card rests above that bar
// ([deskFootReach]), never on its words.
//
// It opens the same thing when it is clicked; a small "x" puts it away (the mouse's way of the phone's swipe); and
// its five seconds wait while the mouse rests on it, so it never leaves from under a hand on its way to click it.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../data/app_notification.dart';
import '../data/notifications_repository.dart';
import '../data/post_notifications.dart';
import '../data/server_notifications.dart';

/// How long the banner stays before it slides away by itself.
const Duration bannerStay = Duration(seconds: 5);

/// The banner's width in a laptop-width window (Chat Archives' list at its narrowest, so the card stays beside a
/// chat's message box), how far above the window's bottom edge it rests (a toast's own line), and how far above a
/// toast it stands while one shows.
const double bannerDeskWidth = 320;
const double bannerDeskGap = toastDeskGap;
const double bannerOverToast = AppSpace.s12;

class NotificationBannerHost extends ConsumerStatefulWidget {
  const NotificationBannerHost({
    required this.child,
    required this.onOpen,
    this.pageInFront,
    this.pageChanges,
    super.key,
  });

  /// The address of the page in front (app.dart hands in the router's): a notice for that very page shows no banner.
  final String Function()? pageInFront;

  /// Tells when the page in front changes (the router's): a banner showing for the page that has just come to the
  /// front goes. The notice of a trade often arrives a moment BEFORE its pass is opened (2026-12-21: the banner then
  /// sat on the pass's header for seconds).
  final Listenable? pageChanges;

  /// The app underneath.
  final Widget child;

  /// Opens a page address. The host sits above the router, so app.dart hands it the router's push.
  final ValueChanged<String> onOpen;

  @override
  ConsumerState<NotificationBannerHost> createState() => _NotificationBannerHostState();
}

class _NotificationBannerHostState extends ConsumerState<NotificationBannerHost> {
  Timer? _away;

  @override
  void initState() {
    super.initState();
    NotificationBanner.pageInFront = widget.pageInFront;
    widget.pageChanges?.addListener(_pageMoved);
  }

  @override
  void didUpdateWidget(NotificationBannerHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    NotificationBanner.pageInFront = widget.pageInFront;
    if (oldWidget.pageChanges != widget.pageChanges) {
      oldWidget.pageChanges?.removeListener(_pageMoved);
      widget.pageChanges?.addListener(_pageMoved);
    }
  }

  /// The page in front changed: a banner for that very page goes.
  void _pageMoved() {
    final AppNotification? showing = ref.read(notificationBannerProvider);
    final String Function()? here = widget.pageInFront;
    if (showing == null || here == null || showing.route.isEmpty) return;
    String? page;
    try {
      page = here();
    } on Object {
      return;
    }
    if (Uri.parse(showing.route).path == page || page == RoutePaths.notifications) {
      ref.read(notificationBannerProvider.notifier).hide();
    }
  }

  @override
  void dispose() {
    widget.pageChanges?.removeListener(_pageMoved);
    if (NotificationBanner.pageInFront == widget.pageInFront) NotificationBanner.pageInFront = null;
    _away?.cancel();
    super.dispose();
  }

  void _hide() {
    _away?.cancel();
    ref.read(notificationBannerProvider.notifier).hide();
  }

  /// The mouse came to rest on the banner, or left it: its time waits meanwhile, and starts again after.
  void _rest(bool on) {
    _away?.cancel();
    if (!on && ref.read(notificationBannerProvider) != null) _away = Timer(bannerStay, _hide);
  }

  void _open(AppNotification note) {
    _away?.cancel();
    playHaptic(ref, Haptic.selection);
    // In the server build it is marked read on the server (put back if the server refuses; the host sits above the
    // pages, where no toast can be drawn, so the bell's count coming back is what says so).
    if (usesServer) {
      unawaited(ref.read(serverNotificationsProvider.notifier).markRead(note.id));
    } else {
      ref.read(notificationsStoreProvider.notifier).markRead(note.id);
    }
    ref.read(notificationBannerProvider.notifier).hide();
    // A notice whose auction is no longer on LCM has no page to open.
    if (note.route.isNotEmpty) widget.onOpen(note.route);
  }

  @override
  Widget build(BuildContext context) {
    // Each new banner starts its own five seconds.
    ref.listen<AppNotification?>(notificationBannerProvider, (AppNotification? before, AppNotification? note) {
      _away?.cancel();
      if (note != null) _away = Timer(bannerStay, _hide);
    });
    final AppNotification? note = ref.watch(notificationBannerProvider);
    final Account? me = ref.watch(currentAccountProvider);
    // Only for whoever is signed in now: a banner left from before signing out is not shown to the next person.
    final AppNotification? showing = note != null && me != null && note.recipientId == me.id ? note : null;
    final bool still = MediaQuery.disableAnimationsOf(context);
    // A laptop-width window: a card at the foot of the page's room, by the rail.
    final bool desk = isDesktopWidth(context);
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    // On a phone: just under the header row, so the account, the bell and the gear stay reachable while it shows.
    final double top = safe.top + AppMetrics.headerHeight + AppSpace.s4;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        widget.child,
        // Where the page's room starts (the rail's width), how high a toast and a page's foot bar reach: the card
        // follows them.
        ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[deskRoomLeft, toastReach, deskFootReach]),
          builder: (BuildContext context, Widget? card) => AnimatedPositioned(
            // The card steps up over a toast, and back down, in a short glide; on a phone nothing moves it.
            duration: still || !desk ? Duration.zero : AppMotion.fade,
            curve: AppMotion.fadeCurve,
            top: desk ? null : top,
            left: desk ? deskRoomLeft.value + deskGutter(context) : AppSpace.chromeInset,
            right: desk ? null : AppSpace.chromeInset,
            bottom: desk
                ? <double>[
                    safe.bottom + bannerDeskGap,
                    toastReach.value + bannerOverToast,
                    // A bar pinned at the foot of the page (a form's "Still needed…" and its button): above it.
                    if (deskFootReach.value > 0) deskFootReach.value + bannerOverToast,
                  ].reduce(math.max)
                : null,
            width: desk ? bannerDeskWidth : null,
            child: card!,
          ),
          child: AnimatedSwitcher(
            duration: still ? AppMotion.reduced : AppMotion.move,
            switchInCurve: AppMotion.moveCurve,
            switchOutCurve: AppMotion.moveCurve,
            transitionBuilder: (Widget child, Animation<double> animation) => FadeTransition(
              opacity: animation,
              // Slides into place, down from above on a phone and up from below in a laptop's window (unless Reduce
              // Motion is on, when it only fades).
              child: still
                  ? child
                  : SlideTransition(
                      position: Tween<Offset>(begin: Offset(0, desk ? 0.4 : -0.4), end: Offset.zero)
                          .animate(animation),
                      child: child,
                    ),
            ),
            child: showing == null
                ? const SizedBox.shrink(key: ValueKey<String>('no-banner'))
                : _Banner(
                    key: ValueKey<String>(showing.id),
                    note: showing,
                    desk: desk,
                    onTap: () => _open(showing),
                    onDismiss: _hide,
                    onRest: _rest,
                  ),
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.note,
    required this.desk,
    required this.onTap,
    required this.onDismiss,
    required this.onRest,
    super.key,
  });

  final AppNotification note;

  /// True in a laptop-width window: the small card, with its "x".
  final bool desk;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  /// The mouse came to rest on the banner (true) or left it (false).
  final ValueChanged<bool> onRest;

  @override
  Widget build(BuildContext context) {
    final Widget banner = _card(context);
    if (!desk) return banner;
    // The pointing hand says the card can be clicked; resting on it holds it on the screen.
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onRest(true),
      onExit: (_) => onRest(false),
      child: banner,
    );
  }

  Widget _card(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true, // VoiceOver reads it out when it arrives
      button: true,
      label: spokenJoin(<String>[note.title, note.body, 'Opens it.']),
      excludeSemantics: true,
      customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
        const CustomSemanticsAction(label: 'Dismiss'): onDismiss,
      },
      child: GestureDetector(
        key: const Key('notification-banner'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // A flick upwards puts it away.
        onVerticalDragEnd: (DragEndDetails details) {
          if ((details.primaryVelocity ?? 0) < 0) onDismiss();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: AppCards.bannerHeight),
          padding: const EdgeInsets.all(AppSpace.s12),
          decoration: ShapeDecoration(
            color: AppColors.surface,
            shadows: AppShadows.lift,
            shape: RoundedSuperellipseBorder(
              borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
              // On a laptop's pale page a hairline keeps the white card's edge where its shadow is faint.
              side: desk ? const BorderSide(color: AppColors.separator) : BorderSide.none,
            ),
          ),
          child: Row(
            crossAxisAlignment: desk ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                width: AppCards.settingsIconTile + AppSpace.s8,
                height: AppCards.settingsIconTile + AppSpace.s8,
                decoration: const ShapeDecoration(color: AppColors.emblemFill, shape: CircleBorder()),
                child: Icon(noticeIcon(note), size: AppMetrics.discIcon, color: AppColors.brandBlue),
              ),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      note.title,
                      key: const Key('notification-banner-title'),
                      // The card is narrow, so its first line may take a second one instead of being cut (on a phone
                      // too: one line cut "Zalman Pearlstein bookmarked your listing" mid-word at 393 wide).
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: desk ? AppType.subheadStrong : AppType.headline,
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      note.body,
                      key: const Key('notification-banner-body'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: (desk ? AppType.footnote : AppType.subhead).copyWith(color: AppColors.inkSecondary),
                    ),
                  ],
                ),
              ),
              // The mouse's way to put it away (the phone's is a flick upwards). No tooltip: the banner stands above
              // the app's pages, where there is nothing for one to be drawn on.
              if (desk) ...<Widget>[
                const SizedBox(width: AppSpace.s8),
                DeskPressable(
                  key: const Key('notification-banner-dismiss'),
                  onTap: onDismiss,
                  semantics: 'Dismiss',
                  builder: (BuildContext context, DeskStates s) => Container(
                    width: AppDesk.rowControl,
                    height: AppDesk.rowControl,
                    decoration: ShapeDecoration(
                      color: s.pressed
                          ? AppColors.separator
                          : (s.hovered ? AppColors.surfaceSunken : AppColors.transparent),
                      shape: const CircleBorder(),
                    ),
                    child: const Icon(AppIcons.close, size: AppSpace.s16 + AppSpace.s2, color: AppColors.inkSecondary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
