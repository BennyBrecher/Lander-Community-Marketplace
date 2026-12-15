// The bell's list: every notification the signed-in student was sent, newest first (SRS 3.3, 3.5; slice 4). Spec
// 4.14, added by the SRS on 2026-10-25. It slides in over the tabs from the bell beside the gear.
//
// Each row says what happened in words (who wrote, who bookmarked what, which service was reviewed), when, and
// whether it is new; tapping it opens what it is about and marks it read. "Mark all as read" clears the bell's count.
// The list keeps everything, also the kinds switched off in Settings (those only lose their banner and count).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/util/words.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../auth/data/account.dart';
import '../../auth/data/session.dart';
import '../data/app_notification.dart';
import '../data/notifications_repository.dart';
import '../data/rating_notifications.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<AppNotification> notes = ref.watch(myNotificationsProvider);
    final bool anyNew = notes.any((AppNotification n) => !n.read);
    final DateTime now = ref.watch(demoClockProvider)();

    return PushedPage(
      title: 'Notifications',
      slivers: <Widget>[
        if (notes.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: AppSpace.s56),
              child: EmptyState(
                key: Key('notifications-empty'),
                icon: AppIcons.notifications,
                title: 'No notifications yet',
                message: 'When someone messages you, bookmarks your listing or service, or staff review your service, '
                    'it shows here.',
              ),
            ),
          )
        else
          SliverList.list(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text('NEWEST FIRST', style: AppType.kicker),
                      ),
                    ),
                    if (anyNew)
                      Semantics(
                        button: true,
                        label: 'Mark all as read',
                        excludeSemantics: true,
                        child: GestureDetector(
                          key: const Key('notifications-read-all'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            final Account? me = ref.read(currentAccountProvider);
                            if (me == null) return;
                            playHaptic(ref, Haptic.selection);
                            ref.read(notificationsStoreProvider.notifier).markAllRead(me.id);
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
                            child: Center(
                              widthFactor: 1,
                              child: Text(
                                'Mark all as read',
                                style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.chromeInset),
                child: ClipRSuperellipse(
                  borderRadius: const BorderRadius.all(Radius.circular(AppRadius.panel)),
                  child: ColoredBox(
                    color: AppColors.surface,
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < notes.length; i++) ...<Widget>[
                          if (i > 0)
                            const Padding(
                              padding: EdgeInsets.only(left: AppSpace.s16 + AppCards.settingsIconTile + AppSpace.s12),
                              child: SizedBox(
                                height: 1,
                                width: double.infinity,
                                child: ColoredBox(color: AppColors.separator),
                              ),
                            ),
                          _NotificationRow(note: notes[i], now: now),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// How long ago [at] was, in words: "just now", "5 minutes ago", "2 hours ago", "3 days ago".
String notificationAge(DateTime at, DateTime now) {
  final Duration ago = now.difference(at);
  String plural(int n, String unit) => n == 1 ? '1 $unit ago' : '$n ${unit}s ago';
  if (ago.inMinutes < 1) return 'just now';
  if (ago.inHours < 1) return plural(ago.inMinutes, 'minute');
  if (ago.inDays < 1) return plural(ago.inHours, 'hour');
  return plural(ago.inDays, 'day');
}

class _NotificationRow extends ConsumerWidget {
  const _NotificationRow({required this.note, required this.now});

  final AppNotification note;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String age = notificationAge(note.at, now);
    return Semantics(
      button: true,
      label: '${note.read ? '' : 'New. '}${note.title}. ${note.body}. $age.',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('notification-${note.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          playHaptic(ref, Haptic.selection);
          ref.read(notificationsStoreProvider.notifier).markRead(note.id);
          unawaited(context.push(note.route));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // The kind's icon in the small grey tile Settings uses, so the bell's list and the switches match.
              Container(
                width: AppCards.settingsIconTile,
                height: AppCards.settingsIconTile,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceSunken,
                  borderRadius: BorderRadius.all(Radius.circular(AppCards.settingsIconTileRadius)),
                ),
                child: Icon(note.kind.icon, size: AppMetrics.discIcon, color: AppColors.inkSecondary),
              ),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      note.title,
                      style: note.read ? AppType.body : AppType.headline,
                    ),
                    const SizedBox(height: AppSpace.s2),
                    // Two lines at most, but for a kind whose words must be read whole (staff's reason for removing
                    // a rating).
                    Text(
                      showsWholeBody(note) ? keepLastTwo(note.body) : note.body,
                      maxLines: showsWholeBody(note) ? null : 2,
                      overflow: showsWholeBody(note) ? null : TextOverflow.ellipsis,
                      style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Text(note.read ? age : 'New · $age', style: AppType.footnote),
                  ],
                ),
              ),
              if (!note.read) ...<Widget>[
                const SizedBox(width: AppSpace.s8),
                // The dot says "new" to the eye; the words "New ·" say it too, so colour is not the only signal.
                const Padding(
                  padding: EdgeInsets.only(top: AppSpace.s8),
                  child: SizedBox.square(
                    dimension: AppSpace.s8,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(color: AppColors.brandBlue, shape: CircleBorder()),
                    ),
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
