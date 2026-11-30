// The calm banner that slides down under the header row when a notification arrives for the student signed in now (a new
// message, a bookmark on their post, their service reviewed). Spec 4.14, added by the SRS on 2026-10-25 (slice 4).
//
// It wraps every page of the app (app.dart puts it around the router), so it shows over a tab, a listing's page or
// a sheet alike. It stays five seconds (spec 7: nothing vanishes in under four), then slides away; tapping it opens
// what it is about; swiping it up puts it away at once. One banner at a time: a newer one replaces it.
//
// It is solid white paper with a soft shadow, not glass: it carries a sentence, and sentences never sit on glass
// (spec 8, rule 19). Nothing in it is red or flashing; it is information, not an alarm.
import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/haptics.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../data/app_notification.dart';
import '../data/notifications_repository.dart';

/// How long the banner stays before it slides away by itself.
const Duration bannerStay = Duration(seconds: 5);

class NotificationBannerHost extends ConsumerStatefulWidget {
  const NotificationBannerHost({required this.child, required this.onOpen, super.key});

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
  void dispose() {
    _away?.cancel();
    super.dispose();
  }

  void _hide() {
    _away?.cancel();
    ref.read(notificationBannerProvider.notifier).hide();
  }

  void _open(AppNotification note) {
    _away?.cancel();
    playHaptic(ref, Haptic.selection);
    ref.read(notificationsStoreProvider.notifier).markRead(note.id);
    ref.read(notificationBannerProvider.notifier).hide();
    widget.onOpen(note.route);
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
    // Just under the header row, so the account, the bell and the gear stay reachable while it shows.
    final double top = MediaQuery.paddingOf(context).top + AppMetrics.headerHeight + AppSpace.s4;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        widget.child,
        Positioned(
          top: top,
          left: AppSpace.chromeInset,
          right: AppSpace.chromeInset,
          child: AnimatedSwitcher(
            duration: still ? AppMotion.reduced : AppMotion.move,
            switchInCurve: AppMotion.moveCurve,
            switchOutCurve: AppMotion.moveCurve,
            transitionBuilder: (Widget child, Animation<double> animation) => FadeTransition(
              opacity: animation,
              // Slides down into place (unless Reduce Motion is on, when it only fades).
              child: still
                  ? child
                  : SlideTransition(
                      position: Tween<Offset>(begin: const Offset(0, -0.4), end: Offset.zero).animate(animation),
                      child: child,
                    ),
            ),
            child: showing == null
                ? const SizedBox.shrink(key: ValueKey<String>('no-banner'))
                : _Banner(
                    key: ValueKey<String>(showing.id),
                    note: showing,
                    onTap: () => _open(showing),
                    onDismiss: _hide,
                  ),
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.note, required this.onTap, required this.onDismiss, super.key});

  final AppNotification note;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true, // VoiceOver reads it out when it arrives
      button: true,
      label: '${note.title}. ${note.body}. Opens it.',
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
          decoration: const ShapeDecoration(
            color: AppColors.surface,
            shadows: AppShadows.lift,
            shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: AppCards.settingsIconTile + AppSpace.s8,
                height: AppCards.settingsIconTile + AppSpace.s8,
                decoration: const ShapeDecoration(color: AppColors.emblemFill, shape: CircleBorder()),
                child: Icon(note.kind.icon, size: AppMetrics.discIcon, color: AppColors.brandBlue),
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.headline,
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      note.body,
                      key: const Key('notification-banner-body'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                    ),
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
